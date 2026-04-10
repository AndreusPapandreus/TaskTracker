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

struct LoadingState: Equatable {
    var isLoading = false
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
        var syncStatus: UISyncStatus = .finished
        var tasksState = TaskFeature.State()
        var categoriesState = CategoryFeature.State()
        var navigationState = NavigationFeature.State()
    }
    
    public enum Action: Equatable {
        case task(TaskFeature.Action)
        case category(CategoryFeature.Action)
        case navigation(NavigationFeature.Action)
        
        case onAppear
        case syncingChanged(UISyncStatus)
    }
    
    @Dependency(\.syncClient) var syncClient
    
    public var body: some ReducerOf<Self> {
        Scope(state: \.navigationState, action: \.navigation) {
            NavigationFeature()
        }
        Scope(state: \.tasksState, action: \.task) {
            TaskFeature()
        }
        Scope(state: \.categoriesState, action: \.category) {
            CategoryFeature()
        }
        
        Reduce { state, action in
            switch action {
            case .onAppear:
                guard !state.didLoad else { return .none }
                state.didLoad = true
                return .merge(
                    .run { send in
                        for await value in syncClient.isSyncingPublisher.values {
                            value ? print("__Syncing__") : print("__Synced__")
                            await send(.syncingChanged(value ? .started : .finished), animation: .easeInOut)
                        }
                    },
                    .run { send in
                        for await value in syncClient.allSyncedPublisher.values {
                            if value {
                                await send(.category(.loadCategories(true)))
                                await send(.task(.loadTasks(true)))
                            } else {
                                await send(.syncingChanged(.failed), animation: .easeInOut)
                            }
                        }
                    },
                    .merge ([.send(.category(.loadCategories(false))), .send(.task(.loadTasks(false)))])
                )
                
            case let .syncingChanged(newValue):
                state.syncStatus = newValue
                return .none
                
                // MARK: - Tasks actions
                
            case let .task(.delegate(.showTaskDialog(task))):
                return .send(.navigation(.showTaskCreation(task, state.categoriesState.categories)))
                
            case let .task(.delegate(.deleteTaskResponse(result, task, index))):
                if case .failure(let error) = result {
                    state.navigationState.alert = AlertState {
                        TextState("Delete task failed")
                    } actions: {
                        ButtonState(role: .cancel) {
                            TextState("Ok")
                        }
                    } message: {
                        TextState(error.title)
                    }
                }
                return .none
                
            case let .task(.delegate(.saveTaskFailed(error))) :
                state.navigationState.alert = AlertState {
                    TextState("Save task failed")
                } actions: {
                    ButtonState(role: .cancel) {
                        TextState("Ok")
                    }
                } message: {
                    TextState(error.title)
                }
                return .none
            case let .task(.delegate(.authenticationFailed(error))):
                return .send(.navigation(.authenticationError(error)))
                
                // MARK: - Categories actions
                
            case let .category(.delegate(.showCategoryDialog(category))):
                return .send(.navigation(.showCategoryCreation(category)))
            case let .category(.delegate(.deleteCategoryResponse(result,  removedCategory, index))):
                if case .failure(let error) = result {
                    state.navigationState.alert = AlertState {
                        TextState("Delete category failed")
                    } actions: {
                        ButtonState(role: .cancel) {
                            TextState("Ok")
                        }
                    } message: {
                        TextState(error.title)
                    }
                }
                return .send(.task(.loadTasks(false)))
            case let .category(.delegate(.saveCategoryFailed(error))):
                state.navigationState.alert = AlertState {
                    TextState("Save category failed")
                } actions: {
                    ButtonState(role: .cancel) {
                        TextState("Ok")
                    }
                } message: {
                    TextState(error.title)
                }
                return .none
            case let .category(.delegate(.authenticationFailed(error))):
                return .send(.navigation(.authenticationError(error)))
            case let .category(.delegate(.unlockTasksFromCategory(category))):
                let taskIdsToUnlock = state.tasksState.tasks.filter({$0.category?.id == category.id}).map({$0.id})
                state.tasksState.$unlockedTasks.withLock { tasks in
                    tasks.formUnion(taskIdsToUnlock)
                }
                return .none
                
                // MARK: - Navigation actions
                
            case let .navigation(.delegate(.confirmDeleteTask(task))):
                return .send(.task(.confirmedDelete(task)))
            case let .navigation(.delegate(.confirmDeleteCategory(category))):
                return .send(.category(.confirmedDelete(category)))
            case let .navigation(.delegate(.editTask(task))):
                return .send(.task(.showTaskDialog(task)))
            case let .navigation(.delegate(.unlockTask(task))):
                return .send(.task(.unlockTask(task)))
            case let .navigation(.delegate(.showTaskDialog(task))):
                return .send(.task(.showTaskDialog(task)))
            case let .navigation(.delegate(.saveTask(newTask, shouldUpdate))):
                return .run { send in
                    if shouldUpdate {
                        await send(.task(.updateTask(newTask)))
                    } else {
                        await send(.task(.saveTask(newTask)))
                    }
                }
            case let .navigation(.delegate(.saveCategory(newCategory, shouldUpdate))):
                return .run { send in
                    if shouldUpdate {
                        await send(.category(.updateCategory(newCategory)))
                    } else {
                        await send(.category(.saveCategory(newCategory)))
                    }
                }
                
            default: return .none
            }
        }
    }
}
