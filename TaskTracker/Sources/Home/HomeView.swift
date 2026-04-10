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
            path: $store.scope(
                state: \.navigationState.path,
                action: \.navigation.path
            )
        ) {
            homeView
        } destination: { store in
            HomeDestinationView(store: store)
        }
    }
    
    private var homeView: some View {
        ZStack {
            List {
                CategoriesSectionView(store: store)
                TasksSectionView(store: store)
            }
            .navigationTitle("Tasks Tracker")
            .navigationBarTitleDisplayMode(.large)
            .task {
                if !store.didLoad {
                    store.send(.onAppear)
                }
            }
            .sheet(
                item: $store.scope(
                    state: \.navigationState.destination,
                    action: \.navigation.destination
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
        .overlay(alignment: .topTrailing) {
            if store.syncStatus == .started {
                Text("Syncing..")
                    .font(.headline)
                    .foregroundStyle(.cyan)
                    .padding(.trailing)
            } else if store.syncStatus == .failed {
                Text("Sync failed(")
                    .font(.headline)
                    .foregroundStyle(.red)
                    .padding(.trailing)
            }
        }
        .overlay(alignment: .bottomTrailing) {
            FloatingActionButton(store: store, isExpanded: $isExpanded)
        }
        .alert($store.scope(
            state: \.navigationState.alert,
            action: \.navigation.alert
        ))
    }
}

#Preview {
    HomeView(store: Store(initialState: HomeFeature.State(), reducer: {
        HomeFeature()
    }))
}
