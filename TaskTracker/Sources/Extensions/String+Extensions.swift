//
//  File.swift
//  TaskTracker
//
//  Created by Andrii Sachok on 18.03.2026.
//

import Foundation

public extension String {
    func base64Encoded() -> String? {
        return self.data(using: .utf8)?.base64EncodedString()
    }
}
