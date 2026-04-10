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
public struct CategoryDetailFeature : Sendable {
    public init() {}
    @ObservableState
    public struct State: Equatable {
        public init(category: TaskCategory) {
            self.category = category
        }
        let category: TaskCategory
        @Shared(.inMemory("all_tasks")) var allTasks: [Task] = []
        @Shared(.inMemory("unlocked_tasks")) var unlockedTasks: Set<UUID> = []
        var tasks: [Task] {
            return allTasks.filter({$0.category?.id == category.id})
        }
        @Presents var destination: Destination.State?
    }
    public enum Action: Equatable {
        case destination(PresentationAction<Destination.Action>)
        case deleteCategory
        case categoryDelegate(Delegate)
        
        public enum Delegate: Equatable {
            case deleteCategory(category: TaskCategory)
            case deleteTask(task: Task)
            case editTask(task: Task)
            case unlockTask(task: Task)
            case showTaskDetails(task: Task)
        }
    }
    
    public var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case .deleteCategory:
                state.destination = .alert(.deleteConfirmation)
                return .none
            case .destination(.presented(.alert(.confirmDelete))):
                state.destination = nil
                return .run { [category = state.category] send in
                    await send(.categoryDelegate(.deleteCategory(category: category)))
                }
            case .destination: return .none
            default: return .none
            }
        }
        .ifLet(\.$destination, action: \.destination)
    }
}

extension CategoryDetailFeature {
    @Reducer(state: .equatable, action: .equatable)
    public enum Destination {
        case alert(AlertState<AlertAction>)
        public enum AlertAction: Sendable {
            case confirmDelete
        }
    }
}

extension AlertState where Action == CategoryDetailFeature.Destination.AlertAction {
    static let deleteConfirmation = Self {
        TextState("Delete Category")
    } actions: {
        ButtonState(role: .destructive, action: .confirmDelete) { TextState("Delete") }
        ButtonState(role: .cancel) { TextState("Cancel") }
    }
}
