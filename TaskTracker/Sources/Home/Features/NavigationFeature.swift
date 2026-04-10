//
//  File.swift
//  TaskTracker
//
//  Created by Andrii Sachok on 08.03.2026.
//

import SwiftUI
import ComposableArchitecture
import Domain

@Reducer(state: .equatable, action: .equatable)
public enum Destination {
    case taskCreation(CreateTaskFeature)
    case categoryCreation(CreateCategoryFeature)
}

@Reducer
public struct NavigationFeature: Sendable {
    public init() {}
    
    @ObservableState
    public struct State: Equatable {
        public init() {}
        
        var path = StackState<Path.State>()
        @Presents var destination: Destination.State?
        @Presents var alert: AlertState<Action.Alert>?
    }
    
    public enum Action: Equatable {
        case path(StackAction<Path.State, Path.Action>)
        case destination(PresentationAction<Destination.Action>)
        case alert(PresentationAction<Alert>)
        
        case showTaskCreation(Task?, [TaskCategory])
        case showCategoryCreation(TaskCategory?)
        case showTaskDetails(Task)
        case showCategoryDetails(TaskCategory)
        case authenticationError(HomeError)
        case deleteTaskConfirmation(Task)
        case deleteCategoryConfirmation(TaskCategory)

        case delegate(Delegate)
        
        public enum Delegate: Equatable {
            case confirmDeleteTask(Task)
            case confirmDeleteCategory(TaskCategory)
            case editTask(Task)
            case unlockTask(Task)
            case showTaskDialog(Task?)
            case createCategory
            case saveTask(Task, shouldUpdate: Bool)
            case saveCategory(TaskCategory, shouldUpdate: Bool)
        }
       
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
    
    public var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case let .alert(.presented(.confirmDeleteTask(task))):
                return .send(.delegate(.confirmDeleteTask(task)))
            case let .alert(.presented(.confirmDeleteCategory(category))):
                return .send(.delegate(.confirmDeleteCategory(category)))
            case .alert:
                return .none
                
            case let .path(.element(id: _, action: .taskDetail(.delegate(.deleteTask(task))))):
                state.path.removeAll(where: { $0.taskDetail?.task.id == task.id })
                return .send(.delegate(.confirmDeleteTask(task)))
            case .path(.element(id: _, action: .categoryDetail(.categoryDelegate(.deleteTask(let task))))):
                return .send(.delegate(.confirmDeleteTask(task)))
            case .path(.element(id: _, action: .categoryDetail(.categoryDelegate(.editTask(let task))))):
                return .send(.delegate(.showTaskDialog(task)))
            case .path(.element(id: _, action: .categoryDetail(.categoryDelegate(.unlockTask(let task))))):
                return .send(.delegate(.unlockTask(task)))
            case .path(.element(id: _, action: .categoryDetail(.categoryDelegate(.showTaskDetails(let task))))):
                return .send(.showTaskDetails(task))
            case .path(.element(id: _, action: .categoryDetail(.categoryDelegate(.deleteCategory(let category))))):
                state.path.removeAll(where: { $0.categoryDetail?.category.id == category.id })
                return .send(.delegate(.confirmDeleteCategory(category)))
                
            case .destination(.presented(.taskCreation(.delegate(.onCancelled)))):
                state.destination = nil
                return .none
            case .destination(.presented(.taskCreation(.delegate(.onSaved(let newTask, let shouldUpdate))))):
                state.destination = nil
                return .send(.delegate(.saveTask(newTask, shouldUpdate: shouldUpdate)))
            case .destination(.presented(.taskCreation(.delegate(.createCategory)))):
                state.destination = .categoryCreation(CreateCategoryFeature.State(category: nil))
                return .none
            case .destination(.presented(.categoryCreation(.delegate(.onCancelled)))):
                state.destination = nil
                return .none
            case .destination(.presented(.categoryCreation(.delegate(.onSaved(let newCategory, let shouldUpdate))))):
                state.destination = nil
                return .send(.delegate(.saveCategory(newCategory, shouldUpdate: shouldUpdate)))
                
            case let .showTaskDetails(task):
                state.path.append(.taskDetail(TaskDetailFeature.State(task: task)))
                return .none
                
            case let .showTaskCreation(task, categories):
                guard state.destination == nil else { return .none }
                state.destination = .taskCreation(CreateTaskFeature.State(task: task, categories: categories))
                return .none
            case let .showCategoryCreation(category):
                guard state.destination == nil else { return .none }
                state.destination = .categoryCreation(CreateCategoryFeature.State(category: category))
                return .none
                
            case let .showCategoryDetails(category):
                state.path.append(.categoryDetail(CategoryDetailFeature.State(category: category)))
                return .none
                
            case let .authenticationError(error):
                state.alert = .authenticationFailed(error)
                return .none
                
            case let .deleteTaskConfirmation(task):
                state.alert = .deleteTaskAlert(task)
                return .none
                
            case let .deleteCategoryConfirmation(category):
                state.path.removeAll(where: { $0.categoryDetail?.category.id == category.id })
                state.alert = .deleteCategoryAlert(category)
                return .none
                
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

extension AlertState where Action == NavigationFeature.Action.Alert {
    static func deleteCategoryAlert(_ category: TaskCategory) -> Self {
        Self {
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
    }
    
    static func deleteTaskAlert(_ task: Task) -> Self {
        AlertState {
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
    }
    
    static func authenticationFailed(_ error: HomeError) -> Self {
        AlertState {
            TextState("Authentication failed")
        } actions: {
            ButtonState(role: .cancel) {
                TextState("Ok")
            }
        } message: {
            TextState(error.title)
        }
    }
}
