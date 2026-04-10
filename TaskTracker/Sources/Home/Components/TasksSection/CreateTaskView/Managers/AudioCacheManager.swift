//
//  File.swift
//  TaskTracker
//
//  Created by Andrii Sachok on 27.03.2026.
//

import Foundation

struct AudioCacheManager {
    private func mediaCacheDirectory() -> URL {
        let dir = FileManager.default
            .urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("media", isDirectory: true)
        
        if !FileManager.default.fileExists(atPath: dir.path) {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        
        return dir
    }
    
    private func fileName(for url: URL) -> String {
        return url.lastPathComponent.isEmpty
            ? UUID().uuidString + ".m4a"
            : url.lastPathComponent + ".m4a"
    }
    
    private func cachedFileURL(for remoteURL: URL) -> URL {
        mediaCacheDirectory()
            .appendingPathComponent(fileName(for: remoteURL))
    }
    
    func getLocalURL(from remoteURL: URL) async throws -> URL {
        let localURL = cachedFileURL(for: remoteURL)
        
        if FileManager.default.fileExists(atPath: localURL.path) {
            return localURL
        }
        
        let (tempURL, _) = try await URLSession.shared.download(from: remoteURL)
        
        let folderURL = localURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: folderURL, withIntermediateDirectories: true)
        
        try? FileManager.default.removeItem(at: localURL)
        try FileManager.default.moveItem(at: tempURL, to: localURL)
        
        return localURL
    }
}
