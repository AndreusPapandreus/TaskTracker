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
    var unlock: () -> Void
    var task: Task
    var isUnlocked: Bool
    
    var body: some View {
        if task.isProtected && !isUnlocked {
            lockedTaskView
        } else {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading) {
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
                        
                        if task.isProtected && isUnlocked {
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
                        .disabled(task.createdAt == nil)
                    }
                    .onTapGesture {}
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
                                .foregroundStyle(.gray)
                        }
                    }
                    .padding(8)
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    
                    Spacer()
                    
                    if let createdAt = task.createdAt {
                        Text("Created: \(createdAt.formatted(.dateTime.day().month().year()))")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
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
    
    private var lockedTaskView: some View {
        HStack(spacing: 12) {
            Image(systemName: "lock.fill")
                .font(.system(size: 32))
                .foregroundStyle(.secondary)
            
            VStack(spacing: 4) {
                Text(task.title)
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
    TaskListItem(showDetails: {}, onEdit: {}, onDelete: {}, unlock: {}, task: Task.mock(), isUnlocked: false)
}
