//
//  File.swift
//  TaskTracker
//
//  Created by Andrii Sachok on 12.03.2026.
//

import SwiftUI

public struct TaskCategory: Identifiable, Hashable, Sendable, Codable {
    public static let defaultColor = "#F1D592"
    public var id: UUID

    public var name: String
    public var description: String
    public var color: Color = Color(hex: defaultColor)
    public var colorHex: String
    public var isProtected: Bool
    public var timeStamp: Double

    public init(id: UUID = UUID(), name: String, description: String? = "", colorHex: String? = TaskCategory.defaultColor, isProtected: Bool = false, timeStamp: Double = Date().timeIntervalSince1970) {
        self.id = id
        self.name = name
        self.description = description ?? ""
        self.colorHex = colorHex ?? TaskCategory.defaultColor
        self.color = Color(hex: colorHex)
        self.isProtected = isProtected
        self.timeStamp = timeStamp
    }
    
    enum CodingKeys: String, CodingKey {
        case id, name, description, colorHex, isProtected, timeStamp
    }
    
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        description = try container.decode(String.self, forKey: .description)
        colorHex = try container.decode(String.self, forKey: .colorHex)
        isProtected = try container.decode(Bool.self, forKey: .isProtected)
        timeStamp = try container.decode(Double.self, forKey: .timeStamp)
        self.color = Color(hex: colorHex)
    }
    
    public mutating func setColorHex() {
        if let hex = color.toHex() {
            self.colorHex = hex
        }
    }
    
    public mutating func updateTimeStamp() {
        self.timeStamp = Date().timeIntervalSince1970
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
