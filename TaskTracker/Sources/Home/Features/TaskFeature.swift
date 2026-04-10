//
//  File.swift
//  TaskTracker
//
//  Created by Andrii Sachok on 08.03.2026.
//

import SwiftUI
import ComposableArchitecture
import Domain

@Reducer
public struct TaskFeature: Sendable {
    public init() {}
    
    @ObservableState
    public struct State: Equatable {
        public init() {}
        var loadingState = LoadingState()
        var tasks: [Task] = [] {
            didSet {
                $allTasks.withLock { allTasks in
                    allTasks = tasks
                }
            }
        }
        @Shared(.inMemory("all_tasks")) var allTasks: [Task] = []
        @Shared(.inMemory("unlocked_tasks")) var unlockedTasks: Set<UUID> = []
    }
    
    public enum Action: Equatable {
        case loadTasks(Bool)
        case tasksResponse(Result<([Task]), HomeError>)
        case showTaskDialog(_ task: Task?)
        case unlockTask(_ task: Task)
        case taskUnlocked(_ task: Task)
        case confirmedDelete(_ task: Task)
        case validateTask(Task)
        case taskSaved
        case saveTaskFailed(HomeError)
        case deleteTaskResponse(Result<String, HomeError>, removedTask: Task, index: Int)
        case updateTask(_ task: Task)
        case saveTask(_ newTask: Task)
        
        case delegate(Delegate)
        
        public enum Delegate: Equatable {
            case showTaskDialog(Task?)
            case deleteTaskResponse(Result<String, HomeError>, removedTask: Task, index: Int)
            case saveTaskFailed(HomeError)
            case authenticationFailed(_ error: HomeError)
        }
    }
    
    @Dependency(\.taskClient) var taskClient
    
    public var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case let .loadTasks(isFromSync):
                state.loadingState.isLoading = !isFromSync
                return .run { send in
                    do {
                        let tasks = try await taskClient.fetchTasks()
                        await send(.tasksResponse(.success(tasks)), animation: .default)
                    } catch {
                        await send(.tasksResponse(.failure(HomeError(title: error.localizedDescription))), animation: .default)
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
                state.loadingState.isLoading = false
                return .none
                
            case .showTaskDialog(let task):
                return .send(.delegate(.showTaskDialog(task)))
                
            case .confirmedDelete(let task):
                guard let index = state.tasks.firstIndex(where: { $0.id == task.id }) else {
                    return .none
                }
                let removedTask = state.tasks.remove(at: index)

                return .run { send in
                    do {
                        try await taskClient.deleteTask(with: task.id)
                        await send(.loadTasks(false))
                    } catch {
                        await send(.deleteTaskResponse(.failure(HomeError(title: error.localizedDescription)), removedTask: removedTask, index: index))
                    }
                }
                
            case let .deleteTaskResponse(.failure(error), task, index):
                state.tasks.insert(task, at: index)
                return .send(.delegate(.deleteTaskResponse(.failure(error), removedTask: task, index: index)))
                
            case .taskSaved:
                return .run { send in
                    await send(.loadTasks(false), animation: .default)
                }
            case .saveTaskFailed(let error):
                return .send(.delegate(.saveTaskFailed(error)))
                
            case .unlockTask(let task):
                return .run { send in
                    do {
                        let decryptedTask = try await taskClient.decryptTask(task: task)
                        await send(.taskUnlocked(decryptedTask))
                    } catch {
                        await send(.delegate(.authenticationFailed(HomeError(title: error.localizedDescription))))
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
                
            case let .updateTask(task):
                let submissionTask = task.preparedForSubmission()
                state.$unlockedTasks.withLock { tasks in
                    tasks.remove(submissionTask.id)
                }
                return .run { [submissionTask] send in
                    do {
                        try await taskClient.updateTask(submissionTask)
                        await send(.taskSaved)
                    } catch {
                        await send(.saveTaskFailed(HomeError(title: error.localizedDescription)))
                    }
                }
                            
            case let .saveTask(newTask):
                let submissionTask = newTask.preparedForSubmission()
                state.$unlockedTasks.withLock { tasks in
                    tasks.remove(submissionTask.id)
                }
                return .run { [submissionTask] send in
                    do {
                        try await taskClient.saveTask(submissionTask)
                        await send(.taskSaved)
                    } catch {
                        await send(.saveTaskFailed(HomeError(title: error.localizedDescription)))
                    }
                }
                
            default: return .none
            }
        }
    }
}
