//
//  File.swift
//  TaskTracker
//
//  Created by Andrii Sachok on 08.03.2026.
//

import Foundation
import ComposableArchitecture
import Domain
import Repositories

enum HomeError: Error, Equatable {
    case networkIssue
    case retrieveFailed(String)
    case unknown(String)
}

@Reducer(state: .equatable)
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
        var tasks: [Task] = []
        var loadingState = LoadingState()
        var error: HomeError? = nil
        var path = StackState<Path.State>()
        @Presents var destination: Destination.State?
    }
    
    public enum Action {
        case onAppear
        
        case loadTasks
        case loadCategories
        
        case tasksResponse(Result<([Task]), Error>)
        case categoriesResponse(Result<([TaskCategory]), Error>)
        
        case showTaskDialog(_ task: Task?)
        case showCategoryDialog(_ category: TaskCategory?)
        
        case deleteTask(_ task: Task)
        case deleteCategory(_ category: TaskCategory)
        
        case showTaskDetails(_ task: Task)
        case showCategoryDetails(_ category: TaskCategory)

        case taskSaved
        case saveTaskFailed(Error)
        case categorySaved
        case saveCategoryFailed(Error)
        
        case path(StackAction<Path.State, Path.Action>)
        case destination(PresentationAction<Destination.Action>)
    }
    
    @Reducer
    public struct Path {
        @ObservableState
        public enum State: Equatable {
            case taskDetail(TaskDetailFeature.State)
            case categoryDetail(CategoryDetailFeature.State)
        }
        
        public enum Action {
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
                        await send(.tasksResponse(.failure(error)))
                    }
                }
            case .loadCategories:
                state.loadingState.categories = true
                return .run { send in
                    do {
                        let categories = try await taskClient.fetchCategories()
                        await send(.categoriesResponse(.success(categories)))
                    } catch {
                        await send(.categoriesResponse(.failure(error)))
                    }
                }
                
            case .tasksResponse(let result):
                switch result {
                case .failure(let error):
                    print("Error")
                    state.error = HomeError.unknown(error.localizedDescription)
                case .success(let tasks):
                    state.tasks = tasks
                    print("Fetched tasks")
                    for id in state.path.ids {
                        if case var .categoryDetail(child) = state.path[id: id] {
                            child.allTasks = tasks
                            state.path[id: id] = .categoryDetail(child)
                        }
                    }
                }
                state.loadingState.tasks = false
                return .none
            case .categoriesResponse(let result):
                switch result {
                case .failure(let error):
                    print("Error")
                    state.error = HomeError.unknown(error.localizedDescription)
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
                return .run { send in
                    do {
                        try await taskClient.deleteTask(task.id)
                        await send(.loadTasks)
                    } catch {
                        await send(.saveTaskFailed(error))
                    }
                }
            case .deleteCategory(let category):
                return .run { send in
                    do {
                        try await taskClient.deleteCategory(category.id)
                        await send(.categorySaved)
                    } catch {
                        await send(.saveCategoryFailed(error))
                    }
                }
                
            case .showTaskDetails(let task):
                state.path.append(.taskDetail(TaskDetailFeature.State(task: task)))
                return .none
            case .showCategoryDetails(let category):
                state.path.append(.categoryDetail(CategoryDetailFeature.State(category: category, allTasks: state.tasks)))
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
                return .run { send in
                    do {
                        if shouldUpdate {
                            try await taskClient.updateTask(newTask)
                        } else {
                            try await taskClient.saveTask(newTask)
                        }
                        await send(.taskSaved)
                    } catch {
                        await send(.saveTaskFailed(error))
                    }
                }
                
            case .taskSaved:
                print("Success")
                return .run { send in
                    await send(.loadTasks)
                }
            case .saveTaskFailed(let error):
                state.error = HomeError.unknown(error.localizedDescription)
                return .none
            case .categorySaved:
                print("Success")
                return .merge (
                    .send(.loadCategories),
                    .send(.loadTasks)
                )
            case .saveCategoryFailed(let error):
                state.error = HomeError.unknown(error.localizedDescription)
                return .none
                
            case .destination(.presented(.taskCreation(.delegate(.createCategory)))):
                state.destination = .categoryCreation(CreateCategoryFeature.State(category: nil))
                return .none
            case .destination(.presented(.categoryCreation(.delegate(.onCancelled)))):
                state.destination = nil
                return .none
            case .destination(.presented(.categoryCreation(.delegate(.onSaved(let newCategory, let shouldUpdate))))):
                state.destination = nil
                return .run { send in
                    do {
                        if shouldUpdate {
                            try await taskClient.updateCategory(newCategory)
                        } else {
                            try await taskClient.saveCategory(newCategory)
                        }
                        await send(.categorySaved)
                    } catch {
                        await send(.saveCategoryFailed(error))
                    }
                }
            default: return .none
            }
        }
        .forEach(\.path, action: \.path) {
            Path()
        }
        .ifLet(\.$destination, action: \.destination)
    }
}
