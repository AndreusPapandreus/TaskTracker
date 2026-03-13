//
//  File.swift
//  TaskTracker
//
//  Created by Andrii Sachok on 11.03.2026.
//

import SwiftUI

public extension Binding {
    func withDefault<T: Sendable>(_ defaultValue: T) -> Binding<T> where Value == T? {
        Binding<T>(
            get: { wrappedValue ?? defaultValue },
            set: { wrappedValue = $0 }
        )
    }
}
