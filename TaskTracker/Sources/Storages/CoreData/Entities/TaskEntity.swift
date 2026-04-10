//
//  TaskEntity+CoreDataProperties.swift
//  TaskStorage
//
//  Created by Andrii Sachok on 08.03.2026.
//
//

public import Foundation
public import CoreData

public typealias TaskEntityCoreDataPropertiesSet = NSSet
public typealias TaskEntityCoreDataClassSet = NSSet

@objc(TaskEntity)
public class TaskEntity: NSManagedObject {
    @NSManaged public var id: UUID
    @NSManaged public var title: String?
    @NSManaged public var payload: Data?
    @NSManaged public var media: Set<MediaEntity>?
    @NSManaged public var category: CategoryEntity?
    @NSManaged public var isProtected: Bool
    @NSManaged public var syncStatusRaw: String
    @NSManaged public var timestamp: Double
    @NSManaged public var wasDeleted: Bool
}

extension TaskEntity: Identifiable {
    @nonobjc public class func fetchRequest() -> NSFetchRequest<TaskEntity> {
        return NSFetchRequest<TaskEntity>(entityName: "TaskEntity")
    }
}
