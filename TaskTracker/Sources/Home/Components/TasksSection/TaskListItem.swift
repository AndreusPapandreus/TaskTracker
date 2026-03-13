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

struct TaskListItem: View {
    var showDetails: () -> Void
    var onEdit: () -> Void
    var onDelete: () -> Void
    var task: Task
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top) {
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    Text(task.title)
                        .font(.headline)
                        .foregroundStyle(.primary)
                        .layoutPriority(1)
                    
                    if let description = task.description, !description.isEmpty {
                        Text(description)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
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
            
            HStack(alignment: .bottom) {
                Group {
                    if let deadline = task.deadline {
                        Label(deadline.formatted(.dateTime.day().month().year().hour().minute()), systemImage: "calendar")
                            .font(.caption)
                            .foregroundStyle(.red)
                    } else {
                        Text("No deadline")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                }
                .padding(8)
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                
                Spacer()
                
                Text("Created: \(task.createdAt.formatted(.dateTime.day().month().year()))")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(.secondary.opacity(0.2))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .strokeBorder(
                            Color(hex: task.category?.colorHex, fallback: .secondary.opacity(0.3)),
                            lineWidth: 4
                        )
                )
        )
        .contentShape(.rect)
        .onTapGesture {
            showDetails()
        }
    }
}

#Preview {
    TaskListItem(showDetails: {}, onEdit: {}, onDelete: {}, task: Task.mock())
}
