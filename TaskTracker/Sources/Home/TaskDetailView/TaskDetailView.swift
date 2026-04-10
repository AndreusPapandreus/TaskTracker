//
//  SwiftUIView.swift
//  TaskTracker
//
//  Created by Andrii Sachok on 11.03.2026.
//

import SwiftUI
import ComposableArchitecture
import Domain

struct TaskDetailView: View {
    @Bindable var store: StoreOf<TaskDetailFeature>
    @State private var audioPlayerManager = AudioPlayerManager()
    
    var body: some View {
        List {
            Section {
                if let description = store.task.description, !description.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Description")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(description)
                            .font(.body)
                    }
                    .padding(.vertical, 4)
                }
                
                if let category = store.task.category {
                    LabeledContent("Category") {
                        HStack {
                            Text(category.name)
                            Circle()
                                .fill(Color(hex: category.colorHex, fallback: .blue))
                                .frame(width: 10, height: 10)
                        }
                    }
                }
            } header: {
                Text("Information")
            }
            
            if !(store.task.mediaData?.items ?? []).isEmpty {
                Section {
                    if let imagesData = store.task.mediaData?.items.filter({ $0.type == .image }), !imagesData.isEmpty {
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                            ForEach(imagesData) { imageItem in
                                if let uiImage = UIImage(contentsOfFile: localItemURL(from: imageItem.localFileName ?? "").path) {
                                    Image(uiImage: uiImage)
                                        .resizable()
                                        .aspectRatio(1, contentMode: .fill)
                                } else if let remoteURL = imageItem.remoteURL {
                                    AsyncImage(url: remoteURL) { phase in
                                        switch phase {
                                        case .success(let image):
                                            image
                                                .resizable()
                                                .aspectRatio(1, contentMode: .fill)
                                            
                                        case .failure(_):
                                            Color.red.opacity(0.2)
                                            
                                        case .empty:
                                            ProgressView()
                                            
                                        @unknown default:
                                            EmptyView()
                                        }
                                    }
                                    .clipped()
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                                }
                            }
                        }
                    }
                    
                    if let audioData = store.task.mediaData?.items.filter({ $0.type == .audio }), !audioData.isEmpty {
                        VStack(spacing: 8) {
                            ForEach(audioData) { audio in
                                HStack {
                                    Button {
                                        audioPlayerManager.togglePlay(audio)
                                    } label: {
                                        Image(systemName: audioPlayerManager.currentAudioID == audio.id && audioPlayerManager.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                                            .font(.title2)
                                    }
                                    .buttonStyle(.plain)
                                    
                                    VStack(alignment: .leading) {
                                        Text(audioPlayerManager.url(for: audio)?.lastPathComponent ?? "unknown")
                                            .font(.subheadline)
                                            .lineLimit(1)
                                        
                                        Text(formatDuration(audioPlayerManager.duration))
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                        
                                        if audioPlayerManager.currentAudioID == audio.id {
                                            Slider(
                                                value: Binding(
                                                    get: { audioPlayerManager.currentTime },
                                                    set: { audioPlayerManager.seek(to: $0) }
                                                ),
                                                in: 0...(audioPlayerManager.duration)
                                            )
                                        }
                                    }
                                    
                                    Spacer()
                                }
                                .padding(10)
                                .background(
                                    RoundedRectangle(cornerRadius: 10)
                                        .fill(Color.gray.opacity(0.1))
                                )
                            }
                        }
                    }
                } header: {
                    Text("Media")
                }
            }
                        
            Section {
                LabeledContent("Deadline") {
                    if let deadline = store.task.deadline {
                        Text(deadline.formatted(.dateTime.day().month().year().hour().minute()))
                            .foregroundStyle(.primary)
                    } else {
                        Text("No deadline")
                            .foregroundStyle(.tertiary)
                    }
                }
                
                LabeledContent("Created") {
                    if let createdAt = store.task.createdAt {
                        Text(createdAt, style: .date)
                            .foregroundStyle(.secondary)
                    }
                }
            } header: {
                Text("Dates")
            }
            
            Section {
                Button(role: .destructive) {
                    store.send(.deleteTask)
                } label: {
                    Label("Delete Task", systemImage: "trash")
                }
            }
            .disabled(store.task.createdAt == nil)
        }
        .alert($store.scope(state: \.destination?.alert, action: \.destination.alert))
        .navigationTitle(store.task.title)
        .navigationBarTitleDisplayMode(.large)
    }
    
    private func formatDuration(_ duration: TimeInterval) -> String {
        let minutes = Int(duration) / 60
        let seconds = Int(duration) % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
    
    private func localItemURL(from fileName: String) -> URL {
        FileManager.default
            .urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("media", isDirectory: true)
            .appendingPathComponent(fileName)
    }
}

#Preview {
    TaskDetailView(store: Store(initialState: TaskDetailFeature.State(task: Task.mock()), reducer: {
        TaskDetailFeature()
    }))
}
