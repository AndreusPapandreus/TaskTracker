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
final class AudioRecorderManager {
    var isRecording = false
    var recorder: AVAudioRecorder?
    
    func toggleRecording(completion: (MediaItem) -> Void) {
        isRecording ? stopRecording(completion: completion) : startRecording()
    }

    private func startRecording() {
        let filename = UUID().uuidString + ".m4a"
        let documents = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let mediaFolder = documents.appendingPathComponent("media", isDirectory: true)
        if !FileManager.default.fileExists(atPath: mediaFolder.path) {
            try? FileManager.default.createDirectory(at: mediaFolder, withIntermediateDirectories: true)
        }
        
        guard FileManager.default.fileExists(atPath: mediaFolder.path) else {
            print("Coundn't create media folder")
            return
        }
        
        let url = mediaFolder.appendingPathComponent(filename)
        
        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 12000,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
        ]
        
        do {
            let session = AVAudioSession.sharedInstance()
            try? session.setCategory(.playAndRecord, mode: .default)
            try? session.setActive(true)
            recorder = try AVAudioRecorder(url: url, settings: settings)
            recorder?.record()
            isRecording = true
        } catch {
            print("Recording failed:", error)
        }
    }
    
    private func stopRecording(completion: (MediaItem) -> Void) {
        recorder?.stop()
        isRecording = false
        
        guard let url = recorder?.url else { return }
        let audio = MediaItem(localFileName: url.lastPathComponent, type: .audio)
        completion(audio)
        recorder = nil
    }
}
