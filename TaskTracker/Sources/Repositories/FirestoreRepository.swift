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

protocol TasksRepositoryProtocol {
    func createTask(_ task: Task) async throws
    func fetchTask(id: String) async throws -> Task
    func fetchTasks(categoryId: String) async throws -> [Task]
    func fetchDecryptedTask(id: String) async throws -> Task
    func fetchTasks() async throws -> [Task]
    
    func updateTask(task: Task) async throws
    func deleteTask(id: String) async throws
    func deleteCategoryTasks(id: String) async throws
    
    func subscribeToTasks(
        completion: @escaping (Result<[Task], Error>) -> Void
    )
    
    var tasksListener: ListenerRegistration? { get }
}

protocol CategoriesRepositoryProtocol {
    func createCategory(_ category: TaskCategory) async throws
    func fetchCategory(id: String) async throws -> TaskCategory
    func fetchCategories() async throws -> [TaskCategory]
    func updateCategory(category: TaskCategory) async throws
    func deleteCategory(id: String) async throws
    
    func subscribeToCategories(
        completion: @escaping (Result<[TaskCategory], Error>) -> Void
    )
    
    var categoriesListener: ListenerRegistration? { get }
}

final class FirestoreRepository: TasksRepositoryProtocol, @unchecked Sendable {
    var tasksListener: (any ListenerRegistration)?
    var categoriesListener: (any ListenerRegistration)?
    
    private let db: Firestore
    private let encryption = DependencyValues._current.encryptionClient
    private let userId: () -> String?
    private var allCategories: [TaskCategory] = []
    
    init(db: Firestore = .firestore(), userId: @escaping () -> String?) {
        self.db = db
        self.userId = userId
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
    
    func createTask(_ task: Task) async throws {
        let dto: TaskDTO
        let data = try JSONEncoder().encode(task)
        
        if task.isProtected {
            let encrypted = try encryption.encrypt(data)
            
            dto = TaskDTO(id: task.id.uuidString, title: task.title, categoryId: task.category?.id.uuidString, payload: encrypted, isProtected: task.isProtected)
        } else {
            dto = TaskDTO(id: task.id.uuidString, title: task.title, categoryId: task.category?.id.uuidString, payload: data, isProtected: task.isProtected)
        }
        
        try userCollection(.tasks)
            .document(dto.id)
            .setData(from: dto)
    }
    
    func fetchTask(id: String) async throws -> Domain.Task {
        let doc = try await userCollection(.tasks)
            .document(id)
            .getDocument()
        
        let dto = try doc.data(as: TaskDTO.self)
        return try dto.toDomain(categories: allCategories)
    }
    
    func fetchTasks(categoryId: String) async throws -> [Task] {
        let snapshot = try await userCollection(.tasks)
            .whereField("categoryId", isEqualTo: categoryId)
            .getDocuments()
        
        return try snapshot.documents.map { doc in
            let dto = try doc.data(as: TaskDTO.self)
            return try dto.toDomain(categories: allCategories)
        }
    }
    
    func fetchDecryptedTask(id: String) async throws -> Task {
        let doc = try await userCollection(.tasks)
            .document(id)
            .getDocument()
        
        let dto = try doc.data(as: TaskDTO.self)
        
        let decrypted = try encryption.decrypt(dto.payload)
        return try JSONDecoder().decode(Task.self, from: decrypted)
    }
    
    func fetchTasks() async throws -> [Domain.Task] {
        let snapshot = try await userCollection(.tasks).getDocuments()
        
        return try snapshot.documents.map { doc in
            let dto = try doc.data(as: TaskDTO.self)
            return try dto.toDomain(categories: allCategories)
        }
    }
    
    func updateTask(task: Task) async throws {
        try await createTask(task)
    }
    
    func deleteTask(id: String) async throws {
        try await userCollection(.tasks)
            .document(id)
            .delete()
    }
    
    func deleteCategoryTasks(id: String) async throws {
        let collectionRef = try userCollection(.tasks)
        
        let querySnapshot = try await collectionRef
            .whereField("categoryId", isEqualTo: id)
            .getDocuments()

        guard !querySnapshot.documents.isEmpty else { return }
        let batch = collectionRef.firestore.batch()

        for document in querySnapshot.documents {
            batch.deleteDocument(document.reference)
        }

        try await batch.commit()
    }
    
    func subscribeToTasks(completion: @escaping (Result<[Domain.Task], any Error>) -> Void) {
        tasksListener = try? userCollection(.tasks)
            .addSnapshotListener { snapshot, error in
                
                if let error {
                    completion(.failure(error))
                    return
                }
                
                guard let snapshot else { return }
                
                do {
                    let tasks = try snapshot.documents.map {
                        try $0.data(as: TaskDTO.self).toDomain(categories: self.allCategories)
                    }
                    completion(.success(tasks))
                } catch {
                    completion(.failure(error))
                }
            }
    }

    func stopListening() {
        tasksListener?.remove()
        tasksListener = nil
        categoriesListener?.remove()
        categoriesListener = nil
    }
}

extension FirestoreRepository: CategoriesRepositoryProtocol {
    func createCategory(_ category: Domain.TaskCategory) async throws {
        try userCollection(.categories)
            .document(category.id.uuidString)
            .setData(from: category)
    }
    
    func fetchCategory(id: String) async throws -> Domain.TaskCategory {
        let doc = try await userCollection(.categories)
            .document(id)
            .getDocument()
        
        let dto = try doc.data(as: CategoryDTO.self)
        let category = try dto.toDomain()
        if let index = self.allCategories.firstIndex(where: {$0.id == category.id}) {
            self.allCategories[index] = category
        }
        return category
    }
    
    func fetchCategories() async throws -> [Domain.TaskCategory] {
        let snapshot = try await userCollection(.categories).getDocuments()
        
        let allCategories = try snapshot.documents.map { doc in
            let dto = try doc.data(as: CategoryDTO.self)
            return try dto.toDomain()
        }
        self.allCategories = allCategories
        return allCategories
    }
    
    func updateCategory(category: Domain.TaskCategory) async throws {
        try await createCategory(category)
    }
    
    func deleteCategory(id: String) async throws {
        try await userCollection(.categories)
            .document(id)
            .delete()
    }
    
    func subscribeToCategories(completion: @escaping (Result<[Domain.TaskCategory], any Error>) -> Void) {
        categoriesListener = try? userCollection(.categories)
            .addSnapshotListener { snapshot, error in
                
                if let error {
                    completion(.failure(error))
                    return
                }
                
                guard let snapshot else { return }
                
                do {
                    let categories = try snapshot.documents.map {
                        try $0.data(as: CategoryDTO.self).toDomain()
                    }
                    completion(.success(categories))
                } catch {
                    completion(.failure(error))
                }
            }
    }
}
