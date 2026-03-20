//
//  File.swift
//  TaskTracker
//
//  Created by Andrii Sachok on 17.03.2026.
//

import Foundation
import Domain

public struct CategoryDTO: Codable {
    let id: String
    var name: String
    var description: String
    var colorHex: String
    var isProtected: Bool
    var timestamp: Double
    
    func toDomain() throws -> TaskCategory {
        return TaskCategory(id: UUID(uuidString: id) ?? UUID(), name: name, description: description, colorHex: colorHex, isProtected: isProtected, timestamp: timestamp)
    }
}
