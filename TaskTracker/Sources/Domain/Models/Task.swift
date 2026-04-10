//
//  File.swift
//  TaskTracker
//
//  Created by Andrii Sachok on 08.03.2026.
//

import Foundation
import Extensions

public struct Task: Identifiable, Hashable, Sendable, Codable {
    public let id: UUID
    public var title: String
    public var description: String?
    public var category: TaskCategory?
    public var mediaData: MediaInfo?
    public var deadline: Date?
    public let createdAt: Date?
    public var isProtected: Bool
    public var timestamp: Double
    
    public init(
        id: UUID = UUID(),
        title: String,
        description: String?,
        category: TaskCategory?,
        mediaData: MediaInfo?,
        deadline: Date?,
        createdAt: Date?,
        isProtected: Bool = false,
        timestamp: Double = Date().timeIntervalSince1970
    ) {
        self.id = id
        self.title = title
        self.description = description
        self.category = category
        self.mediaData = mediaData
        self.deadline = deadline
        self.createdAt = createdAt
        self.isProtected = (category?.isProtected == true) || isProtected
        self.timestamp = timestamp
    }
}

public extension Task {
    var isEmpty: Bool {
        title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        (description ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        category == nil &&
        mediaData == nil &&
        deadline == nil
    }
    
    func preparedForSubmission() -> Self {
        return Task(
            id: self.id,
            title: self.title,
            description: self.description,
            category: self.category,
            mediaData: self.mediaData,
            deadline: self.deadline,
            createdAt: self.createdAt,
            isProtected: self.isProtected,
            timestamp: Date().timeIntervalSince1970
        )
    }
    
    static func mock() -> Self {
        return Task(title: "Test", description: "test", category: TaskCategory(name: "temp", description: ""), mediaData: nil, deadline: nil, createdAt: Date())
    }
    static func empty() -> Self {
        return Task(title: "", description: "", category: nil, mediaData: nil, deadline: nil, createdAt: Date())
    }
}

public enum SyncStatus: String, Sendable, Codable, CaseIterable {
    case synced
    case pendingCreate
    case pendingUpdate
    case pendingDelete
}
