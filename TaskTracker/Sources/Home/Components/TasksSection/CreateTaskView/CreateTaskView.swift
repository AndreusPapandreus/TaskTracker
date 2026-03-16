//
//  SwiftUIView.swift
//  TaskTracker
//
//  Created by Andrii Sachok on 11.03.2026.
//

import SwiftUI
import ComposableArchitecture
import Domain
import Extensions

@Reducer
public struct CreateTaskFeature {
    public init() {}
    @ObservableState
    public struct State: Equatable {
        public init(task: Task? = nil, categories: [TaskCategory] = []) {
            self.originalTask = task
            self.task = task ?? Task.empty()
            self.taskCategories = categories
        }
        let originalTask: Task?
        var task: Task
        let taskCategories: [TaskCategory]
    }
    public enum Action: BindableAction, Equatable {
        case submit
        case cancel
        case binding(BindingAction<State>)
        case delegate(Delegate)
        
        public enum Delegate: Equatable {
            case onSaved(task: Task, shouldUpdate: Bool)
            case onCancelled
            case createCategory
        }
    }
    public var body: some ReducerOf<Self> {
        BindingReducer()
        Reduce { state, action in
            switch action {
            case .submit:
                print("Submit")
                return .send(.delegate(.onSaved(task: state.task, shouldUpdate: state.originalTask != nil)))
            case .cancel:
                print("Cancel")
                return .send(.delegate(.onCancelled))
            default: return .none
            }
        }
    }
}

struct CreateTaskView: View {
    @Bindable var store: StoreOf<CreateTaskFeature>
    public init(store: StoreOf<CreateTaskFeature>) {
        self.store = store
    }
    
    var body: some View {
        VStack {
            HStack {
                Button(action: {
                    store.send(.cancel)
                }) {
                    Label("Cancel", systemImage: "xmark")
                        .font(.headline)
                }.buttonStyle(.bordered)
                
                Spacer()
                
                Text(store.originalTask?.isEmpty ?? true ? "Create task" : "Update task")
                    .font(.headline)
                
                Spacer()
                
                Button(action: {
                    store.send(.submit)
                }) {
                    Label("Save", systemImage: "checkmark")
                        .font(.headline)
                }.buttonStyle(.borderedProminent)
            }
            .padding()
            
            Form {
                Section("Task") {
                    TextField(
                        "Title",
                        text: $store.task.title
                    )
                    
                    TextField(
                        "Description",
                        text: $store.task.description.withDefault(""),
                        axis: .vertical
                    )
                    .lineLimit(3...10)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.sentences)
                }
                
                Section("Category") {
                    if store.taskCategories.isEmpty {
                        VStack {
                            ContentUnavailableView(
                                "No Categories",
                                systemImage: "folder",
                                description: Text("No categories available for selection")
                            )
                            Button(action: {
                                store.send(.delegate(.createCategory))
                            }) {
                                Text("Create now")
                            }.buttonStyle(.borderedProminent)
                        }
                    } else {
                        VStack(spacing: 8) {
                            self.categoryItemView(category: nil)
                            ForEach(store.taskCategories) { category in
                                self.categoryItemView(category: category)
                            }
                        }
                    }
                }
                
                Section("Deadline") {
                    Toggle("Has due date", isOn: $store.task.hasDueDate)
                        .onChange(of: store.task.hasDueDate) { oldValue, newValue in
                            if newValue {
                                store.task.deadline = Date.now
                            } else {
                                store.task.deadline = nil
                            }
                        }
                    if store.task.hasDueDate {
                        DatePicker(
                            "Due date",
                            selection: $store.task.deadline.withDefault(.now),
                            displayedComponents: [.date, .hourAndMinute]
                        )
                        .disabled(!store.task.hasDueDate)
                    }
                }
                
                if store.task.category?.isProtected == false || store.task.category == nil {
                    Section("Security") {
                        Toggle("Protect with biometrics/passcode", isOn: $store.task.isProtected)
                    }
                }
            }
        }
        .hideKeyboardOnTap()
    }
    
    @ViewBuilder
    private func categoryItemView(category: TaskCategory?) -> some View {
        Button {
            store.task.category = category
        } label: {
            HStack {
                Label(category?.name ?? "None", systemImage: category?.isProtected ?? false ? "lock" : "folder.fill")
                Spacer()
                if store.task.category == category {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                }
            }
            .padding(.vertical, 6)
            .padding(.horizontal, 10)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(store.task.category == category ? Color.green.opacity(0.15) : Color.clear)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)

    }
}

#Preview {
    CreateTaskView(store: Store(initialState: CreateTaskFeature.State(), reducer: { CreateTaskFeature() }))
}
