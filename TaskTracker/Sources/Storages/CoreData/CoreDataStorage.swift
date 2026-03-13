//
//  TaskStorage.swift
//  TaskStorage
//
//  Created by Andrii Sachok on 08.03.2026.
//

import CoreData
import Domain

public final class CoreDataStorage: @unchecked Sendable {
    
    private let context: NSManagedObjectContext
    
    public init() {
        let model = Self.makeCoreDataModel()
        
        let container = NSPersistentContainer(
            name: "TaskModel",
            managedObjectModel: model
        )

        container.loadPersistentStores { _, error in
            if let error {
                fatalError("CoreData error: \(error)")
            }
        }

        self.context = container.viewContext
    }
    
    static func makeCoreDataModel() -> NSManagedObjectModel {
        let taskEntity = NSEntityDescription()
        taskEntity.name = "TaskEntity"
        taskEntity.managedObjectClassName = NSStringFromClass(TaskEntity.self)
        taskEntity.properties = [
            makeAttribute(name: "id", type: .UUIDAttributeType),
            makeAttribute(name: "title", type: .stringAttributeType),
            makeAttribute(name: "taskDescription", type: .stringAttributeType, optional: true),
            makeAttribute(name: "deadline", type: .dateAttributeType, optional: true),
            makeAttribute(name: "createdAt", type: .dateAttributeType),
        ]

        let categoryEntity = NSEntityDescription()
        categoryEntity.name = "CategoryEntity"
        categoryEntity.managedObjectClassName = NSStringFromClass(CategoryEntity.self)
        categoryEntity.properties = [
            makeAttribute(name: "id", type: .UUIDAttributeType),
            makeAttribute(name: "name", type: .stringAttributeType),
            makeAttribute(name: "categoryDescription", type: .stringAttributeType),
            makeAttribute(name: "colorHex", type: .stringAttributeType)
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
        categoryToTasks.deleteRule = .cascadeDeleteRule
        categoryToTasks.isOptional = true

        taskToCategory.inverseRelationship = categoryToTasks
        categoryToTasks.inverseRelationship = taskToCategory

        taskEntity.properties.append(taskToCategory)
        categoryEntity.properties.append(categoryToTasks)

        let model = NSManagedObjectModel()
        model.entities = [taskEntity, categoryEntity]
        return model
    }
    
    static func makeAttribute(name: String, type: NSAttributeType, optional: Bool = false) -> NSAttributeDescription {
        let attr = NSAttributeDescription()
        attr.name = name
        attr.attributeType = type
        attr.isOptional = optional
        return attr
    }
    
    // MARK: - TasksPart
    
    public func create(task: Task) async throws {
        try await context.perform {
            let entity = TaskEntity(context: self.context)
            task.toEntity(entity: entity, context: self.context)
            try self.context.save()
        }
    }
    
    public func fetchTasks() async throws -> [Task] {
        let tasks = try await context.perform {
            let request: NSFetchRequest<TaskEntity> = TaskEntity.fetchRequest()
            let entities = try self.context.fetch(request)
            return entities.map(Task.init)
        }
        return tasks
    }
    
    public func fetchTasks(for categoryID: UUID) async throws -> [Task] {
        try await context.perform {
            let request: NSFetchRequest<TaskEntity> = TaskEntity.fetchRequest()
            
            request.predicate = NSPredicate(
                format: "category.id == %@",
                categoryID as CVarArg
            )
            
            let entities = try self.context.fetch(request)
            return entities.map(Task.init)
        }
    }
    
    public func update(task: Task) async throws {
        try await context.perform {
            let request: NSFetchRequest<TaskEntity> = TaskEntity.fetchRequest()
            request.predicate = NSPredicate(format: "id == %@", task.id as CVarArg)
            
            guard let entity = try self.context.fetch(request).first else { return }
            
            entity.update(from: task, context: self.context)
            try self.context.save()
        }
    }
    
    public func delete(taskID: UUID) async throws {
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
            return try self.context.fetch(request).map(TaskCategory.init)
        }
        return categories
    }
    
    public func create(category: TaskCategory) async throws {
        try await context.perform {
            let entity = CategoryEntity(context: self.context)
            entity.id = category.id
            entity.name = category.name
            entity.categoryDescription = category.description
            entity.colorHex = category.colorHex
            
            try self.context.save()
        }
    }
    
    public func updateCategory(_ category: TaskCategory) async throws {
        try await context.perform {
            let request: NSFetchRequest<CategoryEntity> = CategoryEntity.fetchRequest()
            request.predicate = NSPredicate(format: "id == %@", category.id as CVarArg)
            
            guard let entity = try self.context.fetch(request).first else { return }
            
            entity.update(from: category, context: self.context)
            
            try self.context.save()
        }
    }
    
    public func deleteCategory(id: UUID) async throws {
        try await context.perform {
            let request: NSFetchRequest<CategoryEntity> = CategoryEntity.fetchRequest()
            request.predicate = NSPredicate(format: "id == %@", id as CVarArg)
            
            guard let entity = try self.context.fetch(request).first else { return }
            self.context.delete(entity)
            try self.context.save()
        }
    }
}
