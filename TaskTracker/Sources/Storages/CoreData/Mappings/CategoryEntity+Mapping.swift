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
    public static func findCategoryEntity(with id: UUID, context: NSManagedObjectContext) -> CategoryEntity? {
        let request: NSFetchRequest<CategoryEntity> = CategoryEntity.fetchRequest()
        request.predicate = NSPredicate(format: "id == %@", id as CVarArg)

        if let existing = try? context.fetch(request).first {
            return existing
        }
        return nil
    }
    
    static func findOrCreate(from category: TaskCategory, context: NSManagedObjectContext) -> CategoryEntity {
        if let existing = Self.findCategoryEntity(with: category.id, context: context) {
            return existing
        }

        let entity = CategoryEntity(context: context)
        entity.id = category.id
        entity.name = category.name
        entity.categoryDescription = category.description
        entity.colorHex = category.colorHex
        entity.isProtected = category.isProtected
        entity.timestamp = category.timestamp

        return entity
    }
    
    public func update(from category: TaskCategory, newSyncStatus: SyncStatus, context: NSManagedObjectContext) {
        self.id = category.id
        self.name = category.name
        self.categoryDescription = category.description
        self.colorHex = category.colorHex
        self.isProtected = category.isProtected
        self.timestamp = category.timestamp
        self.syncStatus = newSyncStatus
        self.wasDeleted = false
    }
    
    public var syncStatus: SyncStatus {
        get { SyncStatus(rawValue: syncStatusRaw) ?? .synced }
        set { syncStatusRaw = newValue.rawValue }
    }
}

extension TaskCategory {
    public init(entity: CategoryEntity) {
        self.init(id: entity.id, name: entity.name ?? "Unknown", description: entity.categoryDescription, colorHex: entity.colorHex, isProtected: entity.isProtected, timestamp: entity.timestamp)
    }
}
