//
//  File.swift
//  TaskTracker
//
//  Created by Andrii Sachok on 08.03.2026.
//

import SwiftUI
import ComposableArchitecture
import Domain
import SyncPack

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
    
    public enum UISyncStatus: Equatable, Sendable {
        case failed
        case finished
        case started
    }
    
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
        var syncStatus: UISyncStatus = .finished
        var path = StackState<Path.State>()
        @Presents var destination: Destination.State?
        @Presents var alert: AlertState<Action.Alert>?
    }
    
    public enum Action: Equatable {
        case onAppear
        case syncingChanged(UISyncStatus)
        
        case loadTasks(Bool)
        case loadCategories(Bool)
        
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
        case deleteTaskResponse(Result<String, HomeError>, removedTask: Task, index: Int)
        case deleteCategoryResponse(Result<String, HomeError>, removedCategory: TaskCategory, index: Int)
        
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
    @Dependency(\.syncClient) var syncClient
    
    public var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case .onAppear:
                guard !state.didLoad else { return .none }
                state.didLoad = true
                return .merge(
                    .run { send in
                        for await value in syncClient.isSyncingPublisher.values {
                            await send(.syncingChanged(value ? .started : .finished), animation: .easeInOut)
                        }
                    },
                    .run { send in
                        for await value in syncClient.allSyncedPublisher.values {
                            if value {
                                await send(.loadCategories(true))
                                await send(.loadTasks(true))
                            } else {
                                await send(.syncingChanged(.failed), animation: .easeInOut)
                            }
                        }
                    },
                    .merge ([.send(.loadCategories(false)), .send(.loadTasks(false))])
                )
                
            case let .syncingChanged(newValue):
                state.syncStatus = newValue
                return .none
                
            case let .loadTasks(isFromSync):
                state.loadingState.tasks = !isFromSync
                return .run { send in
                    do {
                        let tasks = try await taskClient.fetchTasks()
                        await send(.tasksResponse(.success(tasks)), animation: .default)
                    } catch {
                        await send(.tasksResponse(.failure(HomeError(title: error.localizedDescription))), animation: .default)
                    }
                }
            case let .loadCategories(isFromSync):
                state.loadingState.categories = !isFromSync
                return .run { send in
                    do {
                        let categories = try await taskClient.fetchCategories()
                        await send(.categoriesResponse(.success(categories)), animation: .default)
                    } catch {
                        await send(.categoriesResponse(.failure(HomeError(title: error.localizedDescription))), animation: .default)
                    }
                }
                
            case .tasksResponse(let result):
                switch result {
                case .failure(let error):
                    print(error.title)
                case .success(let tasks):
                    state.$unlockedTasks.withLock { tasks in
                        tasks.removeAll()
                    }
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
                    state.$unlockedCategories.withLock { categories in
                        categories.removeAll()
                    }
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
                state.path.removeAll(where: { $0.taskDetail?.task.id == task.id })
                state.alert = AlertState {
                    TextState("Delete Task")
                } actions: {
                    ButtonState(role: .destructive, action: .send(.confirmDeleteTask(task), animation: .easeOut)) {
                        TextState("Delete")
                    }
                    ButtonState(role: .cancel) {
                        TextState("Cancel")
                    }
                } message: {
                    TextState("Are you sure you want to delete task «\(task.title)»?")
                }
                return .none
                
            case .deleteCategory(let category):
                state.path.removeAll(where: { $0.categoryDetail?.category.id == category.id })
                state.alert = AlertState {
                    TextState("Delete Category")
                } actions: {
                    ButtonState(role: .destructive, action: .send(.confirmDeleteCategory(category), animation: .easeOut)) {
                        TextState("Delete")
                    }
                    ButtonState(role: .cancel) {
                        TextState("Cancel")
                    }
                } message: {
                    TextState("Are you sure you want to delete category «\(category.name)»?")
                }
                return .none
                
            case let .alert(.presented(.confirmDeleteTask(task))):
                guard let index = state.tasks.firstIndex(where: { $0.id == task.id }) else {
                    return .none
                }
                let removedTask = state.tasks.remove(at: index)
                return .run { send in
                    do {
                        try await taskClient.deleteTask(with: task.id)
                    } catch {
                        await send(.deleteTaskResponse(.failure(HomeError(title: error.localizedDescription)), removedTask: removedTask, index: index))
                    }
                }
            case let .deleteTaskResponse(.failure(error), task, index):
                state.tasks.insert(task, at: index)
                state.alert = AlertState {
                    TextState("Delete task failed")
                } actions: {
                    ButtonState(role: .cancel) {
                        TextState("Ok")
                    }
                } message: {
                    TextState(error.title)
                }
                return .none
            case let .alert(.presented(.confirmDeleteCategory(category))):
                guard let index = state.categories.firstIndex(where: { $0.id == category.id }) else {
                    return .none
                }
                let removedCategory = state.categories.remove(at: index)
                return .run { send in
                    do {
                        try await taskClient.deleteCategory(id: category.id)
                        await send(.loadTasks(false))
                    } catch {
                        await send(.deleteCategoryResponse(.failure(HomeError(title: error.localizedDescription)), removedCategory: removedCategory, index: index))
                    }
                }
            case let .deleteCategoryResponse(.failure(error), category, index):
                state.categories.insert(category, at: index)
                state.alert = AlertState {
                    TextState("Delete category failed")
                } actions: {
                    ButtonState(role: .cancel) {
                        TextState("Ok")
                    }
                } message: {
                    TextState(error.title)
                }
                return .send(.loadTasks(false))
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
            case .destination(.presented(.taskCreation(.delegate(.onSaved(let newTask, let shouldUpdate))))):
                state.destination = nil
                let submissionTask = newTask.preparedForSubmission()
                state.$unlockedTasks.withLock { tasks in
                    tasks.remove(submissionTask.id)
                }
                return .run { [submissionTask] send in
                    do {
                        if shouldUpdate {
                            try await taskClient.updateTask(submissionTask)
                        } else {
                            try await taskClient.saveTask(submissionTask)
                        }
                        await send(.taskSaved)
                    } catch {
                        await send(.saveTaskFailed(HomeError(title: error.localizedDescription)))
                    }
                }
                
            case .taskSaved:
                return .run { send in
                    await send(.loadTasks(false), animation: .default)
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
                return .run { send in
                    await send(.loadCategories(false), animation: .default)
                }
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
                        let decryptedTask = try await taskClient.decryptTask(task: task)
                        await send(.taskUnlocked(decryptedTask))
                    } catch {
                        await send(.authenticationFailed(HomeError(title: error.localizedDescription)))
                    }
                }
            case .unlockCategory(let category):
                return .run { send in
                    await send(.categoryUnlocked(category))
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
            case .destination(.presented(.categoryCreation(.delegate(.onSaved(let newCategory, let shouldUpdate))))):
                state.destination = nil
                let preparedForSubmission = newCategory.preparedForSubmission()
                state.$unlockedCategories.withLock { categories in
                    categories.remove(preparedForSubmission.id)
                }
                return .run { [preparedForSubmission] send in
                    do {
                        if shouldUpdate {
                            try await taskClient.updateCategory(preparedForSubmission)
                        } else {
                            try await taskClient.saveCategory(preparedForSubmission)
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
