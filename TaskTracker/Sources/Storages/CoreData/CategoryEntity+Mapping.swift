//
//  File.swift
//  TaskTracker
//
//  Created by Andrii Sachok on 12.03.2026.
//

import Foundation
import CoreData
import Domain

extension CategoryEntity {
    static func findOrCreate(from category: TaskCategory, context: NSManagedObjectContext) -> CategoryEntity {
        let request: NSFetchRequest<CategoryEntity> = CategoryEntity.fetchRequest()
        request.predicate = NSPredicate(format: "id == %@", category.id as CVarArg)

        if let existing = try? context.fetch(request).first {
            return existing
        }

        let entity = CategoryEntity(context: context)
        entity.id = category.id
        entity.name = category.name
        entity.categoryDescription = category.description
        entity.colorHex = category.colorHex
        entity.isProtected = category.isProtected
        entity.timeStamp = category.timeStamp

        return entity
    }
    
    func update(from category: TaskCategory, context: NSManagedObjectContext) {
        self.id = category.id
        self.name = category.name
        self.categoryDescription = category.description
        self.colorHex = category.colorHex
        self.isProtected = category.isProtected
        self.timeStamp = category.timeStamp
    }
}

extension TaskCategory {
    init(entity: CategoryEntity) {
        self.init(id: entity.id, name: entity.name ?? "Unknown", description: entity.categoryDescription, colorHex: entity.colorHex, isProtected: entity.isProtected, timeStamp: entity.timeStamp)
    }
    
    func toEntity(entity: CategoryEntity, context: NSManagedObjectContext) {
        entity.id = id
        entity.name = name
        entity.categoryDescription = description
        entity.colorHex = colorHex
        entity.isProtected = isProtected
        entity.timeStamp = timeStamp
    }
}
