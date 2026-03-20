//
//  SwiftUIView.swift
//  TaskTracker
//
//  Created by Andrii Sachok on 11.03.2026.
//

import SwiftUI
import ComposableArchitecture
import Domain
import Extensions

@Reducer
public struct CreateCategoryFeature {
    public init() {}
    @ObservableState
    public struct State: Equatable {
        public init(category: TaskCategory? = nil) {
            self.originalCategory = category
            self.category = category ?? TaskCategory.empty()
        }
        let originalCategory: TaskCategory?
        var category: TaskCategory
    }
    public enum Action: BindableAction, Equatable {
        case submit
        case cancel
        case binding(BindingAction<State>)
        case delegate(Delegate)
        
        public enum Delegate: Equatable {
            case onSaved(category: TaskCategory, shouldUpdate: Bool)
            case onCancelled
        }
    }
    public var body: some ReducerOf<Self> {
        BindingReducer()
        Reduce { state, action in
            switch action {
            case .submit:
                return .send(.delegate(.onSaved(category: state.category, shouldUpdate: state.originalCategory != nil)))
            case .cancel:
                return .send(.delegate(.onCancelled))
            default: return .none
            }
        }
    }
}

struct CreateCategoryView: View {
    @Bindable var store: StoreOf<CreateCategoryFeature>
    @State private var color: Color
    
    public init(store: StoreOf<CreateCategoryFeature>) {
        self.store = store
        _color = State(initialValue: Color(hex: store.category.colorHex))
    }
    
    var body: some View {
        VStack {
            actionBlock
            
            Form {
                Section("Category") {
                    TextField(
                        "Title",
                        text: $store.category.name
                    )
                    
                    TextField(
                        "Description",
                        text: $store.category.description,
                        axis: .vertical
                    )
                    .lineLimit(3...10)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.sentences)
                }
                
                Section("Color") {
                    ColorPicker(
                        "Color",
                        selection: $color
                    )
                }
                
                if store.originalCategory == nil {
                    Section("Security") {
                        Toggle("Protect with biometrics/passcode", isOn: $store.category.isProtected)
                    }
                }
            }
        }
        .hideKeyboardOnTap()
    }
    
    private var actionBlock: some View {
        HStack {
            Button(action: {
                store.send(.cancel)
            }) {
                Label("Cancel", systemImage: "xmark")
                    .font(.headline)
            }.buttonStyle(.bordered)
            
            Spacer()
            
            Text(store.originalCategory?.isEmpty ?? true ? "Create category" : "Update category")
                .font(.headline)
            
            Spacer()
            
            Button(action: {
                store.category.colorHex = color.toHex()
                store.send(.submit)
            }) {
                Label("Save", systemImage: "checkmark")
                    .font(.headline)
            }.buttonStyle(.borderedProminent)
        }
        .padding()
    }
}

#Preview {
    CreateCategoryView(store: Store(initialState: CreateCategoryFeature.State(), reducer: { CreateCategoryFeature() }))
}

