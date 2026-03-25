//
//  SwiftUIView.swift
//  TaskTracker
//
//  Created by Andrii Sachok on 06.03.2026.
//

import SwiftUI
import ComposableArchitecture
import Home
import Settings
import SyncPack

public struct TabsView: View {
    @Environment(\.scenePhase) private var scenePhase
    @Bindable var store: StoreOf<TabsFeature>
    @State private var lastPhase: ScenePhase = .active
    
    public init(store: StoreOf<TabsFeature>) {
        self.store = store
    }
    
    public var body: some View {
        TabView(selection: $store.selectedTab.sending(\.tabSelected)) {
            HomeView(store: store.scope(state: \.homeTab, action: \.homeTab))
                .tabItem {
                    Image(systemName: "house")
                    Text("Home")
                }
                .tag(Tab.home)
            
            SettingsView(store: store.scope(state: \.settingsTab, action: \.settingsTab))
                .tabItem {
                    Image(systemName: "gear")
                    Text("Settings")
                }
                .tag(Tab.settings)
        }
        .onChange(of: scenePhase) { newPhase in
            defer {
                if newPhase == .active || newPhase == .background {
                    lastPhase = newPhase
                }
            }
            
            if newPhase == .active && lastPhase == .background {
                store.send(.didBecomeActive)
            }
        }
    }
}

#Preview {
    TabsView(store: Store(initialState: TabsFeature.State()) { TabsFeature() })
}
