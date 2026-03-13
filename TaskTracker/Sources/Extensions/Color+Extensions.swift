//
//  File.swift
//  TaskTracker
//
//  Created by Andrii Sachok on 10.03.2026.
//

import SwiftUI

public extension Color {
    init(hex: String?, fallback: Color = .gray) {
        guard let hex = hex?
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .uppercased()
        else {
            self = fallback
            return
        }

        let cleanedHex = hex.hasPrefix("#") ? String(hex.dropFirst()) : hex

        var value: UInt64 = 0
        guard Scanner(string: cleanedHex).scanHexInt64(&value) else {
            self = fallback
            return
        }

        let r, g, b, a: Double

        switch cleanedHex.count {

        case 6:
            r = Double((value & 0xFF0000) >> 16) / 255
            g = Double((value & 0x00FF00) >> 8) / 255
            b = Double(value & 0x0000FF) / 255
            a = 1

        case 8:
            r = Double((value & 0xFF000000) >> 24) / 255
            g = Double((value & 0x00FF0000) >> 16) / 255
            b = Double((value & 0x0000FF00) >> 8) / 255
            a = Double(value & 0x000000FF) / 255

        default:
            self = fallback
            return
        }

        self.init(.sRGB, red: r, green: g, blue: b, opacity: a)
    }
    
    func toHex() -> String? {
        let resolved = self.resolve(in: .init())
        
        let r = resolved.red
        let g = resolved.green
        let b = resolved.blue
        let a = resolved.opacity
        
        return String(
            format: "#%02X%02X%02X%02X",
            Int(r * 255),
            Int(g * 255),
            Int(b * 255),
            Int(a * 255)
        )
    }
}
