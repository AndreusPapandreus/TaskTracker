//
//  File.swift
//  TaskTracker
//
//  Created by Andrii Sachok on 20.03.2026.
//

import Foundation
import Combine
import Network
import ComposableArchitecture

@DependencyClient
public struct NetworkMonitorClient: @unchecked Sendable {
    private let monitor: NWPathMonitor
    private let queue: DispatchQueue
    private let subject: CurrentValueSubject<Bool, Never>
    
    public var isConnectedPublisher: AnyPublisher<Bool, Never> {
        subject.eraseToAnyPublisher()
    }
    public var isConnected: Bool {
        subject.value
    }
    
    private var isStarted: Bool = false
    
    private init() {
        self.monitor = NWPathMonitor()
        self.queue = DispatchQueue(label: "NetworkMonitor")
        self.subject = CurrentValueSubject<Bool, Never>(false)
        start()
    }
    
    public func start() {
        guard !isStarted else { return }
        monitor.pathUpdateHandler = { [weak subject] path in
            let connected = path.status == .satisfied
            Task { @MainActor in
                subject?.send(connected)
            }
        }
        monitor.start(queue: queue)
        print("Network monitoring started")
    }
    
    public func stop() {
        monitor.cancel()
    }
}

extension NetworkMonitorClient: DependencyKey {
    public static let liveValue = Self()
}

extension DependencyValues {
    public var networkMonitor: NetworkMonitorClient {
        get { self[NetworkMonitorClient.self] }
        set { self[NetworkMonitorClient.self] = newValue }
    }
}

extension CurrentValueSubject<Bool, Never>: @unchecked Sendable {}
