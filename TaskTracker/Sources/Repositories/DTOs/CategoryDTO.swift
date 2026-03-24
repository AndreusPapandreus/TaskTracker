//
//  File.swift
//  TaskTracker
//
//  Created by Andrii Sachok on 17.03.2026.
//

import Foundation
import Domain
import Storages

public struct CategoryDTO: Codable {
    public let id: String
    var name: String
    var description: String
    var colorHex: String
    var isProtected: Bool
    public var timestamp: Double
    public var isDeleted: Bool
    
    init(id: String, name: String, description: String, colorHex: String, isProtected: Bool, timestamp: Double, isDeleted: Bool) {
        self.id = id
        self.name = name
        self.description = description
        self.colorHex = colorHex
        self.isProtected = isProtected
        self.timestamp = timestamp
        self.isDeleted = isDeleted
    }
    
    public init(from entity: CategoryEntity) {
        self.init(id: entity.id.uuidString, name: entity.name ?? "", description: entity.categoryDescription ?? "", colorHex: entity.colorHex ?? "", isProtected: entity.isProtected, timestamp: entity.timestamp, isDeleted: entity.wasDeleted)
    }
    
    func toDomain() throws -> TaskCategory {
        return TaskCategory(id: UUID(uuidString: id) ?? UUID(), name: name, description: description, colorHex: colorHex, isProtected: isProtected, timestamp: timestamp)
    }
}
