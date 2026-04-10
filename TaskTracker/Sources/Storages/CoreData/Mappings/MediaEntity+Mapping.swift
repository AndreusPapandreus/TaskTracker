//
//  File.swift
//  TaskTracker
//
//  Created by Andrii Sachok on 26.03.2026.
//

import Foundation
import Domain

public extension MediaEntity {
    func getMediaItem() -> MediaItem {
        MediaItem(id: self.id, localFileName: self.localFileName, remoteURL: URL(string: self.remoteURL ?? ""), type: MediaType(rawValue: self.type) ?? .image)
    }
    
    var syncStatus: MediaInfo.SyncStatus {
        get { MediaInfo.SyncStatus(rawValue: syncStatusRaw) ?? .synced }
        set { syncStatusRaw = newValue.rawValue }
    }
}
