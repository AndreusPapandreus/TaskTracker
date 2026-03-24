//
//  SwiftUIView.swift
//  TaskTracker
//
//  Created by Andrii Sachok on 06.03.2026.
//

import SwiftUI
import ComposableArchitecture
import Tabs
import Authentication
import FirebaseCore
import SyncPack

@Reducer(state: .equatable, action: .equatable)
public enum RootMode {
    case launching
    case signup(AuthFeature)
    case login(AuthFeature)
    case tabs(TabsFeature)
}

@Reducer
public struct RootFeature {
    public init() {}
    @ObservableState
    public struct State: Equatable {
        public init() {}
        public var mode: RootMode.State? = .launching
    }
    public enum Action: Equatable {
        case didFinishLaunching
        case authStateChanged(AuthorizationState)
        case showLogin
        case showTabs
        case mode(RootMode.Action)
    }
    
    @Dependency(\.appStateClient) var appStateClient
    @Dependency(\.syncClient) var syncClient
    
    public var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case .didFinishLaunching:
                FirebaseApp.configure()
                syncClient.scheduleSync()
                let authStream = appStateClient.authStateStream
                return .run { send in
                    for await state in authStream {
                        await send(.authStateChanged(state))
                    }
                }
                .cancellable(id: "auth_stream")
                
            case let .authStateChanged(newState):
                switch newState {
                case .unauthorized:
                    return .send(.showLogin)
                case let .authorized(user):
                    return .send(.showTabs)
                case .needsBiometricConfirmation:
                    return .send(.showLogin)
                }
                
            case .showTabs:
                state.mode = .tabs(TabsFeature.State())
                return .none
            case .showLogin:
                state.mode = .login(AuthFeature.State())
                return .none
                
            case .mode(.login(.loginSuccess)), .mode(.signup(.signupSuccess)):
                return .send(.showTabs)
                
            case .mode(.login(.delegate(.switchToSignup))):
                state.mode = .signup(AuthFeature.State())
                return .none
            case .mode(.signup(.delegate(.switchToLogin))):
                return .send(.showLogin)
                
            default: return .none
            }
        }
        .ifLet(\.mode, action: \.mode) {
            RootMode.body
        }
    }
}

public struct RootView: View {
    @Bindable var store: StoreOf<RootFeature>
    public init(store: StoreOf<RootFeature>) {
        self.store = store
    }
    public var body: some View {
        if let store = store.scope(state: \.mode, action: \.mode) {
            switch store.case {
            case .launching:
                Text("Launching...")
                
            case let .tabs(tabsStore):
                TabsView(store: tabsStore)
                
            case let .signup(signupStore):
                SignUpView(store: signupStore)
                
            case let .login(loginStore):
                LoginView(store: loginStore)
            }
        }
    }
}

#Preview {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    RootView(store: appDelegate.store)
        .onAppear {
            appDelegate.store.send(.didFinishLaunching)
        }
}
