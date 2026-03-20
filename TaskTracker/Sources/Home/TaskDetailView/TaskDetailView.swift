//
//  SwiftUIView.swift
//  TaskTracker
//
//  Created by Andrii Sachok on 11.03.2026.
//

import SwiftUI
import ComposableArchitecture
import Domain

@Reducer
public struct TaskDetailFeature : Sendable{
    public init() {}
    @ObservableState
    public struct State: Equatable {
        public init(task: Task) {
            self.task = task
        }
        let task: Task
    }
    public enum Action: Equatable {
        case deleteTask
        case delegate(Delegate)
        
        public enum Delegate: Equatable {
            case deleteTask(task: Task)
            case editTask(task: Task)
        }
    }
    @Dependency(\.dismiss) var dismiss
    
    public var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case .deleteTask:
                return .run { [task = state.task] send in
                    await send(.delegate(.deleteTask(task: task)))
                    await self.dismiss()
                }
            default: return .none
            }
        }
    }
}

struct TaskDetailView: View {
    @Bindable var store: StoreOf<TaskDetailFeature>
    
    var body: some View {
        List {
            Section {
                if let description = store.task.description, !description.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Description")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(description)
                            .font(.body)
                    }
                    .padding(.vertical, 4)
                }
                
                if let category = store.task.category {
                    LabeledContent("Category") {
                        HStack {
                            Text(category.name)
                            Circle()
                                .fill(Color(hex: category.colorHex, fallback: .blue))
                                .frame(width: 10, height: 10)
                        }
                    }
                }
            } header: {
                Text("Information")
            }
            
            Section {
                LabeledContent("Deadline") {
                    if let deadline = store.task.deadline {
                        Text(deadline.formatted(.dateTime.day().month().year().hour().minute()))
                            .foregroundStyle(.primary)
                    } else {
                        Text("No deadline")
                            .foregroundStyle(.tertiary)
                    }
                }
                
                LabeledContent("Created") {
                    if let createdAt = store.task.createdAt {
                        Text(createdAt, style: .date)
                            .foregroundStyle(.secondary)
                    }
                }
            } header: {
                Text("Dates")
            }
            
            Section {
                Button(role: .destructive) {
                    store.send(.deleteTask)
                } label: {
                    Label("Delete Task", systemImage: "trash")
                }
            }
            .disabled(store.task.createdAt == nil)
        }
        .navigationTitle(store.task.title)
        .navigationBarTitleDisplayMode(.large)
    }
}

#Preview {
    TaskDetailView(store: Store(initialState: TaskDetailFeature.State(task: Task.mock()), reducer: {
        TaskDetailFeature()
    }))
}
