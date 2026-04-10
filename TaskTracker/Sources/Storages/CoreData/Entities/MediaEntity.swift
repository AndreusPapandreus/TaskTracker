//
//  TaskEntity+CoreDataProperties.swift
//  TaskStorage
//
//  Created by Andrii Sachok on 08.03.2026.
//
//

public import Foundation
public import CoreData

public typealias MediaEntityCoreDataPropertiesSet = NSSet
public typealias MediaEntityCoreDataClassSet = NSSet

@objc(MediaEntity)
public class MediaEntity: NSManagedObject {
    @NSManaged public var id: UUID
    @NSManaged public var localFileName: String?
    @NSManaged public var remoteURL: String?
    @NSManaged public var type: String
    @NSManaged public var syncStatusRaw: String
    @NSManaged public var timestamp: Double
}

extension MediaEntity: Identifiable {
    @nonobjc public class func fetchRequest() -> NSFetchRequest<MediaEntity> {
        return NSFetchRequest<MediaEntity>(entityName: "MediaEntity")
    }
}
