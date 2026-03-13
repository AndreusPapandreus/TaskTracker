//
//  File.swift
//  TaskTracker
//
//  Created by Andrii Sachok on 06.03.2026.
//

import SwiftUI
import ComposableArchitecture

final public class AppDelegate: NSObject, UIApplicationDelegate {
    
    public let store = Store(initialState: RootFeature.State(), reducer: {
        RootFeature()
    })
    
    public func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey : Any]? = nil) -> Bool {
        store.send(.didFinishLaunching)
        return true
    }
}
