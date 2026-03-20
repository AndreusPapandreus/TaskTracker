//
//  File.swift
//  TaskTracker
//
//  Created by Andrii Sachok on 08.03.2026.
//

import Foundation
import ComposableArchitecture
import Domain
import FirebaseAuth
import Encryption

@DependencyClient
public struct AuthServiceClient: Sendable {
    public var signUp: @Sendable (_ email: String, _ password: String) async throws -> Domain.User
    public var login: @Sendable (_ email: String, _ password: String) async throws -> Domain.User
    public var logout: @Sendable () async throws -> Void
    public var currentUser: @Sendable () -> Domain.User?
}

extension AuthServiceClient: DependencyKey {
    public static var liveValue: AuthServiceClient {
        return AuthServiceClient(
            signUp: { email, password in
                let result = try await Auth.auth()
                    .createUser(withEmail: email, password: password)
                
                return Domain.User(firebaseUser: result.user)
                
            },
            login: { email, password in
                let result = try await Auth.auth()
                    .signIn(withEmail: email, password: password)
                
                return Domain.User(firebaseUser: result.user)
            },
            logout: {
                try Auth.auth().signOut()
            },
            currentUser: {
                guard let user = Auth.auth().currentUser else { return nil }
                return Domain.User(firebaseUser: user)
            }
        )
    }

    public static let previewValue = AuthServiceClient(
        signUp: { email, _ in
            return User(id: UUID().uuidString, email: email, name: "Preview User")
        },
        
        login: { email, _ in
            return User(id: UUID().uuidString, email: email, name: "Preview User")
        },
        
        logout: {},
        
        currentUser: {
            User(id: UUID().uuidString, email: "preview@test.com", name: "Preview User")
        }
    )
}

public extension DependencyValues {
    var authClient: AuthServiceClient {
        get { self[AuthServiceClient.self] }
        set { self[AuthServiceClient.self] = newValue }
    }
}
