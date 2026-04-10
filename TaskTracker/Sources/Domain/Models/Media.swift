//
//  File.swift
//  TaskTracker
//
//  Created by Andrii Sachok on 27.03.2026.
//

import Foundation

public enum MediaType: String, Codable, Sendable, Hashable {
    case image
    case audio
}

public struct MediaItem: Identifiable, Codable, Sendable, Hashable {
    public var id: UUID
    public var localFileName: String?
    public var remoteURL: URL?
    public var type: MediaType
    
    public init(id: UUID = UUID(), localFileName: String?, remoteURL: URL? = nil, type: MediaType) {
        self.id = id
        self.localFileName = localFileName
        self.remoteURL = remoteURL
        self.type = type
    }
}

public struct MediaInfo: Codable, Sendable, Hashable {
    public enum SyncStatus: String, Sendable, Codable, CaseIterable {
        case pendingCreate
        case pendingDelete
        case uploading
        case synced
        case failed
    }
    public var items: [MediaItem] = []
    
    public init(items: [MediaItem] = []) {
        self.items = items
    }
}
