//
//  UserDegaultsManager.swift
//  Skillup
//
//  Created by Andrii Sachok on 20.02.2026.
//

import Foundation
import Domain

public final class UserDefaultsManager: @unchecked Sendable {
    public static let shared = UserDefaultsManager()
    private let currentDefaults = UserDefaults.standard
    private init() {}
    
    public func setValue(_ value: Data, for key: String) {
        currentDefaults.set(value, forKey: key)
    }
    
    public func getValue(forKey key: String) -> Data? {
        currentDefaults.data(forKey: key)
    }
    
    public var user: User? {
        get {
            guard let data = currentDefaults.data(forKey: Keys.userKey.rawValue) else {
                return nil
            }
            return try? JSONDecoder().decode(User.self, from: data)
        } set {
            if let newValue {
                if let data = try? JSONEncoder().encode(newValue) {
                    currentDefaults.set(data, forKey: Keys.userKey.rawValue)
                }
            } else {
                currentDefaults.removeObject(forKey: Keys.userKey.rawValue)
            }
        }
    }
}

extension UserDefaultsManager {
    private enum Keys: String {
        case userKey
    }
}
