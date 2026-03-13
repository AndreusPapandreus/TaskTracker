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
    @NSManaged public var id: UUID?
    @NSManaged public var title: String?
    @NSManaged public var taskDescription: String?
    @NSManaged public var deadline: Date?
    @NSManaged public var createdAt: Date?
    
    @NSManaged public var category: CategoryEntity?
}

extension TaskEntity: Identifiable {
    @nonobjc public class func fetchRequest() -> NSFetchRequest<TaskEntity> {
        return NSFetchRequest<TaskEntity>(entityName: "TaskEntity")
    }
}
