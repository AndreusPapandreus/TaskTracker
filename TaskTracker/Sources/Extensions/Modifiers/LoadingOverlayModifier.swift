//
//  SwiftUIView.swift
//  TaskTracker
//
//  Created by Andrii Sachok on 25.03.2026.
//

import SwiftUI

struct LoadingOverlayModifier: ViewModifier {
    let isLoading: Bool
    
    func body(content: Content) -> some View {
        ZStack {
            content
            
            if isLoading {
                ZStack {
                    RadialGradient(
                        gradient: Gradient(colors: [Color.black.opacity(0.1), Color.black.opacity(0.5)]),
                        center: .center,
                        startRadius: 100,
                        endRadius: 500
                    )
                    .ignoresSafeArea()
                    
                    ProgressView()
                        .padding(24)
                        .background(
                            RoundedRectangle(cornerRadius: 16)
                                .fill(.ultraThinMaterial)
                        )
                }
                .transition(.opacity)
            }
        }
        .animation(.easeInOut, value: isLoading)
    }
}

