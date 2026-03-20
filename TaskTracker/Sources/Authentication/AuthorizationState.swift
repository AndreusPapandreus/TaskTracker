//
//  AuthState.swift
//  Skillup
//
//  Created by Andrii Sachok on 20.02.2026.
//

import Foundation
import Domain

public enum AuthorizationState: Hashable, Sendable {
    case authorized(user: User)
    case unauthorized
    case needsBiometricConfirmation(user: User)
}
