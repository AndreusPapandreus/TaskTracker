//
//  AppStateManager.swift
//  Skillup
//
//  Created by Andrii Sachok on 21.02.2026.
//

import Foundation
import Combine
import Storages
import Domain
import Encryption

@Observable
@MainActor
public final class AppStateManager {
    public static let shared = AppStateManager()
    private init() {
        self.authSubject.send(getAuthState())
    }
    private let authSubject = CurrentValueSubject<AuthorizationState, Never>(.unauthorized)
    
    public var authStateStream: AsyncStream<AuthorizationState> {
        AsyncStream { continuation in
            let cancellable = authSubject.sink { continuation.yield($0) }
            continuation.onTermination = { _ in cancellable.cancel() }
        }
    }
    private(set) var user: User? {
        get { UserDefaultsManager.shared.user }
        set { UserDefaultsManager.shared.user = newValue }
    }
    
    func setUser(_ user: User) {
        self.user = user
        self.authSubject.send(getAuthState())
    }
    
    public func logout() {
        self.user = nil
        Keychain.removeKeychainKey(account: EncryptionKeyStore.account)
        self.authSubject.send(.unauthorized)
    }
    
    @discardableResult
    public func getAuthState() -> AuthorizationState {
        var result: AuthorizationState = .unauthorized
        if let user = self.user {
            if AppStateManager.checkLoginTimeout(user: user) {
                result = .authorized(user: user)
            } else {
                result = .needsBiometricConfirmation(user: user)
            }
        }
        return result
    }
    
    static func checkLoginTimeout(_ interval: TimeInterval = 12*3600, user: User) -> Bool {
        guard let loginTimeString = user.loginTime,
              let loginTimeInterval = TimeInterval(loginTimeString) else {
            return false
        }
        
        let loginDate = Date(timeIntervalSince1970: loginTimeInterval)
        let timeInterval = Date().timeIntervalSince(loginDate)
        let timeoutThreshold: TimeInterval = interval
        
        return timeInterval < timeoutThreshold
    }
}

extension AnyCancellable: @unchecked Sendable {}
