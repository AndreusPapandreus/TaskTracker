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

public struct LoginView: View {
    @Bindable var store: StoreOf<AuthFeature>
    public init(store: StoreOf<AuthFeature>) {
        self.store = store
    }
    
    public var body: some View {
        VStack {
            Spacer()
            Text("Login")
                .font(.title)
                .accessibilityIdentifier("LoginView")
            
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
            
            Button("Login") {
                store.send(.login)
            }
            .disabled(!store.isFormValid)
            .buttonStyle(.borderedProminent)
            .accessibilityIdentifier("signupButton")
            
            Spacer()
            
            Button(action: {
                store.send(.switchToSignupTapped)
            }) {
                Text("Don't have an account?")
            }
            .buttonStyle(.bordered)
            
            Spacer()
        }
        .loadingOverlay(store.isLoading)
        .hideKeyboardOnTap()
        .alert($store.scope(state: \.alert, action: \.alert))
    }
}

#Preview {
    LoginView(store: Store(initialState: AuthFeature.State(), reducer: {
        AuthFeature()
    }))
}
