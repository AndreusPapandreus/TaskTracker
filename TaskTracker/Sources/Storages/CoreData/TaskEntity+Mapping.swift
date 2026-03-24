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
        
        let encoded = try JSONEncoder().encode(task)
        
        if task.isProtected {
            let encrypted = try encrypt(encoded)
            self.payload = encrypted
        } else {
            self.payload = encoded
        }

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
}

extension Task {
    public init(entity: TaskEntity) throws {
        guard let payload = entity.payload else {
            throw NSError(domain: "Missing payload", code: 404)
        }

        let category = entity.category.map(TaskCategory.init(entity:))

        let shouldHideContent =
            entity.isProtected ||
            (entity.category?.isProtected ?? false)

        if shouldHideContent {
            self.init(
                id: entity.id,
                title: entity.title ?? "Unknown",
                description: nil,
                category: category,
                deadline: nil,
                createdAt: nil,
                isProtected: entity.isProtected,
                timestamp: entity.timestamp
            )
        } else {
            let task = try JSONDecoder().decode(Task.self, from: payload)

            self.init(
                id: entity.id,
                title: entity.title ?? "Unknown",
                description: task.description,
                category: category,
                deadline: task.deadline,
                createdAt: task.createdAt,
                isProtected: entity.isProtected,
                timestamp: entity.timestamp
            )
        }
    }
}
