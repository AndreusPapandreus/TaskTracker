//
//  SwiftUIView.swift
//  TaskTracker
//
//  Created by Andrii Sachok on 06.03.2026.
//

import SwiftUI
import ComposableArchitecture

@Reducer
public struct SettingsFeature {
    public init() {}
    @ObservableState
    public struct State: Equatable {
        public init() {}
    }
    public enum Action {
    }
    public var body: some ReducerOf<Self> {
        EmptyReducer()
    }
}

public struct SettingsView: View {
    @Bindable var store: StoreOf<SettingsFeature>
    public init(store: StoreOf<SettingsFeature>) {
        self.store = store
    }
    
    public var body: some View {
        Text("Settings")
    }
}

#Preview {
    SettingsView(store: Store(initialState: SettingsFeature.State(), reducer: {
        SettingsFeature()
    }))
}
