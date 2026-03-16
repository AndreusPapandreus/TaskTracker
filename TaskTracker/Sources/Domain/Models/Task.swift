//
//  File.swift
//  TaskTracker
//
//  Created by Andrii Sachok on 08.03.2026.
//

import Foundation
import SwiftUI
import Extensions

public struct Task: Identifiable, Hashable, Sendable, Codable {
    public var id: UUID
    public var title: String
    public var description: String?
    public var category: TaskCategory?
    public var deadline: Date?
    public var hasDueDate: Bool = false
    public var createdAt: Date?
    public var isProtected: Bool
    public var timeStamp: Double?

    public init(
        id: UUID = UUID(),
        title: String,
        description: String?,
        category: TaskCategory?,
        deadline: Date?,
        createdAt: Date?,
        isProtected: Bool = false,
        timeStamp: Double? = Date().timeIntervalSince1970
    ) {
        self.id = id
        self.title = title
        self.description = description
        self.category = category
        self.deadline = deadline
        self.createdAt = createdAt
        self.hasDueDate = deadline != nil
        if let protected = category?.isProtected, protected {
            self.isProtected = protected
        } else {
            self.isProtected = isProtected
        }
        self.timeStamp = timeStamp
    }
}

public extension Task {
    var isEmpty: Bool {
        title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        (description ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        category == nil &&
        deadline == nil
    }
    
    mutating func prepareForSubmission() {
        self.timeStamp = Date().timeIntervalSince1970
        if self.category?.isProtected ?? false {
            self.isProtected = true
        }
    }
    
    static func mock() -> Self {
        return Task(title: "Test", description: "test", category: TaskCategory(name: "temp", description: ""), deadline: nil, createdAt: Date())
    }
    static func empty() -> Self {
        return Task(title: "", description: "", category: nil, deadline: nil, createdAt: Date())
    }
}
