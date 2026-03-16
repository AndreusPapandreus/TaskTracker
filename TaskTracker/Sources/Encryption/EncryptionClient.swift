//
//  File.swift
//  TaskTracker
//
//  Created by Andrii Sachok on 16.03.2026.
//

import Foundation
import ComposableArchitecture
import CryptoKit

@DependencyClient
public struct EncryptionClient: Sendable {
    public var encrypt: @Sendable (Data) throws -> Data
    public var decrypt: @Sendable (Data) throws -> Data
}

extension EncryptionClient: DependencyKey {
    public static let liveValue: EncryptionClient = Self(
        encrypt: { data in
            
            let key = try EncryptionKeyStore.loadKey()
            
            let sealed = try AES.GCM.seal(data, using: key)
            
            guard let combined = sealed.combined else {
                throw EncryptionError.failed
            }
            
            return combined
        },
        
        decrypt: { data in
            
            let key = try EncryptionKeyStore.loadKey()
            
            let box = try AES.GCM.SealedBox(combined: data)
            
            return try AES.GCM.open(box, using: key)
        }
    )
    
    public static let previewValue: EncryptionClient = Self(
        encrypt: { $0 },
        decrypt: { $0 }
    )
}

enum EncryptionError: Error {
    case failed
}

public extension DependencyValues {
    var encryptionClient: EncryptionClient {
        get { self[EncryptionClient.self] }
        set { self[EncryptionClient.self] = newValue }
    }
}
