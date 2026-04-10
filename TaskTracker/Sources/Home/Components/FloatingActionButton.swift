//
//  SwiftUIView.swift
//  TaskTracker
//
//  Created by Andrii Sachok on 12.03.2026.
//

import SwiftUI
import ComposableArchitecture

struct FloatingActionButton: View {
    let store: StoreOf<HomeFeature>
    @Binding var isExpanded: Bool
    
    var body: some View {
        VStack(spacing: 16) {
            if isExpanded {
                Button {
                    store.send(.category(.showCategoryDialog(nil)))
                    isExpanded = false
                } label: {
                    Label("Category", systemImage: "folder.badge.plus")
                        .padding(12)
                        .background(.thickMaterial)
                        .clipShape(Capsule())
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
                
                Button {
                    store.send(.task(.showTaskDialog(nil)))
                    isExpanded = false
                } label: {
                    Label("Task", systemImage: "checklist")
                        .padding(12)
                        .background(.thickMaterial)
                        .clipShape(Capsule())
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
            
            Button {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                    isExpanded.toggle()
                }
            } label: {
                Image(systemName: "plus.circle.fill")
                    .resizable()
                    .frame(width: 56, height: 56)
                    .rotationEffect(.degrees(isExpanded ? 45 : 0))
            }
        }
        .padding()
    }
}
