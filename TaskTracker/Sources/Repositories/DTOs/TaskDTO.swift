//
//  File.swift
//  TaskTracker
//
//  Created by Andrii Sachok on 17.03.2026.
//

import Foundation
import Domain
import Storages

public struct TaskDTO: Codable {
    public let id: String
    var title: String
    var categoryId: String?
    var payload: Data
    var imageURLs: [String]
    var audioURLs: [String]
    var isProtected: Bool
    public var timestamp: Double
    public var isDeleted: Bool
    
    init(
        id: String,
        title: String,
        categoryId: String? = nil,
        payload: Data,
        imageURLs: [String] = [],
        audioURLs: [String] = [],
        isProtected: Bool,
        timestamp: Double,
        isDeleted: Bool
    ) {
        self.id = id
        self.title = title
        self.categoryId = categoryId
        self.payload = payload
        self.imageURLs = imageURLs
        self.audioURLs = audioURLs
        self.isProtected = isProtected
        self.timestamp = timestamp
        self.isDeleted = isDeleted
    }
    
    public init(using entity: TaskEntity) {
        let media = entity.media ?? []
        
        let imageURLs = media
            .filter { $0.type == MediaType.image.rawValue }
            .compactMap { $0.remoteURL }
        
        let audioURLs = media
            .filter { $0.type == MediaType.audio.rawValue }
            .compactMap { $0.remoteURL }
        
        self.init(id: entity.id.uuidString, title: entity.title ?? "", categoryId: entity.category?.id.uuidString, payload: entity.payload ?? Data(), imageURLs: imageURLs, audioURLs: audioURLs, isProtected: entity.isProtected, timestamp: entity.timestamp, isDeleted: entity.wasDeleted)
    }
    
    public func toRawTask() -> RawTask {
        let mediaItems = audioURLs.map({ MediaItem(localFileName: nil, remoteURL: URL(string: $0), type: .audio) }) + imageURLs.map({ MediaItem(localFileName: nil, remoteURL: URL(string: $0), type: .image) })
        let mediaData = MediaInfo(items: mediaItems)
        return RawTask(id: self.id, title: self.title, categoryId: self.categoryId, payload: self.payload, mediaData: mediaData, isProtected: self.isProtected, timestamp: self.timestamp, isDeleted: self.isDeleted)
    }
}
