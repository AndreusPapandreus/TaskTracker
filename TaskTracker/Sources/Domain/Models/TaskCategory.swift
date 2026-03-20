//
//  File.swift
//  TaskTracker
//
//  Created by Andrii Sachok on 12.03.2026.
//

import SwiftUI

public struct TaskCategory: Identifiable, Hashable, Sendable, Codable {
    public static let defaultColor = "#F1D592"
    public let id: UUID

    public var name: String
    public var description: String
    public var colorHex: String
    public var isProtected: Bool
    public var timestamp: Double

    public init(id: UUID = UUID(), name: String, description: String? = "", colorHex: String? = TaskCategory.defaultColor, isProtected: Bool = false, timestamp: Double = Date().timeIntervalSince1970) {
        self.id = id
        self.name = name
        self.description = description ?? ""
        self.colorHex = colorHex ?? TaskCategory.defaultColor
        self.isProtected = isProtected
        self.timestamp = timestamp
    }
    
    public func preparedForSubmission() -> Self {
        Self.init(id: self.id, name: self.name, description: self.description, colorHex: self.colorHex, isProtected: self.isProtected)
    }
}

public extension TaskCategory {
    var isEmpty: Bool {
        name.isEmpty &&
        description.isEmpty &&
        colorHex == Self.defaultColor
    }
    
    static func mock() -> Self {
        return TaskCategory(name: "Test", description: "Desc", colorHex: Self.defaultColor)
    }
    static func empty() -> Self {
        return TaskCategory(name: "", description: "", colorHex: Self.defaultColor)
    }
}
