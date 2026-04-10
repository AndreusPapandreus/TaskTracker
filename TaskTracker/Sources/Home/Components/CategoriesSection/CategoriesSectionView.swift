//
//  SwiftUIView.swift
//  TaskTracker
//
//  Created by Andrii Sachok on 10.03.2026.
//

import SwiftUI
import ComposableArchitecture

struct CategoriesSectionView: View {
    let store: StoreOf<HomeFeature>
    
    var body: some View {
        Section("Categories") {
            if store.categoriesState.loadingState.isLoading {
                ProgressView()
            } else if store.categoriesState.categories.isEmpty {
                VStack {
                    Text("You don’t have any categories, just add a new one")
                        .foregroundStyle(.gray)
                        .fontDesign(.monospaced)
                        .multilineTextAlignment(.center)
                }
            } else {
                ForEach(store.categoriesState.categories, id: \.id) { category in
                    CategoryListItem(
                        showDetails: { store.send(.navigation(.showCategoryDetails(category))) },
                        onEdit: { store.send(.category(.showCategoryDialog(category))) },
                        onDelete: { store.send(.navigation(.deleteCategoryConfirmation(category))) },
                        unlock: { store.send(.category(.unlockCategory(category))) },
                        category: category, isUnlocked: store.categoriesState.unlockedCategories.contains(category.id)
                    )
                }
                .listRowSeparator(.hidden)
            }
        }
    }
}

