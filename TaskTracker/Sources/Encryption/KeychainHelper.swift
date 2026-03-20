//
//  File.swift
//  TaskTracker
//
//  Created by Andrii Sachok on 16.03.2026.
//

import Security
import Foundation
import LocalAuthentication

public enum Keychain {
    public static func save(key: Data, account: String) throws {
        guard let access = SecAccessControlCreateWithFlags(
            nil,
            kSecAttrAccessibleWhenUnlocked,
            .userPresence,
            nil
        ) else {
            throw KeychainError.accessControlCreationFailed
        }
        
        Self.removeKeychainKey(account: account)
        
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: account,
            kSecValueData as String: key,
            kSecAttrAccessControl as String: access
        ]
        
        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else {
            throw KeychainError.unhandled(status)
        }
    }
    
    public static func removeKeychainKey(account: String) {
        let deleteQuery: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: account
        ]
        SecItemDelete(deleteQuery as CFDictionary)
    }
    
    static func load(account: String) throws -> Data? {
        let context = LAContext()
        context.localizedReason = "Unlock protected tasks"
        
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
            kSecUseAuthenticationContext as String: context
        ]
        
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        
        if status == errSecItemNotFound {
            return nil
        }
        
        guard status == errSecSuccess else {
            throw KeychainError.unhandled(status)
        }
        
        return result as? Data
    }
}

enum KeychainError: Error {
    case unhandled(OSStatus)
    case accessControlCreationFailed
}
