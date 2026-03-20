//
//  File.swift
//  TaskTracker
//
//  Created by Andrii Sachok on 18.03.2026.
//

import Foundation
import FirebaseAuth

public struct User: Codable, Hashable, Identifiable, Sendable {
    public let id: String
    public var email: String?
    public var name: String?
    public var photoURL: String?
    public var loginTime: String?
    
    public init(
        id: String,
        email: String? = nil,
        name: String? = nil,
        photoURL: String? = nil,
        loginTime: String? = nil
    ) {
        self.id = id
        self.email = email
        self.name = name
        self.photoURL = photoURL
        self.loginTime = loginTime
    }
}

public extension User {
    init(firebaseUser: FirebaseAuth.User) {
        self.id = firebaseUser.uid
        self.email = firebaseUser.email
        self.name = firebaseUser.displayName
        self.photoURL = firebaseUser.photoURL?.absoluteString
        self.loginTime = String(Int(Date().timeIntervalSince1970))
    }
}
