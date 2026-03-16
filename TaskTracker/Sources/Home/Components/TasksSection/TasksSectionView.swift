//
//  SwiftUIView.swift
//  TaskTracker
//
//  Created by Andrii Sachok on 10.03.2026.
//

import SwiftUI
import ComposableArchitecture

struct TasksSectionView: View {
    @Bindable var store: StoreOf<HomeFeature>
    
    var body: some View {
        Section("Tasks") {
            if store.loadingState.tasks {
                ProgressView()
            } else if store.tasks.isEmpty {
                VStack {
                    Text("You don’t have any tasks, just add a new one")
                        .foregroundStyle(.gray)
                        .fontDesign(.monospaced)
                        .multilineTextAlignment(.center)
                }
            } else {
                ForEach(store.tasks) { task in
                    TaskListItem(
                        showDetails: { store.send(.showTaskDetails(task)) },
                        onEdit: { store.send(.showTaskDialog(task)) },
                        onDelete: { store.send(.deleteTask(task)) }, unlock: { store.send(.unlockTask(task)) },
                        task: task, isUnlocked: store.unlockedTasks.contains(task.id)
                    )
                }
                .animation(.default, value: store.tasks)
                .listRowSeparator(.hidden)
            }
        }
    }
}
