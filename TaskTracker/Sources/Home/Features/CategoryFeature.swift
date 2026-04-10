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
public struct CategoryFeature: Sendable {
    public init() {}
    
    @ObservableState
    public struct State: Equatable {
        public init() {}
        var categories: [TaskCategory] = []
        @Shared(.inMemory("unlocked_categories")) var unlockedCategories: Set<UUID> = []
        var loadingState = LoadingState()
    }
    
    public enum Action: Equatable {
        case loadCategories(Bool)
        case categoriesResponse(Result<([TaskCategory]), HomeError>)
        case showCategoryDialog(_ category: TaskCategory?)
        case unlockCategory(_ category: TaskCategory)
        case categoryUnlocked(_ category: TaskCategory)
        case authenticationFailed(_ error: HomeError)
        case confirmedDelete(_ category: TaskCategory)
        case showCategoryDetails(_ category: TaskCategory)
        case validateCategory(TaskCategory)
        case categorySaved
        case saveCategoryFailed(HomeError)
        case deleteCategoryResponse(Result<String, HomeError>, removedCategory: TaskCategory, index: Int)
        case saveCategory(_ category: TaskCategory)
        case updateCategory(_ category: TaskCategory)
        
        case delegate(Delegate)
        
        public enum Delegate: Equatable {
            case showCategoryDialog(TaskCategory?)
            case deleteCategoryResponse(Result<String, HomeError>, removedCategory: TaskCategory, index: Int)
            case saveCategoryFailed(HomeError)
            case authenticationFailed(_ error: HomeError)
            case unlockTasksFromCategory(_ category: TaskCategory)
        }
    }
    
    @Dependency(\.taskClient) var taskClient
    
    public var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case let .loadCategories(isFromSync):
                state.loadingState.isLoading = !isFromSync
                return .run { send in
                    do {
                        let categories = try await taskClient.fetchCategories()
                        await send(.categoriesResponse(.success(categories)), animation: .default)
                    } catch {
                        await send(.categoriesResponse(.failure(HomeError(title: error.localizedDescription))), animation: .default)
                    }
                }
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
                state.loadingState.isLoading = false
                return .none
                
            case .showCategoryDialog(let category):
                return .send(.delegate(.showCategoryDialog(category)))
                
            case .confirmedDelete(let category):
                guard let index = state.categories.firstIndex(where: { $0.id == category.id }) else {
                    return .none
                }
                let removedCategory = state.categories.remove(at: index)
                return .run { send in
                    let result: Result<String, HomeError>
                    
                    do {
                        try await taskClient.deleteCategory(id: category.id)
                        result = .success(("Ok"))
                    } catch {
                        result = .failure(HomeError(title: error.localizedDescription))
                    }
                    
                    await send(.deleteCategoryResponse(result, removedCategory: removedCategory, index: index))
                }
             
            case let .deleteCategoryResponse(result, category, index):
                if case .failure(_) = result {
                    state.categories.insert(category, at: index)
                }
                return .send(.delegate(.deleteCategoryResponse(result, removedCategory: category, index: index)))
            
            case .categorySaved:
                return .run { send in
                    await send(.loadCategories(false), animation: .default)
                }
            case .saveCategoryFailed(let error):
                return .send(.delegate(.saveCategoryFailed(error)))
                
            case .unlockCategory(let category):
                return .run { send in
                    await send(.categoryUnlocked(category))
                }
            case .categoryUnlocked(let category):
                state.$unlockedCategories.withLock { $0.insert(category.id)
                }
                return .send(.delegate(.unlockTasksFromCategory(category)))
                
            case let .saveCategory(newCategory):
                let preparedForSubmission = newCategory.preparedForSubmission()
                state.$unlockedCategories.withLock { categories in
                    categories.remove(preparedForSubmission.id)
                }
                return .run { [preparedForSubmission] send in
                    do {
                        try await taskClient.saveCategory(preparedForSubmission)
                        await send(.categorySaved)
                    } catch {
                        await send(.saveCategoryFailed(HomeError(title: error.localizedDescription)))
                    }
                }
                
            case let .updateCategory(category):
                let preparedForSubmission = category.preparedForSubmission()
                state.$unlockedCategories.withLock { categories in
                    categories.remove(preparedForSubmission.id)
                }
                return .run { [preparedForSubmission] send in
                    do {
                        try await taskClient.updateCategory(preparedForSubmission)
                        await send(.categorySaved)
                    } catch {
                        await send(.saveCategoryFailed(HomeError(title: error.localizedDescription)))
                    }
                }
                
            default: return .none
            }
        }
    }
}
