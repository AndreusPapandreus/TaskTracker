//
//  SwiftUIView.swift
//  TaskTracker
//
//  Created by Andrii Sachok on 17.03.2026.
//

import SwiftUI
import Common
import Extensions
import ComposableArchitecture

public struct SignUpView: View {
    @Bindable var store: StoreOf<AuthFeature>
    public init(store: StoreOf<AuthFeature>) {
        self.store = store
    }
    
    public var body: some View {
        VStack {
            Spacer()
            Text("Sign up")
                .font(.title)
                .accessibilityIdentifier("SignupView")
            
            VStack(alignment: .leading) {
                BaseTextField(titleKey: "Email", text: $store.email)
                    .textContentType(.emailAddress)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .accessibilityIdentifier("emailTextField")
                
                SecureTextField(titleKey: "Password", text: $store.pwd)
                    .textContentType(.password)
                    .accessibilityIdentifier("pwdTextField")
            }
            .padding()
            
            Button("Sign up") {
                store.send(.signup)
            }
            .disabled(!store.isFormValid)
            .buttonStyle(.borderedProminent)
            .accessibilityIdentifier("signupButton")
            
            Spacer()
            
            Button(action: {
                store.send(.switchToLoginTapped)
            }) {
                Text("Already have an account?")
            }
            .buttonStyle(.bordered)
            Spacer()
        }
        .hideKeyboardOnTap()
        .loadingOverlay(store.isLoading)
        .alert($store.scope(state: \.alert, action: \.alert))
    }
}

#Preview {
    SignUpView(store: Store(initialState: AuthFeature.State(), reducer: {
        AuthFeature()
    }))
}
