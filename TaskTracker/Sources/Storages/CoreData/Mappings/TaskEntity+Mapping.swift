//
//  TaskEntity+Mapping.swift
//  TaskStorage
//
//  Created by Andrii Sachok on 08.03.2026.
//

import CoreData
import Domain

extension TaskEntity {
    func fill(
        from task: Task,
        newSyncStatus: SyncStatus,
        context: NSManagedObjectContext,
        encrypt: (Data) throws -> Data
    ) throws {
        self.id = task.id
        self.title = task.title
        self.isProtected = task.isProtected
        
        var taskToEncode = task
        taskToEncode.category = nil
        taskToEncode.mediaData = nil
        let encoded = try JSONEncoder().encode(taskToEncode)
        
        if task.isProtected {
            let encrypted = try encrypt(encoded)
            self.payload = encrypted
        } else {
            self.payload = encoded
        }
        
        var oldMedia = self.media ?? []
        let newMedia = self.getMediaFromTask(task, context: context)

        for media in oldMedia {
            if !newMedia.contains(where: { $0.id == media.id }) {
                media.syncStatus = .pendingDelete
            }
        }

        for media in newMedia {
            if !oldMedia.contains(where: { $0.id == media.id }) {
                oldMedia.insert(media)
            }
        }

        self.media = oldMedia

        if let category = task.category {
            self.category = CategoryEntity.findOrCreate(from: category, context: context)
        } else {
            self.category = nil
        }
        
        self.timestamp = task.timestamp
        self.syncStatus = newSyncStatus
        self.wasDeleted = false
    }
    
    func fill(
        from rawTask: RawTask,
        newSyncStatus: SyncStatus,
        context: NSManagedObjectContext
    ) throws {
        guard let uuid = UUID(uuidString: rawTask.id) else { throw NSError(domain: "Missing task id", code: 404) }
        self.id = uuid
        self.title = rawTask.title
        self.isProtected = rawTask.isProtected
        self.payload = rawTask.payload
        self.media = makeMediaEntities(from: rawTask.mediaData, context: context)

        if let categoryId = UUID(uuidString: rawTask.categoryId ?? "") {
            self.category = CategoryEntity.findCategoryEntity(with: categoryId, context: context)
        } else {
            self.category = nil
        }
        
        self.timestamp = rawTask.timestamp
        self.syncStatus = newSyncStatus
        self.wasDeleted = false
    }
    
    public var syncStatus: SyncStatus {
        get { SyncStatus(rawValue: syncStatusRaw) ?? .synced }
        set { syncStatusRaw = newValue.rawValue }
    }
    
    func getMediaFromTask(_ task: Task, context: NSManagedObjectContext) -> Set<MediaEntity> {
        guard let mediaInfo = task.mediaData else { return [] }
        var result: Set<MediaEntity> = []
        let timestamp = Date().timeIntervalSince1970
        
        for item in mediaInfo.items {
            guard let localFileName = item.localFileName else { continue }
            let media = MediaEntity(context: context)
            media.id = item.id
            media.localFileName = localFileName
            media.remoteURL = item.remoteURL?.absoluteString
            media.type = item.type.rawValue
            media.timestamp = timestamp
            media.syncStatusRaw = MediaInfo.SyncStatus.pendingCreate.rawValue
            
            result.insert(media)
        }
        
        return result
    }
    
    func makeMediaEntities(from mediaInfo: MediaInfo?, context: NSManagedObjectContext) -> Set<MediaEntity> {
        guard let items = mediaInfo?.items else { return [] }
        let timestamp = Date().timeIntervalSince1970
        
        return Set(items.map { item in
            let entity = MediaEntity(context: context)
            entity.id = item.id
            entity.localFileName = item.localFileName
            entity.remoteURL = item.remoteURL?.absoluteString
            entity.type = item.type.rawValue
            entity.timestamp = timestamp
            entity.syncStatusRaw = MediaInfo.SyncStatus.pendingCreate.rawValue
            return entity
        })
    }
}

extension Task {
    public init(entity: TaskEntity) throws {
        guard let payload = entity.payload else {
            throw NSError(domain: "Missing payload", code: 404)
        }

        let category = entity.category.map(TaskCategory.init(entity:))
        var mediaData: MediaInfo?
        if let entities = entity.media {
            mediaData = MediaInfo(items: entities.map { e in
                MediaItem(
                    localFileName: e.localFileName,
                    remoteURL: URL(string: e.remoteURL ?? ""),
                    type: MediaType(rawValue: e.type) ?? .image
                )
            })
        }

        let shouldHideContent =
            entity.isProtected ||
            (entity.category?.isProtected ?? false)

        if shouldHideContent {
            self.init(
                id: entity.id,
                title: entity.title ?? "Unknown",
                description: nil,
                category: category,
                mediaData: mediaData,
                deadline: nil,
                createdAt: nil,
                isProtected: entity.isProtected,
                timestamp: entity.timestamp
            )
        } else {
            var decodedTask = try JSONDecoder().decode(Task.self, from: payload)
            decodedTask.mediaData = mediaData

            self.init(
                id: entity.id,
                title: entity.title ?? "Unknown",
                description: decodedTask.description,
                category: category,
                mediaData: decodedTask.mediaData,
                deadline: decodedTask.deadline,
                createdAt: decodedTask.createdAt,
                isProtected: entity.isProtected,
                timestamp: entity.timestamp
            )
        }
    }
}
