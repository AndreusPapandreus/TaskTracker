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
            if store.loadingState.categories {
                ProgressView()
            } else if store.categories.isEmpty {
                VStack {
                    Text("You don’t have any categories, just add a new one")
                        .foregroundStyle(.gray)
                        .fontDesign(.monospaced)
                        .multilineTextAlignment(.center)
                }
            } else {
                ForEach(store.categories) { category in
                    CategoryListItem(
                        showDetails: { store.send(.showCategoryDetails(category)) },
                        onEdit: { store.send(.showCategoryDialog(category)) },
                        onDelete: { store.send(.deleteCategory(category)) }, unlock: { store.send(.unlockCategory(category)) },
                        category: category, isUnlocked: store.unlockedCategories.contains(category.id)
                    )
                }
                .animation(.default, value: store.categories)
                .listRowSeparator(.hidden)
            }
        }
    }
}

