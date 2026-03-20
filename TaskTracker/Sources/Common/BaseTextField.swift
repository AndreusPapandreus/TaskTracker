//
//  File.swift
//  TaskTracker
//
//  Created by Andrii Sachok on 17.03.2026.
//

import SwiftUI

public struct BaseTextField: View {
    let titleKey: LocalizedStringKey
    @Binding var text: String
    
    public init(titleKey: LocalizedStringKey, text: Binding<String>) {
        self.titleKey = titleKey
        self._text = text
    }
    
    public var body: some View {
        Group {
            TextField(titleKey, text: $text)
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color(.systemGray6))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(Color.gray.opacity(0.3), lineWidth: 1)
                )
                .font(.system(size: 16, weight: .medium))
        }
    }
}

#Preview {
    BaseTextField(titleKey: "EMAIL", text: .constant(""))
}
