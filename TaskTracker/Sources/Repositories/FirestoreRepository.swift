//
//  File.swift
//  TaskTracker
//
//  Created by Andrii Sachok on 17.03.2026.
//

import Foundation
import FirebaseFirestore
import Domain
import Storages
import ComposableArchitecture
import Encryption
import CoreData

protocol TasksRepositoryProtocol {
    func createTask(_ task: TaskDTO) async throws
    func updateTask(task: TaskDTO) async throws
    func deleteTask(id: String) async throws
    
    var tasksListener: ListenerRegistration? { get }
}

protocol CategoriesRepositoryProtocol {
    func createCategory(_ category: CategoryDTO) async throws
    func updateCategory(category: CategoryDTO) async throws
    func deleteCategory(id: String) async throws
    
    var categoriesListener: ListenerRegistration? { get }
}

public final class FirestoreRepository: TasksRepositoryProtocol, @unchecked Sendable {
    var tasksListener: (any ListenerRegistration)?
    var categoriesListener: (any ListenerRegistration)?
    
    private let db: Firestore
    private let userId: () -> String?
    private let encryptionClient: EncryptionClient
    private var allCategories: [TaskCategory] = []
    
    public init(db: Firestore = .firestore(), userId: @escaping () -> String?, encryptionClient: EncryptionClient) {
        self.db = db
        self.userId = userId
        self.encryptionClient = encryptionClient
    }
    
    deinit {
        stopListening()
    }
    
    private func userCollection(_ collection: Collection) throws -> CollectionReference {
        guard let uid = userId() else {
            throw NSError(domain: "NoUser", code: 0)
        }
        
        return db.collection(Collection.users.rawValue)
            .document(uid)
            .collection(collection.rawValue)
    }
    
    public func createTask(_ task: TaskDTO) async throws {
        try userCollection(.tasks)
            .document(task.id)
            .setData(from: task)
    }
    
    public func fetchAllTaskIDs() async throws -> Set<String> {
        let snapshot = try await userCollection(.tasks).getDocuments()
        return Set(snapshot.documents.map { $0.documentID })
    }
    
    public func fetchTaskDTOs(since date: Date) async throws -> [TaskDTO] {
        let snapshot = try await userCollection(.tasks)
            .whereField("timestamp", isGreaterThan: Double(date.timeIntervalSince1970))
            .getDocuments()
        
        return try snapshot.documents.compactMap { doc in
            return try doc.data(as: TaskDTO.self)
        }
    }
    
    public func updateTask(task: TaskDTO) async throws {
        try await createTask(task)
    }
    
    public func deleteTask(id: String) async throws {
        try await userCollection(.tasks)
            .document(id)
            .updateData([
                "isDeleted": true,
                "timestamp": Double(Date().timeIntervalSince1970)
            ])
    }
    
    func stopListening() {
        tasksListener?.remove()
        tasksListener = nil
        categoriesListener?.remove()
        categoriesListener = nil
    }
}

extension FirestoreRepository: CategoriesRepositoryProtocol {
    public func createCategory(_ category: CategoryDTO) async throws {
        try userCollection(.categories)
            .document(category.id)
            .setData(from: category)
    }
    
    public func fetchAllCategoryIDs() async throws -> Set<String> {
        let snapshot = try await userCollection(.categories).getDocuments()
        return Set(snapshot.documents.map { $0.documentID })
    }
    
    public func fetchCategoryDTOs(since date: Date) async throws -> [CategoryDTO] {
        let snapshot = try await userCollection(.categories)
            .whereField("timestamp", isGreaterThan: Double(date.timeIntervalSince1970))
            .getDocuments()
        
        return try snapshot.documents.compactMap { doc in
            return try doc.data(as: CategoryDTO.self)
        }
    }
    
    public func getCategoryFromDTO(_ dto: CategoryDTO) throws -> TaskCategory {
        return try dto.toDomain()
    }
    
    public func updateCategory(category: CategoryDTO) async throws {
        try await createCategory(category)
    }
    
    public func deleteCategory(id: String) async throws {
        try await userCollection(.categories)
            .document(id)
            .updateData([
                "isDeleted": true,
                "timestamp": Double(Date().timeIntervalSince1970)
            ])
    }
}
