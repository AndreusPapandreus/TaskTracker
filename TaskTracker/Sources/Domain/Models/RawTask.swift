//
//  File.swift
//  TaskTracker
//
//  Created by Andrii Sachok on 08.03.2026.
//

import Foundation
import SwiftUI
import Extensions

public struct RawTask: Identifiable, Hashable, Sendable {
    public let id: String
    public var title: String
    public var categoryId: String?
    public var payload: Data
    public var mediaData: MediaInfo?
    public var isProtected: Bool
    public var timestamp: Double
    public var isDeleted: Bool
    
    public init(id: String, title: String, categoryId: String? = nil, payload: Data, mediaData: MediaInfo?, isProtected: Bool, timestamp: Double, isDeleted: Bool) {
        self.id = id
        self.title = title
        self.categoryId = categoryId
        self.payload = payload
        self.mediaData = mediaData
        self.isProtected = isProtected
        self.timestamp = timestamp
        self.isDeleted = isDeleted
    }
}
