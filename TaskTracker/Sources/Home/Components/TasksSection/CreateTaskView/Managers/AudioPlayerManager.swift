//
//  File.swift
//  TaskTracker
//
//  Created by Andrii Sachok on 25.03.2026.
//

import SwiftUI
import AVFoundation
import Domain

@Observable
final class AudioPlayerManager: NSObject, AVAudioPlayerDelegate, @unchecked Sendable {
    private let audioCacheManager = AudioCacheManager()
    var currentAudioID: UUID?
    var isPlaying = false
    var currentTime: TimeInterval = 0
    var duration: TimeInterval = 0
    
    private var player: AVAudioPlayer?
    private var timer: Timer?
    
    private func startTimer() {
        stopTimer()
        
        timer = Timer.scheduledTimer(withTimeInterval: 0.01, repeats: true) { [weak self] _ in
            guard let self else { return }
            
            if let audioPlayer = self.player {
                self.currentTime = audioPlayer.currentTime
            }
        }
    }
    
    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }
    
    func seek(to time: TimeInterval) {
        player?.currentTime = time
        currentTime = time
    }
    
    func url(for item: MediaItem) -> URL? {
        if let localName = item.localFileName {
            let documents = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            let mediaFolder = documents.appendingPathComponent("media", isDirectory: true)
            let fileURL = mediaFolder.appendingPathComponent(localName)
            return FileManager.default.fileExists(atPath: fileURL.path) ? fileURL : nil
        }
        return item.remoteURL
    }
    
    func togglePlay(_ item: MediaItem) {
        guard let url = url(for: item) else { return }
        
        if currentAudioID == item.id {
            if isPlaying {
                player?.pause()
                stopTimer()
                isPlaying = false
            } else {
                player?.play()
                startTimer()
                isPlaying = true
            }
            return
        }
        
        player?.stop()
        stopTimer()
        currentAudioID = item.id
        currentTime = 0
        
        if url.isFileURL {
            do {
                player = try AVAudioPlayer(contentsOf: url)
                player?.delegate = self
                player?.prepareToPlay()
                player?.play()
                
                duration = player?.duration ?? 1
                isPlaying = true
                startTimer()
            } catch {
                print("Local playback failed:", error)
                isPlaying = false
            }
        } else {
            _Concurrency.Task {
                do {
                    let localURL = try await audioCacheManager.getLocalURL(from: url)
                    player = try AVAudioPlayer(contentsOf: localURL)
                    player?.delegate = self
                    player?.prepareToPlay()
                    player?.play()
                    let asset = AVURLAsset(url: localURL)
                    asset.loadValuesAsynchronously(forKeys: ["duration"]) {
                        DispatchQueue.main.async {
                            let durationSeconds = CMTimeGetSeconds(asset.duration)
                            self.duration = durationSeconds.isFinite ? durationSeconds : 0
                            self.isPlaying = true
                            self.startTimer()
                        }
                    }
                } catch {
                    print("Download/play failed:", error)
                    isPlaying = false
                }
            }
        }
    }
    
    func stop() {
        player?.stop()
        isPlaying = false
        currentAudioID = nil
    }
    
    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        currentAudioID = nil
        isPlaying = false
        currentTime = 0
        stopTimer()
    }
}
