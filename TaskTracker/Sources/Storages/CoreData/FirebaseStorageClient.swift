//
//  File.swift
//  TaskTracker
//
//  Created by Andrii Sachok on 26.03.2026.
//

import Foundation
import FirebaseStorage

public struct FirebaseStorageClient {
    let storage = Storage.storage()
    
    public init() {}
    
    public func upload(fileURL: URL, path: String) async throws -> URL {
        let ref = storage.reference(withPath: path)
        
        let data = try Data(contentsOf: fileURL)
        
        let metadata = StorageMetadata()
        metadata.contentType = contentType(for: fileURL)
        
        _ = try await ref.putDataAsync(data, metadata: metadata)
        
        let downloadURL = try await ref.downloadURL()
        return downloadURL
    }
    
    public func delete(remoteURL: String) async throws {
        let ref = storage.reference(forURL: remoteURL)
        try await ref.delete()
    }
    
    private func contentType(for url: URL) -> String {
        switch url.pathExtension.lowercased() {
        case "jpg", "jpeg": return "image/jpeg"
        case "png": return "image/png"
        case "heic": return "image/heic"
        case "m4a": return "audio/m4a"
        case "wav": return "audio/wav"
        default: return "application/octet-stream"
        }
    }
}
