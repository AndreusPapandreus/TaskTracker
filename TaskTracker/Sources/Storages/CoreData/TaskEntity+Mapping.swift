//
//  TaskEntity+Mapping.swift
//  TaskStorage
//
//  Created by Andrii Sachok on 08.03.2026.
//

import CoreData
import Domain

extension TaskEntity {
    func update(from task: Task, context: NSManagedObjectContext) {
        self.id = task.id
        self.title = task.title
        self.taskDescription = task.description
        self.deadline = task.deadline
        self.createdAt = task.createdAt
        
        if let category = task.category {
            self.category = CategoryEntity.findOrCreate(from: category, context: context)
        } else {
            self.category = nil
        }
    }
}

extension Task {
    init(entity: TaskEntity) {
        let categoryToSet = entity.category.map(TaskCategory.init(entity:))
        
        self.init(id: entity.id ?? UUID(), title: entity.title ?? "Unknown", description: entity.taskDescription, category: categoryToSet, deadline: entity.deadline, createdAt: entity.createdAt ?? Date())
    }
    
    func toEntity(entity: TaskEntity, context: NSManagedObjectContext) {
        entity.id = id
        entity.title = title
        entity.taskDescription = description
        entity.deadline = deadline
        entity.createdAt = createdAt
        if let category {
            entity.category = CategoryEntity.findOrCreate(from: category, context: context)
        } else {
            entity.category = nil
        }
    }
}
