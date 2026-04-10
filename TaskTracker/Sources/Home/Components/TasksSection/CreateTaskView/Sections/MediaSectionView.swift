//
//  SwiftUIView.swift
//  TaskTracker
//
//  Created by Andrii Sachok on 25.03.2026.
//

import SwiftUI
import PhotosUI
import Domain
import AVFoundation

struct MediaSectionView: View {
    @Binding var mediaItems: [MediaItem]
    
    var imagess: [MediaItem] {
        mediaItems.filter({ $0.type == .image })
    }
    
    var audios: [MediaItem] {
        mediaItems.filter({ $0.type == .audio })
    }
    
    @State private var selectedItems: [PhotosPickerItem] = []
    
    @State private var audioRecorderManager = AudioRecorderManager()
    @State private var audioPlayerManager = AudioPlayerManager()
    
    private let maxCount = 5
    private let maxAudioCount = 3
    private let columns = [GridItem(.flexible()), GridItem(.flexible())]
    
    var body: some View {
        Section("Media") {
            imagesView
            audioView
        }
    }
    
    private var imagesView: some View {
        VStack(spacing: 12) {
            if !imagess.isEmpty {
                LazyVGrid(columns: columns, spacing: 8) {
                    ForEach(imagess) { image in
                        ZStack(alignment: .topTrailing) {
                            if let uiImage = UIImage(contentsOfFile: localItemURL(from: image.localFileName ?? "").path) {
                                Image(uiImage: uiImage)
                                    .resizable()
                                    .aspectRatio(1, contentMode: .fill)
                            } else if let remoteURL = image.remoteURL {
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
                            
                            Button {
                                removeImage(image: image)
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundStyle(.white, .black.opacity(0.7))
                            }
                            .offset(x: 4, y: -4)
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            
            if imagess.count < maxCount {
                PhotosPicker(
                    selection: $selectedItems,
                    maxSelectionCount: maxCount - imagess.count,
                    matching: .images
                ) {
                    Label("Add Photos", systemImage: "photo.on.rectangle")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }
        }
        .task(id: selectedItems) {
            await loadImages()
        }
        .listRowSeparator(.hidden)
    }
    
    private var audioView: some View {
        VStack(spacing: 12) {
            if !audios.isEmpty {
                VStack(spacing: 8) {
                    ForEach(audios) { audio in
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
                                
                                Text(formatDuration(audioPlayerManager.currentAudioID == audio.id
                                                    ? audioPlayerManager.currentTime
                                                    : audioPlayerManager.duration))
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
                            
                            Button {
                                removeAudio(audio)
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundStyle(.white, .black.opacity(0.7))
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(10)
                        .background(
                            RoundedRectangle(cornerRadius: 10)
                                .fill(Color.gray.opacity(0.1))
                        )
                    }
                }
            }
            
            if audios.count < maxAudioCount {
                Button {
                    audioRecorderManager.toggleRecording(completion: { newAudio in
                        mediaItems.append(newAudio)
                    })
                } label: {
                    Label(
                        audioRecorderManager.isRecording ? "Stop Recording" : "Record Audio",
                        systemImage: audioRecorderManager.isRecording ? "stop.circle" : "mic.circle"
                    )
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }
        }
    }
}

extension MediaSectionView {
    private func localItemURL(from fileName: String) -> URL {
        FileManager.default
            .urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("media", isDirectory: true)
            .appendingPathComponent(fileName)
    }
    
    private func loadImages() async {
        for item in selectedItems {
            guard imagess.count < maxCount else { break }
            
            if let data = try? await item.loadTransferable(type: Data.self),
               let uiImage = UIImage(data: data),
               let url = saveImageToDisk(data: data) {
                await MainActor.run {
                    mediaItems.append(MediaItem(localFileName: url.lastPathComponent, type: .image))
                }
            }
        }
        
        selectedItems = []
    }
    
    private func saveImageToDisk(data: Data) -> URL? {
        let filename = UUID().uuidString + ".jpg"
        let url = localItemURL(from: filename)
        
        do {
            try data.write(to: url)
            return url
        } catch {
            print("Save error:", error)
            return nil
        }
    }
    
    private func removeImage(image: MediaItem) {
        mediaItems.removeAll(where: { $0 == image })
    }
    
    private func removeAudio(_ audio: MediaItem) {
        if audioPlayerManager.currentAudioID == audio.id {
            audioPlayerManager.stop()
        }
        mediaItems.removeAll(where: { $0 == audio })
    }
    
    private func formatDuration(_ duration: TimeInterval) -> String {
        let minutes = Int(duration) / 60
        let seconds = Int(duration) % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
}
