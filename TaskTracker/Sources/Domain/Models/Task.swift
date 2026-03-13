//
//  File.swift
//  TaskTracker
//
//  Created by Andrii Sachok on 08.03.2026.
//

import Foundation
import SwiftUI
import Extensions

public struct Task: Identifiable, Hashable, Sendable {
    public var id: UUID
    public var title: String
    public var description: String?
    public var category: TaskCategory?
    public var deadline: Date?
    public var hasDueDate: Bool = false
    public var createdAt: Date

    public init(
        id: UUID = UUID(),
        title: String,
        description: String?,
        category: TaskCategory?,
        deadline: Date?,
        createdAt: Date,
    ) {
        self.id = id
        self.title = title
        self.description = description
        self.category = category
        self.deadline = deadline
        self.createdAt = createdAt
        self.hasDueDate = deadline != nil
    }
}

public extension Task {
    var isEmpty: Bool {
        title.isEmpty &&
        (description ?? "").isEmpty &&
        category == nil &&
        deadline == nil
    }
    
    static func mock() -> Self {
        return Task(title: "Test", description: "test", category: TaskCategory(name: "temp", description: ""), deadline: nil, createdAt: Date())
    }
    static func empty() -> Self {
        return Task(title: "", description: "", category: nil, deadline: nil, createdAt: Date())
    }
}
