//
//  File.swift
//  TaskTracker
//
//  Created by Andrii Sachok on 17.03.2026.
//

import Foundation
import ComposableArchitecture
import Domain
import Repositories
import Storages
import Encryption
import SyncPack

public enum AuthFlowError: Error, Equatable {
    case missingSecurityData
    case invalidSalt
    case keychainFailed
    case firestoreFailed
    case unknown(String)
    
    func getDescription() -> String {
        switch self {
        case .missingSecurityData:
            return "Missing security data"
        case .invalidSalt:
            return "Invalid salt format"
        case .keychainFailed:
            return "Failed to restore secure key"
        case .firestoreFailed:
            return "Failed to load user data"
        case .unknown(let message):
            return message
        }
    }
}

@Reducer
public struct AuthFeature: Sendable {
    public init() {}
    @ObservableState
    public struct State: Equatable {
        public init() {}
        var email: String = ""
        var pwd: String = ""
        var isLoading: Bool = false
        var isFormValid: Bool {
            email.count > 5 && pwd.count > 3
        }
        @Presents var alert: AlertState<Action.Alert>?
    }
    public enum Action: BindableAction, Equatable {
        case binding(BindingAction<State>)
        case signup
        case signupSuccess(User)
        case login
        case loginSuccess(User)
        case failure(AuthFlowError)
        
        case switchToSignupTapped
        case switchToLoginTapped
        case delegate(Delegate)
        
        public enum Delegate {
            case switchToLogin
            case switchToSignup
        }
        
        case alert(PresentationAction<Alert>)
        
        public enum Alert: Equatable {
            case confirmError(_ error: AuthFlowError)
        }
    }
    
    @Dependency(\.authClient) var authClient
    @Dependency(\.appStateClient) var appStateClient
    @Dependency(\.syncClient) var syncClient
    
    public var body: some ReducerOf<Self> {
        BindingReducer()
        Reduce { state, action in
            switch action {
            case .signup:
                state.isLoading = true
                return .run { [email = state.email, pwd = state.pwd] send in
                    do {
                        let user = try await authClient.signUp(email: email, password: pwd)
                        
                        let encryptionParams = try EncryptionKeyStore.getUserEncryptionParams(uid: user.id)
                        let userData = [UserRepository.UserDataKey.encryptedKey.rawValue: encryptionParams.0, UserRepository.UserDataKey.keySalt.rawValue: encryptionParams.1]
                        
                        try await UserRepository.shared.setUserData(userId: user.id, data: userData)
                        
                        await send(.signupSuccess(user))
                        appStateClient.setUser(user)
                    } catch let error as AuthFlowError {
                        await send(.failure(error))
                    } catch {
                        await send(.failure(.unknown(error.localizedDescription)))
                    }
                }
            case .signupSuccess(let user):
                state.isLoading = false
                return .none
            
            case .login:
                state.isLoading = true
                return .run { [email = state.email, pwd = state.pwd] send in
                    do {
                        let user = try await authClient.login(email, pwd)
                        let userData = try await UserRepository.shared.getUserData(userId: user.id)
                        
                        guard let encryptedKey = userData[UserRepository.UserDataKey.encryptedKey.rawValue] as? String,
                              let keySalt = userData[UserRepository.UserDataKey.keySalt.rawValue] as? String else {
                            throw AuthFlowError.missingSecurityData
                        }
                        
                        do {
                            try EncryptionKeyStore.saveKeychainKeyFrom(
                                uid: user.id,
                                encryptedEncryptionKey: encryptedKey,
                                salt: keySalt
                            )
                        } catch {
                            throw AuthFlowError.keychainFailed
                        }
                        await send(.loginSuccess(user))
                        appStateClient.setUser(user)
                    } catch let error as AuthFlowError {
                        await send(.failure(error))
                    } catch {
                        await send(.failure(.unknown(error.localizedDescription)))
                    }
                }
            case .loginSuccess(let user):
                state.isLoading = false
                syncClient.scheduleSync()
                return .none
                
            case .switchToSignupTapped:
                return .send(.delegate(.switchToSignup))
                
            case .switchToLoginTapped:
                return .send(.delegate(.switchToLogin))
                
            case .failure(let error):
                state.isLoading = false
                state.alert = AlertState {
                    TextState("Error")
                } actions: {
                    ButtonState(role: .cancel, action: .confirmError(error)) {
                        TextState("Ok")
                    }
                } message: {
                    TextState(error.getDescription())
                }
                return .none
            case let .alert(.presented(.confirmError(error))):
                return .none
            case .alert:
                return .none
                
            default: return .none
            }
        }
        .ifLet(\.alert, action: \.alert)
    }
}
