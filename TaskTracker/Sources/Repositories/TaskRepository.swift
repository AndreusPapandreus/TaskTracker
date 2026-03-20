//
//  File.swift
//  TaskTracker
//
//  Created by Andrii Sachok on 08.03.2026.
//

import Foundation
import ComposableArchitecture
import Domain
import Storages
import Encryption

@DependencyClient
public struct TaskRepositoryClient: Sendable {
    public var fetchTasks: @Sendable () async throws -> [Task]
    public var fetchTasksForCategory: @Sendable (UUID) async throws -> [Task]
    public var fetchCategories: @Sendable () async throws -> [TaskCategory]
    public var saveTask: @Sendable (Task) async throws -> Void
    public var saveCategory: @Sendable (TaskCategory) async throws -> Void
    public var updateTask: @Sendable (Task) async throws -> Void
    public var updateCategory: @Sendable (TaskCategory) async throws -> Void
    public var deleteTask: @Sendable (UUID) async throws -> Void
    public var deleteCategoryTasks: @Sendable (UUID) async throws -> Void
    public var deleteCategory: @Sendable (UUID) async throws -> Void
    public var decryptTask: @Sendable (Task) async throws -> Task
}

extension TaskRepositoryClient: DependencyKey {
    static let localStorage = CoreDataStorage()
    static let firestore = FirestoreRepository(userId: { UserDefaultsManager.shared.user?.id })

    public static var liveValue: TaskRepositoryClient {
        return TaskRepositoryClient(
            fetchTasks: {
//                try await localStorage.fetchTasks()
                try await firestore.fetchTasks()
            },
            fetchTasksForCategory: { uuid in
//                try await localStorage.fetchTasks(for: uuid)
                try await firestore.fetchTasks(categoryId: uuid.uuidString)
            },
            fetchCategories: {
//                try await localStorage.fetchCategories()
                try await firestore.fetchCategories()
            },
            saveTask: { task in
//                try await localStorage.create(task: task, encrypt: encryption.encrypt)
                try await firestore.createTask(task)
            },
            saveCategory: { category in
//                try await localStorage.create(category: category)
                try await firestore.createCategory(category)
            },
            updateTask: { task in
//                try await localStorage.update(task: task, encrypt: encryption.encrypt)
                try await firestore.updateTask(task: task)
            },
            updateCategory: { category in
//                try await localStorage.updateCategory(category)
                try await firestore.updateCategory(category: category)
            },
            deleteTask: { id in
//                try await localStorage.delete(taskID: id)
                try await firestore.deleteTask(id: id.uuidString)
            },
            deleteCategoryTasks: { id in
                try await firestore.deleteCategoryTasks(id: id.uuidString)
            },
            deleteCategory: { id in
//                try await localStorage.deleteCategory(id: id)
                try await firestore.deleteCategory(id: id.uuidString)
            },
            decryptTask: { task in
//                let entity = try await localStorage.fetchTaskEntity(id: task.id)
//                
//                guard let payload = entity.payload else {
//                    throw NSError(domain: "Missing payload", code: 404)
//                }
//                let decrypted = try encryption.decrypt(payload)
//                
//                return try JSONDecoder().decode(Task.self, from: decrypted)
                try await firestore.fetchDecryptedTask(id: task.id.uuidString)
            }
        )
    }

    public static var previewValue: TaskRepositoryClient {
        let actorTasks = PreviewTasksActor()

        return TaskRepositoryClient(
            fetchTasks: {
                await actorTasks.fetchTasks()
            },
            fetchTasksForCategory: { uuid in
                await actorTasks.fetchTasks(id: uuid)
            },
            fetchCategories: {
                await actorTasks.fetchCategories()
            },
            saveTask: { task in
                await actorTasks.create(task: task)
            },
            saveCategory: { category in
                await actorTasks.create(category: category)
            },
            updateTask: { task in
                await actorTasks.update(task: task)
            },
            updateCategory: { category in
                await actorTasks.update(category: category)
            },
            deleteTask: { id in
                await actorTasks.deleteTask(id: id)
            },
            deleteCategoryTasks: { id in
                await actorTasks.deleteCategoryTasks(id: id)
            },
            deleteCategory: { id in
                await actorTasks.deleteCategory(id: id)
            },
            decryptTask: { task in
                await actorTasks.decryptTask(task: task)
            }
        )
    }
}

public extension DependencyValues {
    var taskClient: TaskRepositoryClient {
        get { self[TaskRepositoryClient.self] }
        set { self[TaskRepositoryClient.self] = newValue }
    }
}

actor PreviewTasksActor {
    private var tasks: [Task] = [Task.mock(), Task.mock()]
    private var categories: [TaskCategory] = [TaskCategory.mock(), TaskCategory.mock()]
    
    func fetchTasks() -> [Task] { tasks }
    func fetchTasks(id: UUID) -> [Task] {
        return tasks.filter({$0.category?.id == id})
    }
    func fetchCategories() -> [TaskCategory] { categories }
    func create(task: Task) { tasks.append(task) }
    func create(category: TaskCategory) { categories.append(category) }
    func update(task: Task) {
        if let index = tasks.firstIndex(where: { $0.id == task.id }) {
            tasks[index] = task
        }
    }
    func update(category: TaskCategory) {
        if let index = categories.firstIndex(where: { $0.id == category.id }) {
            categories[index] = category
        }
    }
    func deleteTask(id: UUID) { tasks.removeAll { $0.id == id } }
    func deleteCategoryTasks(id: UUID) { tasks.removeAll { $0.category?.id == id } }
    func deleteCategory(id: UUID) { categories.removeAll { $0.id == id } }
    func decryptTask(task: Task) -> Task { return task }
}
