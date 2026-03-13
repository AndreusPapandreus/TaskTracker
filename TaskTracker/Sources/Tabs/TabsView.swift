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

public struct TabsView: View {
    @Bindable var store: StoreOf<TabsFeature>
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
    }
}

#Preview {
    TabsView(store: Store(initialState: TabsFeature.State()) { TabsFeature() })
}
