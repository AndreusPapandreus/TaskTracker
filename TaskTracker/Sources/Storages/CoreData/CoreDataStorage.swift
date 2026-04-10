//
//  TaskStorage.swift
//  TaskStorage
//
//  Created by Andrii Sachok on 08.03.2026.
//

import CoreData
import Domain
import Encryption

public final class CoreDataStorage: @unchecked Sendable {
    public let context: NSManagedObjectContext
    private let persistentContainer: NSPersistentContainer
    private let encryptionClient: EncryptionClient
    private let userdefaultsClient: UserDefaultsClient
    
    public init(encryptionClient: EncryptionClient, userdefaultsClient: UserDefaultsClient) {
        let model = Self.makeCoreDataModel()
        
        self.persistentContainer = NSPersistentContainer(
            name: "TaskModel",
            managedObjectModel: model
        )
        
        if let description = self.persistentContainer.persistentStoreDescriptions.first {
            description.shouldMigrateStoreAutomatically = true
            description.shouldInferMappingModelAutomatically = true
        }

        self.persistentContainer.loadPersistentStores { _, error in
            if let error {
                fatalError("CoreData error: \(error)")
            }
        }

        self.context = self.persistentContainer.viewContext
        self.encryptionClient = encryptionClient
        self.userdefaultsClient = userdefaultsClient
    }
    
    static func makeCoreDataModel() -> NSManagedObjectModel {
        let taskEntity = NSEntityDescription()
        taskEntity.name = "TaskEntity"
        taskEntity.managedObjectClassName = NSStringFromClass(TaskEntity.self)
        taskEntity.properties = [
            makeAttribute(name: "id", type: .UUIDAttributeType),
            makeAttribute(name: "title", type: .stringAttributeType),
            makeAttribute(name: "payload", type: .binaryDataAttributeType),
            makeAttribute(name: "isProtected", type: .booleanAttributeType),
            makeAttribute(name: "syncStatusRaw", type: .stringAttributeType),
            makeAttribute(name: "timestamp", type: .doubleAttributeType),
            makeAttribute(name: "wasDeleted", type: .booleanAttributeType)
        ]
        
        let mediaEntity = NSEntityDescription()
        mediaEntity.name = "MediaEntity"
        mediaEntity.managedObjectClassName = NSStringFromClass(MediaEntity.self)

        mediaEntity.properties = [
            makeAttribute(name: "id", type: .UUIDAttributeType),
            makeAttribute(name: "localFileName", type: .stringAttributeType, optional: true),
            makeAttribute(name: "remoteURL", type: .stringAttributeType, optional: true),
            makeAttribute(name: "type", type: .stringAttributeType),
            makeAttribute(name: "syncStatusRaw", type: .stringAttributeType),
            makeAttribute(name: "timestamp", type: .doubleAttributeType)
        ]
        
        let taskToMedia = NSRelationshipDescription()
        taskToMedia.name = "media"
        taskToMedia.destinationEntity = mediaEntity
        taskToMedia.minCount = 0
        taskToMedia.maxCount = 0
        taskToMedia.deleteRule = .cascadeDeleteRule
        taskToMedia.isOptional = true
        taskToMedia.isOrdered = false
        
        let mediaToTask = NSRelationshipDescription()
        mediaToTask.name = "task"
        mediaToTask.destinationEntity = taskEntity
        mediaToTask.minCount = 0
        mediaToTask.maxCount = 1
        mediaToTask.deleteRule = .nullifyDeleteRule
        mediaToTask.isOptional = true
        
        taskToMedia.inverseRelationship = mediaToTask
        mediaToTask.inverseRelationship = taskToMedia
        
        taskEntity.properties.append(taskToMedia)
        mediaEntity.properties.append(mediaToTask)

        let categoryEntity = NSEntityDescription()
        categoryEntity.name = "CategoryEntity"
        categoryEntity.managedObjectClassName = NSStringFromClass(CategoryEntity.self)
        categoryEntity.properties = [
            makeAttribute(name: "id", type: .UUIDAttributeType),
            makeAttribute(name: "name", type: .stringAttributeType),
            makeAttribute(name: "categoryDescription", type: .stringAttributeType, optional: true),
            makeAttribute(name: "colorHex", type: .stringAttributeType, optional: true),
            makeAttribute(name: "isProtected", type: .booleanAttributeType),
            makeAttribute(name: "timestamp", type: .doubleAttributeType),
            makeAttribute(name: "syncStatusRaw", type: .stringAttributeType),
            makeAttribute(name: "wasDeleted", type: .booleanAttributeType)
        ]

        let taskToCategory = NSRelationshipDescription()
        taskToCategory.name = "category"
        taskToCategory.destinationEntity = categoryEntity
        taskToCategory.minCount = 0
        taskToCategory.maxCount = 1
        taskToCategory.deleteRule = .nullifyDeleteRule
        taskToCategory.isOptional = true

        let categoryToTasks = NSRelationshipDescription()
        categoryToTasks.name = "tasks"
        categoryToTasks.destinationEntity = taskEntity
        categoryToTasks.minCount = 0
        categoryToTasks.maxCount = 0
        categoryToTasks.deleteRule = .nullifyDeleteRule
        categoryToTasks.isOptional = true

        taskToCategory.inverseRelationship = categoryToTasks
        categoryToTasks.inverseRelationship = taskToCategory

        taskEntity.properties.append(taskToCategory)
        categoryEntity.properties.append(categoryToTasks)

        let model = NSManagedObjectModel()
        model.entities = [taskEntity, categoryEntity, mediaEntity]
        return model
    }
    
    static func makeAttribute(name: String, type: NSAttributeType, optional: Bool = false) -> NSAttributeDescription {
        let attr = NSAttributeDescription()
        attr.name = name
        attr.attributeType = type
        attr.isOptional = optional
        return attr
    }
    
    public static let lastSyncKey = "lastSyncDate"

    public func getLastSyncDate() -> Date {
        if let date: Date = userdefaultsClient.getValue(forKey: CoreDataStorage.lastSyncKey) {
            return date
        } else {
            return Date(timeIntervalSince1970: 0)
        }
    }
    
    public func setLastSyncDate(_ date: Date) {
        userdefaultsClient.setValue(date, for: CoreDataStorage.lastSyncKey)
    }
    
    public func saveContext() throws {
        if context.hasChanges {
            try context.save()
        }
    }
    
    public func resetStore() throws {
        guard let storeURL = persistentContainer.persistentStoreDescriptions.first?.url else { return }
        
        try persistentContainer.persistentStoreCoordinator.destroyPersistentStore(
            at: storeURL,
            ofType: NSSQLiteStoreType,
            options: nil
        )
        
        try persistentContainer.persistentStoreCoordinator.addPersistentStore(
            ofType: NSSQLiteStoreType,
            configurationName: nil,
            at: storeURL,
            options: nil
        )
    }
    
    // MARK: - TasksPart
    
    public func create(task: Task) async throws {
        try await context.perform {
            let entity = TaskEntity(context: self.context)
            try entity.fill(from: task, newSyncStatus: .pendingCreate, context: self.context, encrypt: self.encryptionClient.encrypt)
            try self.context.save()
        }
    }
    
    public func create(from rawTask: RawTask) async throws {
        try await context.perform {
            let entity = TaskEntity(context: self.context)
            try entity.fill(from: rawTask, newSyncStatus: .synced, context: self.context)
            try self.context.save()
        }
    }
    
    public func fetchTasks() async throws -> [Task] {
        let tasks = try await context.perform {
            let request: NSFetchRequest<TaskEntity> = TaskEntity.fetchRequest()
            request.predicate = NSPredicate(
                format: "syncStatusRaw != %@",
                SyncStatus.pendingDelete.rawValue
            )
            let entities = try self.context.fetch(request)
            return try entities.map { try Task(entity: $0) }
        }
        return tasks
    }
    
    public func fetchTaskEntities() async throws -> [TaskEntity] {
        try await context.perform {
            let request: NSFetchRequest<TaskEntity> = TaskEntity.fetchRequest()
            let entities = try self.context.fetch(request)
            return entities
        }
    }
    
    public func fetchTaskEntities(for categoryId: UUID) async throws -> [TaskEntity] {
        try await context.perform {
            let request: NSFetchRequest<TaskEntity> = TaskEntity.fetchRequest()
            request.predicate = NSPredicate(
                format: "category.id == %@",
                categoryId as CVarArg
            )
            return try self.context.fetch(request)
        }
    }
    
    public func fetchDecryptedTask(id: UUID) async throws -> Task {
        try await context.perform {
            let request: NSFetchRequest<TaskEntity> = TaskEntity.fetchRequest()
            request.fetchLimit = 1
            request.predicate = NSPredicate(
                format: "id == %@ AND syncStatusRaw != %@",
                id as CVarArg,
                SyncStatus.pendingDelete.rawValue
            )
            
            guard let entity = try self.context.fetch(request).first else {
                throw NSError(domain: "Task not found or was deleted", code: 404)
            }
            guard let payload = entity.payload else {
                throw NSError(domain: "Missing payload", code: 404)
            }
            
            let decryptedPart = try self.encryptionClient.decrypt(payload)
            var decryptedTask = try JSONDecoder().decode(Task.self, from: decryptedPart)
            
            if let category = entity.category {
                decryptedTask.category = TaskCategory(entity: category)
            }
            
            if let media = entity.media {
                decryptedTask.mediaData = MediaInfo(items: media.map({ $0.getMediaItem() }))
            }
            
            return decryptedTask
        }
    }
    
    public func fetchTaskEntity(id: UUID) async throws -> TaskEntity {
        try await context.perform {
            let request: NSFetchRequest<TaskEntity> = TaskEntity.fetchRequest()
            request.fetchLimit = 1
            request.predicate = NSPredicate(format: "id == %@", id as CVarArg)
            
            guard let entity = try self.context.fetch(request).first else {
                throw NSError(domain: "Task not found", code: 404)
            }
            
            return entity
        }
    }
    
    public func fetchTasks(for categoryID: UUID) async throws -> [Task] {
        try await context.perform {
            let request: NSFetchRequest<TaskEntity> = TaskEntity.fetchRequest()
            
            request.predicate = NSPredicate(
                format: "category.id == %@ AND syncStatusRaw != %@",
                categoryID as CVarArg,
                SyncStatus.pendingDelete.rawValue
            )
            
            let entities = try self.context.fetch(request)
            return try entities.map { try Task(entity: $0) }
        }
    }
    
    public func update(task: Task) async throws {
        try await context.perform {
            let request: NSFetchRequest<TaskEntity> = TaskEntity.fetchRequest()
            request.predicate = NSPredicate(format: "id == %@", task.id as CVarArg)
            
            guard let entity = try self.context.fetch(request).first else { return }
            
            try entity.fill(from: task, newSyncStatus: .pendingUpdate, context: self.context, encrypt: self.encryptionClient.encrypt)
            try self.context.save()
        }
    }
    
    public func update(from rawTask: RawTask) async throws {
        try await context.perform {
            guard let uuid = UUID(uuidString: rawTask.id) else { throw NSError(domain: "Wrong id in raw task", code: 404) }
            let request: NSFetchRequest<TaskEntity> = TaskEntity.fetchRequest()
            request.predicate = NSPredicate(format: "id == %@", uuid as CVarArg)
            request.fetchLimit = 1
            
            let existing = try self.context.fetch(request).first
            
            do {
                if let existing {
                    try existing.fill(from: rawTask, newSyncStatus: .synced, context: self.context)
                } else {
                    print("Creating a task entity that should have been updated. May be unexpected")
                    let newEntity = TaskEntity(context: self.context)
                    try newEntity.fill(from: rawTask, newSyncStatus: .synced, context: self.context)
                }
                try self.context.save()
            } catch {
                print("Couldn't fill data from raw task in the entity")
            }
        }
    }
    
    public func softDelete(taskID: UUID) async throws {
        try await context.perform {
            let request: NSFetchRequest<TaskEntity> = TaskEntity.fetchRequest()
            request.predicate = NSPredicate(format: "id == %@", taskID as CVarArg)
            
            if let entity = try self.context.fetch(request).first {
                entity.syncStatus = .pendingDelete
                entity.media?.forEach({ $0.syncStatus = .pendingDelete })
                try self.context.save()
            }
        }
    }
    
    public func softDelete(taskEntities: [TaskEntity]) async throws {
        try await context.perform {
            taskEntities.forEach({ $0.syncStatus = .pendingDelete })
            try self.context.save()
        }
    }
    
    public func hardDelete(taskID: UUID) async throws {
        try await context.perform {
            let request: NSFetchRequest<TaskEntity> = TaskEntity.fetchRequest()
            request.predicate = NSPredicate(format: "id == %@", taskID as CVarArg)
            
            if let entity = try self.context.fetch(request).first {
                self.context.delete(entity)
                try self.context.save()
            }
        }
    }
    
    // MARK: - TaskCategoriesPart

    public func fetchCategories() async throws -> [TaskCategory] {
        let categories = try await context.perform {
            let request: NSFetchRequest<CategoryEntity> = CategoryEntity.fetchRequest()
            request.predicate = NSPredicate(
                format: "syncStatusRaw != %@",
                SyncStatus.pendingDelete.rawValue
            )
            return try self.context.fetch(request).map(TaskCategory.init)
        }
        return categories
    }
    
    public func fetchCategoryEntities() async throws -> [CategoryEntity] {
        try await context.perform {
            let request: NSFetchRequest<CategoryEntity> = CategoryEntity.fetchRequest()
            let entities = try self.context.fetch(request)
            return entities
        }
    }
    
    public func fetchCategoryEntity(id: UUID) async throws -> CategoryEntity {
        try await context.perform {
            let request: NSFetchRequest<CategoryEntity> = CategoryEntity.fetchRequest()
            request.fetchLimit = 1
            request.predicate = NSPredicate(format: "id == %@", id as CVarArg)
            
            guard let entity = try self.context.fetch(request).first else {
                throw NSError(domain: "Category not found", code: 404)
            }
            
            return entity
        }
    }
    
    public func create(category: TaskCategory) async throws {
        try await context.perform {
            let entity = CategoryEntity(context: self.context)
            entity.update(from: category, newSyncStatus: .pendingCreate, context: self.context)
            try self.context.save()
        }
    }
    
    public func updateCategory(_ category: TaskCategory) async throws {
        try await context.perform {
            let request: NSFetchRequest<CategoryEntity> = CategoryEntity.fetchRequest()
            request.predicate = NSPredicate(format: "id == %@", category.id as CVarArg)
            
            guard let entity = try self.context.fetch(request).first else { return }
            entity.update(from: category, newSyncStatus: .pendingUpdate, context: self.context)
            try self.context.save()
        }
    }
    
    public func softDelete(categoryID: UUID) async throws {
        try await context.perform {
            let request: NSFetchRequest<CategoryEntity> = CategoryEntity.fetchRequest()
            request.predicate = NSPredicate(format: "id == %@", categoryID as CVarArg)
            
            if let entity = try self.context.fetch(request).first {
                entity.syncStatus = .pendingDelete
                try self.context.save()
            }
        }
    }
    
    public func hardDelete(categoryID: UUID) async throws {
        try await context.perform {
            let request: NSFetchRequest<CategoryEntity> = CategoryEntity.fetchRequest()
            request.predicate = NSPredicate(format: "id == %@", categoryID as CVarArg)
            
            if let entity = try self.context.fetch(request).first {
                self.context.delete(entity)
                try self.context.save()
            }
        }
    }
}
