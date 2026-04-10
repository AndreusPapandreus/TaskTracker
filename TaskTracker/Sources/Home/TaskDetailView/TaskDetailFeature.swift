//
//  File.swift
//  TaskTracker
//
//  Created by Andrii Sachok on 01.04.2026.
//

import Foundation
import ComposableArchitecture
import Domain

@Reducer
public struct TaskDetailFeature: Sendable {
    public init() {}
    @ObservableState
    public struct State: Equatable {
        public init(task: Task) {
            self.task = task
        }
        let task: Task
        @Presents var destination: Destination.State?
    }
    public enum Action: Equatable {
        case destination(PresentationAction<Destination.Action>)
        case deleteTask
        case delegate(Delegate)
        
        public enum Delegate: Equatable {
            case deleteTask(task: Task)
            case editTask(task: Task)
        }
    }
    
    public var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case .deleteTask:
                state.destination = .alert(.deleteConfirmation)
                return .none
            case .destination(.presented(.alert(.confirmDelete))):
                state.destination = nil
                return .run { [task = state.task] send in
                    await send(.delegate(.deleteTask(task: task)))
                }
            case .destination: return .none
            default: return .none
            }
        }
        .ifLet(\.$destination, action: \.destination)
    }
}

extension TaskDetailFeature {
    @Reducer(state: .equatable, action: .equatable)
    public enum Destination {
        case alert(AlertState<AlertAction>)
        public enum AlertAction: Sendable {
            case confirmDelete
        }
    }
}

extension AlertState where Action == TaskDetailFeature.Destination.AlertAction {
    static let deleteConfirmation = Self {
        TextState("Delete Task")
    } actions: {
        ButtonState(role: .destructive, action: .confirmDelete) { TextState("Delete") }
        ButtonState(role: .cancel) { TextState("Cancel") }
    }
}
