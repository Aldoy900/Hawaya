//
//  OnboardingView.swift
//  Hawaya · Owner: Yousif Aldoy (202404213) · Sprint 2, updated Sprint 3 · Feature F1
//
//  After sign-up, the Explorer picks at least 3 interests and their area.
//  Continue stays disabled until 3 interests are picked.
//  Sprint 3: a new account starts with no interests ticked.
//

import SwiftUI

struct OnboardingView: View {
    /// When true the screen is opened from Profile to edit interests, so it closes itself after saving.
    var isEditing = false

    @State private var session = UserSession.shared
    @Environment(\.dismiss) private var dismiss
    @State private var picked: [String] = []
    @State private var governorate = "Capital"

    private let minimum = 3

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("What do you enjoy?").font(.largeTitle.bold())
                    Text("Pick at least \(minimum). You can change these later in Profile.")
                        .foregroundStyle(Color.hawayaMuted)
                }

                FlowLayout(spacing: 10) {
                    ForEach(SampleData.interests, id: \.self) { interest in
                        Chip(title: interest, isOn: picked.contains(interest)) { toggle(interest) }
                    }
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text("Where in Bahrain?").font(.headline)
                    Picker("Governorate", selection: $governorate) {
                        ForEach(SampleData.governorates, id: \.self) { Text($0) }
                    }
                    .pickerStyle(.segmented)
                }
            }
            .padding(20)
            .readableWidth()
        }
        .background(Color.hawayaBackground)
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 6) {
                if picked.count < minimum {
                    Text("Pick \(minimum - picked.count) more to continue")
                        .font(.footnote)
                        .foregroundStyle(Color.hawayaMuted)
                }
                Button(isEditing ? "Save" : "Continue") {
                    session.finishOnboarding(interests: picked, governorate: governorate)
                    if isEditing { dismiss() }
                }
                .buttonStyle(.hawayaPrimary)
                .disabled(picked.count < minimum)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .background(Color.hawayaBackground)
        }
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            // New accounts start with nothing ticked; editing from Profile shows the saved ones.
            picked = isEditing ? session.interests : []
            governorate = session.governorate
        }
    }

    private func toggle(_ interest: String) {
        if let index = picked.firstIndex(of: interest) {
            picked.remove(at: index)
        } else {
            picked.append(interest)
        }
    }
}

#Preview {
    NavigationStack { OnboardingView() }
}
