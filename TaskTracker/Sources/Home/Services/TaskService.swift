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
import Repositories
import Encryption
import SyncPack

@DependencyClient
public struct TaskService: Sendable {
    @Dependency(\.syncClient) var syncClient

    func fetchTasks() async throws -> [Task] {
        try await syncClient.coreData.fetchTasks()
    }
    func fetchTasksForCategory(id: UUID) async throws -> [Task] {
        try await syncClient.coreData.fetchTasks(for: id)
    }
    func fetchCategories() async throws -> [TaskCategory] {
        try await syncClient.coreData.fetchCategories()
    }
    func saveTask(_ task: Task) async throws {
        try await syncClient.coreData.create(task: task)
        syncClient.scheduleSync()
    }
    func saveCategory(_ category: TaskCategory) async throws {
        try await syncClient.coreData.create(category: category)
        syncClient.scheduleSync()
    }
    func updateTask(_ task: Task) async throws {
        try await syncClient.coreData.update(task: task)
        syncClient.scheduleSync()
    }
    func updateCategory(_ category: TaskCategory) async throws {
        try await syncClient.coreData.updateCategory(category)
        syncClient.scheduleSync()
    }
    func deleteTask(with id: UUID) async throws {
        try await syncClient.coreData.softDelete(taskID: id)
        syncClient.scheduleSync()
    }
    func deleteCategory(id: UUID) async throws {
        try await syncClient.coreData.softDelete(categoryID: id)
        let taskEntities = try await syncClient.coreData.fetchTaskEntities(for: id)
        try await syncClient.coreData.softDelete(taskEntities: taskEntities)
        syncClient.scheduleSync()
    }
    func decryptTask(task: Task) async throws -> Task {
        return try await syncClient.coreData.fetchDecryptedTask(id: task.id)
    }
}

extension TaskService: DependencyKey {
    public static let liveValue: TaskService = Self()
}

public extension DependencyValues {
    var taskClient: TaskService {
        get { self[TaskService.self] }
        set { self[TaskService.self] = newValue }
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
    func deleteCategory(id: UUID) { categories.removeAll { $0.id == id } }
    func decryptTask(task: Task) -> Task { return task }
}
