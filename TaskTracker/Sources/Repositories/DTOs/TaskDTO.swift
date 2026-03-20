//
//  File.swift
//  TaskTracker
//
//  Created by Andrii Sachok on 17.03.2026.
//

import Foundation
import Domain

public struct TaskDTO: Codable {
    let id: String
    var title: String
    var categoryId: String?
    var payload: Data
    var isProtected: Bool
    
    func toDomain(categories: [TaskCategory]) throws -> Task {
        let categoriesMap = Dictionary(
            uniqueKeysWithValues: categories.map { ($0.id.uuidString, $0) }
        )
        
        return try toDomain(categories: categoriesMap)
    }
    
    private func toDomain(categories: [String: TaskCategory]) throws -> Task {
        let id = UUID(uuidString: self.id) ?? UUID()
        let category = categoryId.flatMap { categories[$0] }
        
        if self.isProtected {
            return Task(
                id: id,
                title: self.title,
                description: nil,
                category: category,
                deadline: nil,
                createdAt: nil,
                isProtected: self.isProtected,
                timestamp: nil
            )
        } else {
            return try JSONDecoder().decode(Task.self, from: self.payload)
        }
    }
}
