//
//  File.swift
//  TaskTracker
//
//  Created by Andrii Sachok on 12.03.2026.
//

import Foundation
import ComposableArchitecture
import Home
import Settings

public enum Tab: Equatable {
    case home
    case settings
}

@Reducer
public struct TabsFeature {
    public init() {}
    @ObservableState
    public struct State: Equatable {
        public init(selectedTab: Tab = .home) {
            self.selectedTab = selectedTab
            self.homeTab = HomeFeature.State()
            self.settingsTab = SettingsFeature.State()
        }
        var selectedTab: Tab
        var homeTab: HomeFeature.State
        var settingsTab: SettingsFeature.State
    }
    public enum Action: Equatable {
        case tabSelected(Tab)
        case homeTab(HomeFeature.Action)
        case settingsTab(SettingsFeature.Action)
        case didBecomeActive
    }
    
    @Dependency(\.syncClient) var syncClient
    
    public var body: some ReducerOf<Self> {
        Scope(state: \.homeTab, action: \.homeTab) {
            HomeFeature()
        }
        Scope(state: \.settingsTab, action: \.settingsTab) {
            SettingsFeature()
        }
        Reduce { state, action in
            switch action {
            case let .tabSelected(tab):
                state.selectedTab = tab
                return .none
            case .homeTab, .settingsTab:
                return .none
            case .didBecomeActive:
                syncClient.scheduleSync()
                return .none
            }
        }
    }
}
