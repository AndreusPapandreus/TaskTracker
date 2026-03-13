//
//  File.swift
//  TaskTracker
//
//  Created by Andrii Sachok on 12.03.2026.
//

import SwiftUI

public struct TaskCategory: Identifiable, Hashable, Sendable {
    public static let defaultColor = "#F1D592"
    public var id: UUID

    public var name: String
    public var description: String
    public var color: Color = Color(hex: defaultColor)
    public var colorHex: String

    public init(id: UUID = UUID(), name: String, description: String? = "", colorHex: String? = TaskCategory.defaultColor) {
        self.id = id
        self.name = name
        self.description = description ?? ""
        self.colorHex = colorHex ?? TaskCategory.defaultColor
        self.color = Color(hex: colorHex)
    }
    
    public mutating func setColorHex() {
        if let hex = color.toHex() {
            self.colorHex = hex
        }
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
