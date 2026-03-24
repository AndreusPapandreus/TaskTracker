//
//  TaskEntity+CoreDataProperties.swift
//  TaskStorage
//
//  Created by Andrii Sachok on 08.03.2026.
//
//

public import Foundation
public import CoreData

public typealias CategoryEntityCoreDataPropertiesSet = NSSet
public typealias CategoryEntityCoreDataClassSet = NSSet

@objc(CategoryEntity)
public class CategoryEntity: NSManagedObject {
    @NSManaged public var id: UUID
    @NSManaged public var name: String?
    @NSManaged public var categoryDescription: String?
    @NSManaged public var colorHex: String?
    @NSManaged public var tasks: NSSet?
    @NSManaged public var isProtected: Bool
    @NSManaged public var timestamp: Double
    @NSManaged public var syncStatusRaw: String
    @NSManaged public var wasDeleted: Bool
}

extension CategoryEntity: Identifiable {
    @nonobjc public class func fetchRequest() -> NSFetchRequest<CategoryEntity> {
        return NSFetchRequest<CategoryEntity>(entityName: "CategoryEntity")
    }
}
