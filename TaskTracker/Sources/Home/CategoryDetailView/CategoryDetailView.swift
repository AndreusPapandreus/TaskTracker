//
//  SwiftUIView.swift
//  TaskTracker
//
//  Created by Andrii Sachok on 11.03.2026.
//

import SwiftUI
import ComposableArchitecture
import Domain
import Repositories

@Reducer
public struct CategoryDetailFeature : Sendable {
    public init() {}
    @ObservableState
    public struct State: Equatable {
        public init(category: TaskCategory) {
            self.category = category
        }
        let category: TaskCategory
        @Shared(.inMemory("all_tasks")) var allTasks: [Task] = []
        @Shared(.inMemory("unlocked_tasks")) var unlockedTasks: Set<UUID> = []
        var tasks: [Task] {
            return allTasks.filter({$0.category?.id == category.id})
        }
    }
    public enum Action: Equatable {
        case deleteCategory
        case categoryDelegate(Delegate)
        
        public enum Delegate: Equatable {
            case deleteCategory(category: TaskCategory)
            case deleteTask(task: Task)
            case editTask(task: Task)
            case unlockTask(task: Task)
            case showTaskDetails(task: Task)
        }
    }
    @Dependency(\.dismiss) var dismiss
    @Dependency(\.taskClient) var taskRepository
    
    public var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case .deleteCategory:
                return .run { [category = state.category] send in
                    await send(.categoryDelegate(.deleteCategory(category: category)))
                    await self.dismiss()
                }
            default: return .none
            }
        }
    }
}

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
        .navigationTitle(store.category.name)
        .navigationBarTitleDisplayMode(.large)
    }
}

#Preview {
    CategoryDetailView(store: Store(initialState: CategoryDetailFeature.State(category: TaskCategory.mock()), reducer: {
        CategoryDetailFeature()
    }))
}
