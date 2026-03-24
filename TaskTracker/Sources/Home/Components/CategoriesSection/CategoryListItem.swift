//
//  SwiftUIView.swift
//  TaskTracker
//
//  Created by Andrii Sachok on 10.03.2026.
//

import SwiftUI
import Domain
import Extensions
import ComposableArchitecture

struct CategoryListItem: View {
    var showDetails: () -> Void
    var onEdit: () -> Void
    var onDelete: () -> Void
    var unlock: () -> Void
    var category: TaskCategory
    var isUnlocked: Bool
    
    var body: some View {
        if category.isProtected && !isUnlocked {
            lockedCategoryView
        } else {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading) {
                        Text(category.name)
                            .font(.headline)
                            .foregroundStyle(.primary)
                            .padding(.bottom, 8)
                        
                        Text(category.description)
                            .font(.subheadline)
                            .foregroundStyle(.primary)
                            .lineLimit(1...3)
                        
                        if category.isProtected && isUnlocked {
                            Image(systemName: "lock.open")
                                .font(.headline)
                                .foregroundStyle(.blue)
                                .padding(8)
                                .background(Color.white)
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                        }
                    }
                    
                    Spacer()
                    
                    Group {
                        Menu {
                            Button {
                                onEdit()
                            } label: {
                                Label("Edit", systemImage: "pencil")
                            }

                            Button(role: .destructive) {
                                onDelete()
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        } label: {
                            Image(systemName: "ellipsis.circle")
                                .foregroundStyle(.blue)
                                .font(.subheadline)
                                .padding(8)
                                .background(Color.white)
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                        }
                        .buttonStyle(.plain)
                        .tint(.blue)
                    }
                    .onTapGesture {}
                }
            }
            .padding()
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(hex: category.colorHex, fallback: .secondary.opacity(0.1)))
            )
            .contentShape(.rect)
            .onTapGesture {
                showDetails()
            }
        }
    }
    
    private var lockedCategoryView: some View {
        HStack(spacing: 12) {
            Image(systemName: "lock.fill")
                .font(.system(size: 32))
                .foregroundStyle(.secondary)
            
            VStack(spacing: 4) {
                Text(category.name)
                    .font(.headline)
                
                Text("Use FaceID to view")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            
            Spacer()
            
            Button("Unlock") {
                unlock()
            }
            .buttonStyle(.bordered)
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

#Preview {
    CategoryListItem(showDetails: {}, onEdit: {}, onDelete: {}, unlock: {}, category: TaskCategory.mock(), isUnlocked: false)
}
