//
//  SwiftUIView.swift
//  TaskTracker
//
//  Created by Andrii Sachok on 11.03.2026.
//

import SwiftUI
import ComposableArchitecture
import Domain

struct CategoryDetailView: View {
    @Bindable var store: StoreOf<CategoryDetailFeature>
    
    var body: some View {
        List {
            Section {
                if !store.category.description.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Description")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(store.category.description)
                            .font(.body)
                    }
                    .padding(.vertical, 4)
                }
            } header: {
                Text("Information")
            }
            
            ForEach(store.tasks) { task in
                TaskListItem(
                    showDetails: { store.send(.categoryDelegate(.showTaskDetails(task: task))) },
                    onEdit: { store.send(.categoryDelegate(.editTask(task: task))) },
                    onDelete: { store.send(.categoryDelegate(.deleteTask(task: task))) },
                    unlock: { store.send(.categoryDelegate(.unlockTask(task: task))) },
                    task: task, isUnlocked: store.unlockedTasks.contains(task.id)
                )
                .listRowSeparator(.hidden)
            }
                
            Section {
                Button(role: .destructive) {
                    store.send(.deleteCategory)
                } label: {
                    Label("Delete Category", systemImage: "trash")
                }
            }
        }
        .alert($store.scope(state: \.destination?.alert, action: \.destination.alert))
        .navigationTitle(store.category.name)
        .navigationBarTitleDisplayMode(.large)
    }
}

#Preview {
    CategoryDetailView(store: Store(initialState: CategoryDetailFeature.State(category: TaskCategory.mock()), reducer: {
        CategoryDetailFeature()
    }))
}
