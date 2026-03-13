//
//  TaskTrackerApp.swift
//  TaskTracker
//
//  Created by Andrii Sachok on 06.03.2026.
//

import SwiftUI
import Root
import ComposableArchitecture

@main
struct TaskTrackerApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    
    var body: some Scene {
        WindowGroup {
            RootView(store: self.appDelegate.store)
        }
    }
}
