//
//  File.swift
//  TaskTracker
//
//  Created by Andrii Sachok on 20.03.2026.
//

import Foundation
import Repositories
import Storages
import NetworkPack
import Domain
import Encryption
import Combine
import ComposableArchitecture

@DependencyClient
public struct SyncClient: @unchecked Sendable {
    public let coreData: CoreDataStorage
    public var isSyncingPublisher: AnyPublisher<Bool, Never>
    public var allSyncedPublisher: AnyPublisher<Bool, Never>
    public var scheduleSync: @Sendable () -> Void
    public var syncIfNeeded: @Sendable () async -> Void
}

extension SyncClient: DependencyKey {
    public static let liveValue: SyncClient = {
        @Dependency(\.networkMonitor) var networkClient
        @Dependency(\.encryptionClient) var encryptionClient
        @Dependency(\.userDefaults) var userdefaultsClient
        let coreData = CoreDataStorage(encryptionClient: encryptionClient, userdefaultsClient: userdefaultsClient)
        let firestore = FirestoreRepository(
            userId: {
                let user: User? = userdefaultsClient.getValue(forKey: UserDefaultsClient.Keys.userKey.rawValue)
                return user?.id
            },
            encryptionClient: encryptionClient
        )
        let firebaseStorage = FirebaseStorageClient()
        
        let engine = SyncEngine(coreData: coreData, firestore: firestore, firebaseStorage: firebaseStorage, networkClient: networkClient)
        
        return SyncClient(
            coreData: engine.coreData,
            isSyncingPublisher: engine.isSyncingPublisher,
            allSyncedPublisher: engine.allSyncedPublisher,
            scheduleSync: { engine.scheduleSync() },
            syncIfNeeded: { await engine.syncIfNeeded() }
        )
    }()
}

public extension DependencyValues {
    var syncClient: SyncClient {
        get { self[SyncClient.self] }
        set { self[SyncClient.self] = newValue }
    }
}

final class SyncEngine: @unchecked Sendable {
    let coreData: CoreDataStorage
    let firestore: FirestoreRepository
    let firebaseStorage: FirebaseStorageClient
    let networkClient: NetworkMonitorClient
    
    private var cancellables = Set<AnyCancellable>()
    private let isSyncingProcess = CurrentValueSubject<Bool, Never>(false)
    private var isSyncing: Bool {
        isSyncingProcess.value
    }
    public var isSyncingPublisher: AnyPublisher<Bool, Never> {
        isSyncingProcess.eraseToAnyPublisher()
    }
    
    init(coreData: CoreDataStorage, firestore: FirestoreRepository, firebaseStorage: FirebaseStorageClient, networkClient: NetworkMonitorClient) {
        self.coreData = coreData
        self.firestore = firestore
        self.firebaseStorage = firebaseStorage
        self.networkClient = networkClient
        
        networkClient.isConnectedPublisher
            .removeDuplicates()
            .sink { isConnected in
                isConnected ? self.scheduleSync() : nil
            }
            .store(in: &cancellables)
    }
    
    private var syncTask: _Concurrency.Task<Void, Never>?
    private let allSyncedSubject = PassthroughSubject<Bool, Never>()
    public var allSyncedPublisher: AnyPublisher<Bool, Never> {
        allSyncedSubject.eraseToAnyPublisher()
    }

    public func scheduleSync() {
        guard syncTask == nil else { return }
        syncTask = _Concurrency.Task { [weak self] in
            defer { self?.syncTask = nil }
            await self?.syncIfNeeded()
        }
    }
    
    public func syncIfNeeded() async {
        guard networkClient.isConnected else { return }
        guard !isSyncing else { return }
        
        isSyncingProcess.send(true)
        do {
            try await pushLocalChanges()
            try await pullRemoteChanges()
            allSyncedSubject.send(true)
        } catch {
            print("Sync failed:", error)
            allSyncedSubject.send(false)
        }
        isSyncingProcess.send(false)
    }
    
    private func pushLocalChanges() async throws {
        try await pushLocalCategoryChanges()
        try await pushLocalTaskChanges()
        try coreData.saveContext()
    }
    
    private func pushLocalCategoryChanges() async throws {
        let categoryEntities = try await coreData.fetchCategoryEntities()
        let pendingCategories = categoryEntities.filter { $0.syncStatus != .synced }
        
        for category in pendingCategories {
            let categoryDTO = CategoryDTO(from: category)
            
            switch category.syncStatus {
            case .pendingCreate:
                try await firestore.createCategory(categoryDTO)
                category.syncStatus = .synced
            case .pendingUpdate:
                try await firestore.updateCategory(category: categoryDTO)
                category.syncStatus = .synced
            case .pendingDelete:
                try await firestore.deleteCategory(id: categoryDTO.id)
                guard let uuid = UUID(uuidString: categoryDTO.id) else { continue }
                try await coreData.hardDelete(categoryID: uuid)
            case .synced:
                continue
            }
        }
    }
    
    private func pushLocalTaskChanges() async throws {
        let taskEntities = try await coreData.fetchTaskEntities()
        let pendingTasks = taskEntities.filter { $0.syncStatus != .synced }
        
        for task in pendingTasks {
            try await syncMediaIfNeeded(for: task)
            let taskDTO = TaskDTO(using: task)
            
            switch task.syncStatus {
            case .pendingCreate:
                try await firestore.createTask(taskDTO)
                task.syncStatus = .synced
            case .pendingUpdate:
                try await firestore.updateTask(task: taskDTO)
                task.syncStatus = .synced
            case .pendingDelete:
                try await firestore.deleteTask(id: taskDTO.id)
                guard let uuid = UUID(uuidString: taskDTO.id) else { continue }
                try await coreData.hardDelete(taskID: uuid)
            case .synced:
                continue
            }
        }
    }
    
    private func localItemURL(from fileName: String?) throws -> URL {
        guard let fileName = fileName, fileName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false else {
            throw NSError(domain: "No file name given", code: 404)
        }
        let fileManager = FileManager.default
        let appSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let mediaFolder = appSupport.appendingPathComponent("media", isDirectory: true)
        
        if fileManager.fileExists(atPath: mediaFolder.path) {
            return mediaFolder.appendingPathComponent(fileName)
        }
        throw NSError(domain: "Couldn't find local media url", code: 404)
    }
    
    private func syncMediaIfNeeded(for task: TaskEntity) async throws {
        guard let mediaSet = task.media else { return }
        
        var toDelete: [MediaEntity] = []
        
        for media in mediaSet {
            if media.syncStatus == .synced || media.syncStatus == .uploading {
                continue
            }
            if media.syncStatus == .pendingDelete {
                if media.syncStatus == .pendingDelete {
                    if let remoteURL = media.remoteURL {
                        do {
                            try await firebaseStorage.delete(remoteURL: remoteURL)
                        } catch {
                            media.syncStatus = .failed
                            continue
                        }
                    }
                    
                    toDelete.append(media)
                    continue
                }
            } else if media.syncStatus == .pendingCreate {
                let localFileURL = try localItemURL(from: media.localFileName)
                do {
                    media.syncStatus = .uploading
                    
                    let remoteURL = try await firebaseStorage.upload(
                        fileURL: localFileURL,
                        path: storagePath(for: task, media: media)
                    )
                    
                    media.remoteURL = remoteURL.absoluteString
                    media.syncStatus = .synced
                } catch {
                    media.syncStatus = .failed
                    throw error
                }
            }
        }
        
        toDelete.forEach { coreData.context.delete($0) }
        try coreData.saveContext()
    }
    
    private func storagePath(for task: TaskEntity, media: MediaEntity) -> String {
        return "\(firestore.userId() ?? "unknown")/\(media.type)s/\(task.id.uuidString)/\(media.id.uuidString)"
    }
    
    private func pullRemoteChanges() async throws {
        let lastSyncDate = coreData.getLastSyncDate()
        
        // MARK: - Categories
        let remoteCategories = try await firestore.fetchCategoryDTOs(since: lastSyncDate)
        try await syncLocalCategoriesWithRemote(remoteCategories: remoteCategories)
        
        // MARK: - Tasks
        let remoteTasks = try await firestore.fetchTaskDTOs(since: lastSyncDate)
        try await syncLocalTasksWithRemote(remoteTasks: remoteTasks)
        
        // MARK: - Last sync date
        let newLastSyncDate = calculateLastSyncDate(previous: lastSyncDate, categoryDTOs: remoteCategories, taskDTOs: remoteTasks)

        coreData.setLastSyncDate(newLastSyncDate)
    }
    
    private func calculateLastSyncDate(previous: Date, categoryDTOs: [CategoryDTO], taskDTOs: [TaskDTO]) -> Date {
        let timestamps = categoryDTOs.map(\.timestamp) + taskDTOs.map(\.timestamp)
        
        guard let maxTimestamp = timestamps.max() else {
            return previous
        }
        
        return max(previous, Date(timeIntervalSince1970: maxTimestamp))
    }
    
    private func syncLocalCategoriesWithRemote(remoteCategories: [CategoryDTO]) async throws {
        let localCategories = try await coreData.fetchCategoryEntities()
        let localCategoriesMap = Dictionary(uniqueKeysWithValues: localCategories.map { ($0.id, $0) })
        let remoteCategoryIDs = try await firestore.fetchAllCategoryIDs()
        
        for remote in remoteCategories {
            guard let remoteId = UUID(uuidString: remote.id) else {
                print("Broken remote category found")
                continue
            }
            if let local = localCategoriesMap[remoteId] {
                if remote.isDeleted {
                    try await coreData.hardDelete(categoryID: local.id)
                    continue
                }
                if local.syncStatus == .pendingDelete {
                    continue
                }
                if remote.timestamp > local.timestamp {
                    try await coreData.updateCategory( firestore.getCategoryFromDTO(remote))
                }
            } else {
                if !remote.isDeleted {
                    try await coreData.create(category: firestore.getCategoryFromDTO(remote))
                }
            }
        }
        
        for local in localCategoriesMap {
            let idString = local.key.uuidString
            
            if !remoteCategoryIDs.contains(idString) &&
                local.value.syncStatus != .pendingCreate {
                try await coreData.hardDelete(categoryID: local.key)
            }
        }
    }
    
    private func syncLocalTasksWithRemote(remoteTasks: [TaskDTO]) async throws {
        let localTasks = try await coreData.fetchTaskEntities()
        let localTasksMap = Dictionary(uniqueKeysWithValues: localTasks.map { ($0.id, $0) })
        let remoteIDs = try await firestore.fetchAllTaskIDs()
        
        for remote in remoteTasks {
            guard let remoteId = UUID(uuidString: remote.id) else {
                print("Broken remote task found")
                continue
            }
            if let local = localTasksMap[remoteId] {
                if remote.isDeleted {
                    try await coreData.hardDelete(taskID: local.id)
                    continue
                }
                if local.syncStatus == .pendingDelete {
                    continue
                }
                if remote.timestamp > local.timestamp {
                    try await coreData.update(from: remote.toRawTask())
                }
            } else {
                if !remote.isDeleted {
                    try await coreData.create(from: remote.toRawTask())
                }
            }
        }
        
        for local in localTasksMap {
            let idString = local.key.uuidString
            
            if !remoteIDs.contains(idString) &&
                local.value.syncStatus != .pendingCreate {
                try await coreData.hardDelete(taskID: local.key)
            }
        }
    }
}
