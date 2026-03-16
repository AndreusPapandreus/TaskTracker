//
//  File.swift
//  TaskTracker
//
//  Created by Andrii Sachok on 16.03.2026.
//

import CryptoKit
import Foundation

public enum EncryptionKeyStore {
    
    static let account = "protectionKey"
    
    static func loadKey() throws -> SymmetricKey {
        
        if let stored = try Keychain.load(account: account) {
            return SymmetricKey(data: stored)
        }
        
        let key = SymmetricKey(size: .bits256)
        let data = key.withUnsafeBytes { Data($0) }
        
        try Keychain.save(key: data, account: account)
        
        return key
    }
}
