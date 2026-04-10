//
//  SwiftUIView.swift
//  TaskTracker
//
//  Created by Andrii Sachok on 10.03.2026.
//

import SwiftUI
import ComposableArchitecture
import Domain

struct TasksSectionView: View {
    @Bindable var store: StoreOf<HomeFeature>
    
    var body: some View {
        Section("Tasks") {
            if store.tasksState.loadingState.isLoading {
                ProgressView()
            } else if store.tasksState.tasks.isEmpty {
                VStack {
                    Text("You don’t have any tasks, just add a new one")
                        .foregroundStyle(.gray)
                        .fontDesign(.monospaced)
                        .multilineTextAlignment(.center)
                }
            } else {
                ForEach(store.tasksState.tasks, id: \.id) { task in
                    TaskListItem(
                        showDetails: { store.send(.navigation(.showTaskDetails(task))) },
                        onEdit: { store.send(.task(.showTaskDialog(task))) },
                        onDelete: { store.send(.navigation(.deleteTaskConfirmation(task))) },
                        unlock: { store.send(.task(.unlockTask(task))) },
                        task: task, isUnlocked: store.tasksState.unlockedTasks.contains(task.id)
                    )
                }
                .listRowSeparator(.hidden)
            }
        }
    }
}
