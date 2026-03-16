//
//  SwiftUIView.swift
//  TaskTracker
//
//  Created by Andrii Sachok on 06.03.2026.
//

import SwiftUI
import ComposableArchitecture

public struct HomeView: View {
    @Bindable var store: StoreOf<HomeFeature>
    @State private var isExpanded = false
    public init(store: StoreOf<HomeFeature>) {
        self.store = store
    }
    
    public var body: some View {
        NavigationStack(
            path: $store.scope(state: \.path, action: \.path)
        ) {
            ZStack {
                List {
                    CategoriesSectionView(store: store)
                    TasksSectionView(store: store)
                }
                .navigationTitle("Tasks Tracker")
                .navigationBarTitleDisplayMode(.large)
                .onAppear {
                    store.send(.onAppear)
                }
                .sheet(
                    item: $store.scope(
                        state: \.destination,
                        action: \.destination
                    )
                ) { destinationStore in
                    switch destinationStore.case {
                    case let .taskCreation(taskStore):
                        CreateTaskView(store: taskStore)
                            .presentationDetents([.medium, .large])
                            .interactiveDismissDisabled(true)
                    case let .categoryCreation(categoryStore):
                        CreateCategoryView(store: categoryStore)
                            .presentationDetents([.medium, .large])
                            .interactiveDismissDisabled(true)
                    }
                }
                
                if isExpanded {
                    Color.black.opacity(0.4)
                        .ignoresSafeArea()
                        .onTapGesture {
                            withAnimation { isExpanded = false }
                        }
                        .transition(.opacity)
                }
            }
            .overlay(alignment: .bottomTrailing) {
                FloatingActionButton(store: store, isExpanded: $isExpanded)
            }
            .alert($store.scope(state: \.alert, action: \.alert))
        } destination: { store in
            switch store.state {
            case .taskDetail(let state):
                if let store = store.scope(state: \.taskDetail, action: \.taskDetail) {
                    TaskDetailView(store: store)
                }
            case .categoryDetail(let state):
                if let store = store.scope(state: \.categoryDetail, action: \.categoryDetail) {
                    CategoryDetailView(store: store)
                }
            }
        }
    }
}

#Preview {
    HomeView(store: Store(initialState: HomeFeature.State(), reducer: {
        HomeFeature()
    }))
}
