//
//  File.swift
//  TaskTracker
//
//  Created by Andrii Sachok on 08.03.2026.
//

import SwiftUI
import ComposableArchitecture
import Domain
import Repositories

public struct HomeError: Error, Equatable {
    var title: String
    var description: String?
    var code: UInt16?
    
    static let unknown: Self = HomeError(title: "Unknown", description: nil, code: nil)
}

@Reducer(state: .equatable, action: .equatable)
public enum Destination {
    case taskCreation(CreateTaskFeature)
    case categoryCreation(CreateCategoryFeature)
}

struct LoadingState: Equatable {
    var tasks = false
    var categories = false
}

@Reducer
public struct HomeFeature: Sendable {
    public init() {}
    
    @ObservableState
    public struct State: Equatable {
        public init() {}
        var didLoad: Bool = false
        var categories: [TaskCategory] = []
        var tasks: [Task] = [] {
            didSet {
                $allTasks.withLock { allTasks in
                    allTasks = tasks
                }
            }
        }
        @Shared(.inMemory("all_tasks")) var allTasks: [Task] = []
        @Shared(.inMemory("unlocked_tasks")) var unlockedTasks: Set<UUID> = []
        @Shared(.inMemory("unlocked_categories")) var unlockedCategories: Set<UUID> = []
        var loadingState = LoadingState()
        var path = StackState<Path.State>()
        @Presents var destination: Destination.State?
        var alert: AlertState<Action.Alert>?
    }
    
    public enum Action: Equatable {
        case onAppear
        
        case loadTasks
        case loadCategories
        
        case tasksResponse(Result<([Task]), HomeError>)
        case categoriesResponse(Result<([TaskCategory]), HomeError>)
        
        case showTaskDialog(_ task: Task?)
        case showCategoryDialog(_ category: TaskCategory?)
        
        case unlockTask(_ task: Task)
        case taskUnlocked(_ task: Task)
        case unlockCategory(_ category: TaskCategory)
        case categoryUnlocked(_ category: TaskCategory)
        case authenticationFailed(_ error: HomeError)
        
        case deleteTask(_ task: Task)
        case deleteCategory(_ category: TaskCategory)
        
        case showTaskDetails(_ task: Task)
        case showCategoryDetails(_ category: TaskCategory)

        case taskSaved
        case saveTaskFailed(HomeError)
        case categorySaved
        case saveCategoryFailed(HomeError)
        
        case path(StackAction<Path.State, Path.Action>)
        case destination(PresentationAction<Destination.Action>)
        case alert(PresentationAction<Alert>)
        
        public enum Alert: Equatable {
            case confirmDeleteTask(_ task: Task)
            case confirmDeleteCategory(_ category: TaskCategory)
        }
    }
    
    @Reducer
    public struct Path {
        @ObservableState
        public enum State: Equatable {
            case taskDetail(TaskDetailFeature.State)
            case categoryDetail(CategoryDetailFeature.State)
        }
        
        public enum Action: Equatable {
            case taskDetail(TaskDetailFeature.Action)
            case categoryDetail(CategoryDetailFeature.Action)
        }
        
        public var body: some ReducerOf<Self> {
            Scope(state: \.taskDetail, action: \.taskDetail) {
                TaskDetailFeature()
            }
            Scope(state: \.categoryDetail, action: \.categoryDetail) {
                CategoryDetailFeature()
            }
        }
    }
    
    @Dependency(\.taskClient) var taskClient
    
    public var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case .onAppear:
                guard !state.didLoad else { return .none }
                state.didLoad = true
                return .merge(
                    .send(.loadTasks),
                    .send(.loadCategories)
                )
                
            case .loadTasks:
                state.loadingState.tasks = true
                return .run { send in
                    do {
                        let tasks = try await taskClient.fetchTasks()
                        await send(.tasksResponse(.success(tasks)))
                    } catch {
                        await send(.tasksResponse(.failure(HomeError(title: error.localizedDescription))))
                    }
                }
            case .loadCategories:
                state.loadingState.categories = true
                return .run { send in
                    do {
                        let categories = try await taskClient.fetchCategories()
                        await send(.categoriesResponse(.success(categories)))
                    } catch {
                        await send(.categoriesResponse(.failure(HomeError(title: error.localizedDescription))))
                    }
                }
                
            case .tasksResponse(let result):
                switch result {
                case .failure(let error):
                    print(error.title)
                case .success(let tasks):
                    state.tasks = tasks
                    print("Fetched tasks")
                }
                state.loadingState.tasks = false
                return .none
            case .categoriesResponse(let result):
                switch result {
                case .failure(let error):
                    print(error.title)
                case .success(let categories):
                    state.categories = categories
                    print("Fetched categories")
                }
                state.loadingState.categories = false
                return .none
                
            case .showTaskDialog(let task):
                guard state.destination == nil else { return .none }
                state.destination = .taskCreation(CreateTaskFeature.State(task: task, categories: state.categories))
                return .none
            case .showCategoryDialog(let category):
                state.destination = .categoryCreation(CreateCategoryFeature.State(category: category))
                return .none
                
            case .deleteTask(let task):
                state.alert = AlertState {
                    TextState("Delete Task")
                } actions: {
                    ButtonState(role: .destructive, action: .confirmDeleteTask(task)) {
                        TextState("Delete")
                    }
                    ButtonState(role: .cancel) {
                        TextState("Cancel")
                    }
                } message: {
                    TextState("Are you sure you want to delete this task?")
                }
                return .none
            case .deleteCategory(let category):
                state.alert = AlertState {
                    TextState("Delete Category")
                } actions: {
                    ButtonState(role: .destructive, action: .confirmDeleteCategory(category)) {
                        TextState("Delete")
                    }
                    ButtonState(role: .cancel) {
                        TextState("Cancel")
                    }
                } message: {
                    TextState("Are you sure you want to delete this category?")
                }
                return .none
                
            case let .alert(.presented(.confirmDeleteTask(task))):
                return .run { send in
                    do {
                        try await taskClient.deleteTask(task.id)
                        await send(.loadTasks)
                    } catch {
                        await send(.saveTaskFailed(HomeError(title: error.localizedDescription)))
                    }
                }
            case let .alert(.presented(.confirmDeleteCategory(category))):
                return .run { send in
                    do {
                        try await taskClient.deleteCategory(category.id)
                        await send(.categorySaved)
                    } catch {
                        await send(.saveCategoryFailed(HomeError(title: error.localizedDescription)))
                    }
                }
            case .alert:
                return .none
            
            case .showTaskDetails(let task):
                state.path.append(.taskDetail(TaskDetailFeature.State(task: task)))
                return .none
            case .showCategoryDetails(let category):
                state.path.append(.categoryDetail(CategoryDetailFeature.State(category: category)))
                return .none
                
            case .path(.element(id: _, action: .taskDetail(.delegate(.deleteTask(let task))))):
                return .run { send in
                    await send(.deleteTask(task))
                }
            case .path(.element(id: _, action: .categoryDetail(.categoryDelegate(.deleteTask(let task))))):
                return .run { send in
                    await send(.deleteTask(task))
                }
            case .path(.element(id: _, action: .categoryDetail(.categoryDelegate(.editTask(let task))))):
                return .run { send in
                    await send(.showTaskDialog(task))
                }
            case .path(.element(id: _, action: .categoryDetail(.categoryDelegate(.unlockTask(let task))))):
                return .run { send in
                    await send(.unlockTask(task))
                }
            case .path(.element(id: _, action: .categoryDetail(.categoryDelegate(.showTaskDetails(let task))))):
                return .run { send in
                    await send(.showTaskDetails(task))
                }
            case .path(.element(id: _, action: .categoryDetail(.categoryDelegate(.deleteCategory(let category))))):
                return .run { send in
                    await send(.deleteCategory(category))
                }
                
            case .destination(.presented(.taskCreation(.delegate(.onCancelled)))):
                state.destination = nil
                return .none
            case .destination(.presented(.taskCreation(.delegate(.onSaved(var newTask, let shouldUpdate))))):
                state.destination = nil
                newTask.prepareForSubmission()
                state.$unlockedTasks.withLock { tasks in
                    tasks.remove(newTask.id)
                }
                return .run { [newTask] send in
                    do {
                        if shouldUpdate {
                            try await taskClient.updateTask(newTask)
                        } else {
                            try await taskClient.saveTask(newTask)
                        }
                        await send(.taskSaved)
                    } catch {
                        await send(.saveTaskFailed(HomeError(title: error.localizedDescription)))
                    }
                }
                
            case .taskSaved:
                print("Success")
                return .run { send in
                    await send(.loadTasks)
                }
            case .saveTaskFailed(let error):
                state.alert = AlertState {
                    TextState("Save task failed")
                } actions: {
                    ButtonState(role: .cancel) {
                        TextState("Ok")
                    }
                } message: {
                    TextState(error.title)
                }
                return .none
            case .categorySaved:
                print("Success")
                return .merge (
                    .send(.loadCategories),
                    .send(.loadTasks)
                )
            case .saveCategoryFailed(let error):
                state.alert = AlertState {
                    TextState("Save category failed")
                } actions: {
                    ButtonState(role: .cancel) {
                        TextState("Ok")
                    }
                } message: {
                    TextState(error.title)
                }
                return .none
                
            case .unlockTask(let task):
                return .run { send in
                    do {
                        let decryptedTask = try await taskClient.decryptTask(task)
                        await send(.taskUnlocked(decryptedTask))
                    } catch {
                        await send(.authenticationFailed(HomeError(title: error.localizedDescription)))
                    }
                }
            case .unlockCategory(let category):
                return .run { send in
                    do {
                        await send(.categoryUnlocked(category))
                    } catch {
                        await send(.authenticationFailed(HomeError(title: error.localizedDescription)))
                    }
                }
                
            case .taskUnlocked(let task):
                if let index = state.tasks.firstIndex(where: { $0.id == task.id }) {
                    state.tasks[index] = task
                }
                state.$unlockedTasks.withLock { tasks in
                    tasks.insert(task.id)
                }
                return .none
            case .categoryUnlocked(let category):
                let taskIdsToUnlock = state.tasks.filter({$0.category?.id == category.id}).map({$0.id})
                
                state.$unlockedCategories.withLock { $0.insert(category.id) }
                state.$unlockedTasks.withLock { tasks in
                    tasks.formUnion(taskIdsToUnlock)
                }
                return .none
                
            case .authenticationFailed(let error):
                state.alert = AlertState {
                    TextState("Authentication failed")
                } actions: {
                    ButtonState(role: .cancel) {
                        TextState("Ok")
                    }
                } message: {
                    TextState(error.title)
                }
                return .none
                
            case .destination(.presented(.taskCreation(.delegate(.createCategory)))):
                state.destination = .categoryCreation(CreateCategoryFeature.State(category: nil))
                return .none
            case .destination(.presented(.categoryCreation(.delegate(.onCancelled)))):
                state.destination = nil
                return .none
            case .destination(.presented(.categoryCreation(.delegate(.onSaved(var newCategory, let shouldUpdate))))):
                state.destination = nil
                newCategory.updateTimeStamp()
                state.$unlockedCategories.withLock { categories in
                    categories.remove(newCategory.id)
                }
                return .run { [newCategory] send in
                    do {
                        if shouldUpdate {
                            try await taskClient.updateCategory(newCategory)
                        } else {
                            try await taskClient.saveCategory(newCategory)
                        }
                        await send(.categorySaved)
                    } catch {
                        await send(.saveCategoryFailed(HomeError(title: error.localizedDescription)))
                    }
                }
            default: return .none
            }
        }
        .forEach(\.path, action: \.path) {
            Path()
        }
        .ifLet(\.$destination, action: \.destination)
        .ifLet(\.alert, action: \.alert)
    }
}
