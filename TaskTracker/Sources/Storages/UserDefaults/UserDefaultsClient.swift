//
//  UserDegaultsManager.swift
//  Skillup
//
//  Created by Andrii Sachok on 20.02.2026.
//

import Foundation
import Domain
import ComposableArchitecture

@DependencyClient
public struct UserDefaultsClient: @unchecked Sendable {
    public enum Keys: String {
        case userKey
    }

    private let currentDefaults = UserDefaults.standard
    
    public func setValue(_ value: Encodable?, for key: String) {
        do {
            if let value = value {
                let data = try JSONEncoder().encode(value)
                currentDefaults.set(data, forKey: key)
            } else {
                currentDefaults.removeObject(forKey: key)
            }
        } catch {
            print("Failed to set value for key \(key): \(error)")
        }
    }
    
    public func getValue<T: Decodable>(forKey key: String) -> T? {
        guard let data = currentDefaults.data(forKey: key) else { return nil }
        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            print("Failed to decode value for key \(key): \(error)")
            return nil
        }
    }
    
    public func clearAll() {
        if let bundleID = Bundle.main.bundleIdentifier {
            currentDefaults.removePersistentDomain(forName: bundleID)
        }
    }
}

extension UserDefaultsClient: DependencyKey {
    public static let liveValue: UserDefaultsClient = Self()
}

extension DependencyValues {
    public var userDefaults: UserDefaultsClient {
        get { self[UserDefaultsClient.self] }
        set { self[UserDefaultsClient.self] = newValue }
    }
}
