//
//  SwiftUIView.swift
//  TaskTracker
//
//  Created by Andrii Sachok on 20.03.2026.
//

import SwiftUI
import ComposableArchitecture

struct HomeDestinationView: View {
    let store: Store<NavigationFeature.Path.State, NavigationFeature.Path.Action>

    var body: some View {
        switch store.state {
        case .taskDetail:
            if let store = store.scope(state: \.taskDetail, action: \.taskDetail) {
                TaskDetailView(store: store)
            }

        case .categoryDetail:
            if let store = store.scope(state: \.categoryDetail, action: \.categoryDetail) {
                CategoryDetailView(store: store)
            }
        }
    }
}
