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
        case validate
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
            case .validate:
                guard !state.task.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                    return .none
                }
                return .send(.submit)
            case .submit:
                return .send(.delegate(.onSaved(task: state.task, shouldUpdate: state.originalTask != nil)))
            case .cancel:
                return .send(.delegate(.onCancelled))
            default: return .none
            }
        }
    }
}

struct CreateTaskView: View {
    @Bindable var store: StoreOf<CreateTaskFeature>
    @State private var hasDueDate: Bool
    
    public init(store: StoreOf<CreateTaskFeature>) {
        self.store = store
        _hasDueDate = State(initialValue: store.task.deadline != nil)
    }
    
    var body: some View {
        VStack {
            actionBlock
            
            List {
                Section("Task") {
                    TextField(
                        "Title*",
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
                                .onTapGesture {
                                    store.task.category = nil
                                }
                            ForEach(store.taskCategories) { category in
                                self.categoryItemView(category: category)
                            }
                        }
                    }
                }
                
                Section("Deadline") {
                    Toggle("Has due date", isOn: $hasDueDate)
                        .onChange(of: hasDueDate) { oldValue, newValue in
                            if newValue {
                                store.task.deadline = Date.now
                            } else {
                                store.task.deadline = nil
                            }
                        }
                    
                    if hasDueDate {
                        DatePicker(
                            "Due date",
                            selection: $store.task.deadline.withDefault(.now),
                            displayedComponents: [.date, .hourAndMinute]
                        )
                        .disabled(!hasDueDate)
                    }
                }
                
                MediaSectionView(mediaItems: Binding(
                    get: {
                        store.task.mediaData?.items ?? []
                    },
                    set: { newValue in
                        if store.task.mediaData == nil {
                            store.task.mediaData = MediaInfo()
                        }
                        store.task.mediaData?.items = newValue
                    }
                ))
                
                if shouldShowSecurityBlock() {
                    Section("Security") {
                        Toggle("Protect with biometrics/passcode", isOn: $store.task.isProtected)
                    }
                }
            }
        }
        .hideKeyboardOnTap()
    }
    
    private var actionBlock: some View {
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
                store.send(.validate)
            }) {
                Label("Save", systemImage: "checkmark")
                    .font(.headline)
            }.buttonStyle(.borderedProminent)
        }
        .padding()
    }
    
    private func shouldShowSecurityBlock() -> Bool {
        return !(store.task.category?.isProtected ?? false)
    }
    
    @ViewBuilder
    private func categoryItemView(category: TaskCategory?) -> some View {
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
        .onTapGesture {
            store.task.category = category
        }
    }
}

#Preview {
    CreateTaskView(store: Store(initialState: CreateTaskFeature.State(), reducer: { CreateTaskFeature() }))
}
