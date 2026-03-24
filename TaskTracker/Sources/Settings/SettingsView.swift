//
//  SwiftUIView.swift
//  TaskTracker
//
//  Created by Andrii Sachok on 06.03.2026.
//

import SwiftUI
import ComposableArchitecture
import Authentication

@Reducer
public struct SettingsFeature: Sendable {
    public init() {}
    @ObservableState
    public struct State: Equatable {
        public init() {}
    }
    public enum Action: Equatable {
        case logout
    }
    
    @Dependency(\.authClient) var authClient
    @Dependency(\.appStateClient) var appStateClient
    
    public var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case .logout:
                return .run { send in
                    try await authClient.logout()
                    appStateClient.logout()
                }
            default: return .none
            }
        }
    }
}

public struct SettingsView: View {
    @Bindable var store: StoreOf<SettingsFeature>
    public init(store: StoreOf<SettingsFeature>) {
        self.store = store
    }
    
    public var body: some View {
        VStack {
            Button(action: {
                store.send(.logout)
            }) {
                Text("Logout")
            }
            .buttonStyle(.borderedProminent)
        }
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.large)
    }
}

#Preview {
    SettingsView(store: Store(initialState: SettingsFeature.State(), reducer: {
        SettingsFeature()
    }))
}
