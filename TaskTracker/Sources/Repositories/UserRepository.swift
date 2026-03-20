//
//  File.swift
//  TaskTracker
//
//  Created by Andrii Sachok on 18.03.2026.
//

import Foundation
import FirebaseFirestore
import Storages
import Domain

protocol UserRepositoryProtocol {
    func setUserData(userId: String, data: [String: Any]) async throws
    func getUserData(userId: String) async throws -> [String: Any]
}

public final class UserRepository: UserRepositoryProtocol, @unchecked Sendable {
    public enum UserDataKey: String {
        case email
        case encryptedKey
        case keySalt
    }
    public static let shared = UserRepository()
    private let db: Firestore
    
    private init(db: Firestore = .firestore()) {
        self.db = db
    }
    
    public func setUserData(userId: String, data: [String: Any]) async throws {
        try await db.collection(Collection.users.rawValue)
            .document(userId).setData([
                UserDataKey.email.rawValue: data[UserDataKey.email.rawValue],
                UserDataKey.encryptedKey.rawValue: data[UserDataKey.encryptedKey.rawValue],
                UserDataKey.keySalt.rawValue: data[UserDataKey.keySalt.rawValue]
            ], merge: true)
    }
    
    public func getUserData(userId: String) async throws -> [String: Any] {
        let userDoc = try await db
            .collection(Collection.users.rawValue)
            .document(userId)
            .getDocument()
        
        return userDoc.data() ?? [:]
    }
}
