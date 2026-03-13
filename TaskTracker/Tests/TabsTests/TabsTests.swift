//
//  Test.swift
//  TaskTracker
//
//  Created by Andrii Sachok on 06.03.2026.
//

import Testing
import ComposableArchitecture
@testable import Tabs
@testable import Home
@testable import Settings

@MainActor
struct TabsTests {

    @Test func tabSelected() async throws {
        let store = TestStoreOf<TabsFeature>(initialState: TabsFeature.State()) {
            TabsFeature()
        }
        #expect(store.state.selectedTab == .home)
        await store.send(.tabSelected(.settings)) {
            $0.selectedTab = .settings
        }
    }

}
