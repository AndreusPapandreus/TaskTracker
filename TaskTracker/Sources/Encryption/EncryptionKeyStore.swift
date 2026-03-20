//
//  File.swift
//  TaskTracker
//
//  Created by Andrii Sachok on 16.03.2026.
//

import CryptoKit
import Foundation
import CommonCrypto
import CryptoKit

public enum EncryptionKeyStore {
    public static let account = "protectionKey"
    
    public static func loadKey() throws -> SymmetricKey {
        if let stored = try Keychain.load(account: account) {
            return SymmetricKey(data: stored)
        }
        
        let key = SymmetricKey(size: .bits256)
        let data = key.withUnsafeBytes { Data($0) }
        
        try Keychain.save(key: data, account: account)
        
        return key
    }
    
    public static func encryptKey(_ key: SymmetricKey, using kek: Data) throws -> Data {
        let keyData = key.withUnsafeBytes { Data($0) }
        let sealed = try AES.GCM.seal(keyData, using: SymmetricKey(data: kek))
        return sealed.combined!
    }
    
    public static func decryptKey(_ data: Data, using kek: SymmetricKey) throws -> SymmetricKey {
        let sealedBox = try AES.GCM.SealedBox(combined: data)
        let decrypted = try AES.GCM.open(sealedBox, using: kek)
        return SymmetricKey(data: decrypted)
    }
    
    public static func getSymmetricKeyFrom(data: Data) -> SymmetricKey {
        return SymmetricKey(data: data)
    }
    
    public static func getUserEncryptionParams(uid: String) throws -> (String, String) {
        let salt = Data((0..<16).map { _ in UInt8.random(in: 0...255) })
        
        guard let kek = deriveKey(uid: uid, salt: salt) else {
            throw EncryptionKeyStoreError.failedToDeriveKEK
        }
        
        do {
            let key = try loadKey()
            let encryptedKey = try encryptKey(key, using: kek)
            
            return (
                encryptedKey.base64EncodedString(),
                salt.base64EncodedString()
            )
        } catch {
            throw EncryptionKeyStoreError.encryptionFailed
        }
    }
    
    public static func deriveKey(uid: String, salt: Data) -> Data? {
        let passwordData = uid.data(using: .utf8)!
        
        let keyLength = 32
        var derivedKey = Data(count: keyLength)
        
        let iterations = 100_000
        
        let result = derivedKey.withUnsafeMutableBytes { derivedKeyBytes in
            salt.withUnsafeBytes { saltBytes in
                passwordData.withUnsafeBytes { passwordBytes in
                    CCKeyDerivationPBKDF(
                        CCPBKDFAlgorithm(kCCPBKDF2),
                        passwordBytes.bindMemory(to: Int8.self).baseAddress,
                        passwordData.count,
                        saltBytes.bindMemory(to: UInt8.self).baseAddress,
                        salt.count,
                        CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256),
                        UInt32(iterations),
                        derivedKeyBytes.bindMemory(to: UInt8.self).baseAddress,
                        keyLength
                    )
                }
            }
        }
        
        return result == kCCSuccess ? derivedKey : nil
    }
    
    public static func saveKeychainKeyFrom(uid: String, encryptedEncryptionKey: String, salt: String) throws {
        guard let dataSalt = Data(base64Encoded: salt) else {
            throw EncryptionKeyStoreError.invalidSaltFormat
        }
        
        guard let kek = deriveKey(uid: uid, salt: dataSalt) else {
            throw EncryptionKeyStoreError.failedToDeriveKEK
        }
        
        let symmetricKEK = getSymmetricKeyFrom(data: kek)
        
        guard let dataKey = Data(base64Encoded: encryptedEncryptionKey) else {
            throw EncryptionKeyStoreError.invalidEncryptedKeyFormat
        }
        
        do {
            let keychainKey = try decryptKey(dataKey, using: symmetricKEK)
            try Keychain.save(
                key: keychainKey.withUnsafeBytes { Data($0) },
                account: account
            )
        } catch let error as KeychainError {
            throw EncryptionKeyStoreError.keychainFailed
        } catch {
            throw EncryptionKeyStoreError.decryptionFailed
        }
    }
}

enum EncryptionKeyStoreError: Error, Equatable {
    case failedToDeriveKEK
    case invalidSaltFormat
    case invalidEncryptedKeyFormat
    case encryptionFailed
    case decryptionFailed
    case keychainFailed
}
