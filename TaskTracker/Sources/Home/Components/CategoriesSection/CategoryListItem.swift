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
    var category: TaskCategory
    
    var body: some View {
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
                }
                
                Spacer()
                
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

#Preview {
    CategoryListItem(showDetails: {}, onEdit: {}, onDelete: {}, category: TaskCategory.mock())
}
