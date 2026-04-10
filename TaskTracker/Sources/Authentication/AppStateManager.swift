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
import SyncPack
import ComposableArchitecture

@DependencyClient
public struct AppStateClient: @unchecked Sendable {
    @Dependency(\.syncClient) var syncClient
    @Dependency(\.encryptionClient) var keychain
    @Dependency(\.userDefaults) var userDefaults
    
    private let authSubject = CurrentValueSubject<AuthorizationState, Never>(.unauthorized)
    
    public var authStateStream: AsyncStream<AuthorizationState> {
        AsyncStream { continuation in
            let cancellable = authSubject.sink { continuation.yield($0) }
            continuation.onTermination = { _ in cancellable.cancel() }
        }
    }
    
    private init() {
        self.authSubject.send(getAuthState())
    }
    
    public func setUser(_ user: User) {
        userDefaults.setValue(user, for: UserDefaultsClient.Keys.userKey.rawValue)
        authSubject.send(getAuthState())
    }
    
    private func clearMediaFiles() throws {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let mediaFolder = appSupport.appendingPathComponent("media", isDirectory: true)
        
        if FileManager.default.fileExists(atPath: mediaFolder.path) {
            try FileManager.default.removeItem(at: mediaFolder)
        }
        
        try FileManager.default.createDirectory(at: mediaFolder, withIntermediateDirectories: true)
        
        let cacheURL = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        let mediaDir = cacheURL.appendingPathComponent("media", isDirectory: true)
        
        if FileManager.default.fileExists(atPath: mediaDir.path) {
            try FileManager.default.removeItem(at: mediaDir)
        }
    }
    
    private func cleanStorages() throws {
        try clearMediaFiles()
        Keychain.removeKeychainKey(account: EncryptionKeyStore.account)
        userDefaults.clearAll()
        try syncClient.coreData.resetStore()
    }
    
    public func logout() {
        do {
            try cleanStorages()
            authSubject.send(.unauthorized)
        } catch {
            print(error.localizedDescription)
        }
    }
    
    public func getAuthState() -> AuthorizationState {
        var result: AuthorizationState = .unauthorized
        if let user: User = userDefaults.getValue(forKey: UserDefaultsClient.Keys.userKey.rawValue) {
            if AppStateClient.checkLoginTimeout(user: user) {
                result = .authorized(user: user)
            } else {
                result = .needsBiometricConfirmation(user: user)
            }
        }
        return result
    }
    
    public static func checkLoginTimeout(_ interval: TimeInterval = 12*3600, user: User) -> Bool {
        guard let loginTimeString = user.loginTime,
              let loginTimeInterval = TimeInterval(loginTimeString) else { return false }
        let loginDate = Date(timeIntervalSince1970: loginTimeInterval)
        return Date().timeIntervalSince(loginDate) < interval
    }
}

extension AppStateClient: DependencyKey {
    public static let liveValue = Self()
}

public extension DependencyValues {
    var appStateClient: AppStateClient {
        get { self[AppStateClient.self] }
        set { self[AppStateClient.self] = newValue }
    }
}

extension AnyCancellable: @unchecked Sendable {}
