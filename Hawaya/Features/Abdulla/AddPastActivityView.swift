//
//  AddPastActivityView.swift
//  Hawaya · Owner: Abdulla Albuti (202401334) · Sprint 4 · F7 Hobby log and badges
//
//  Adds something the user did before Hawaya. There is no booking to prove
//  it, so it is saved as a memory with no XP and no badge progress.
//

import SwiftUI

struct AddPastActivityView: View {
    @Environment(HobbyLog.self) private var log
    @Environment(\.dismiss) private var dismiss

    @State private var title = SampleData.activities[0].title
    @State private var date = Date.now

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Activity", selection: $title) {
                        ForEach(SampleData.activities) { Text($0.title).tag($0.title) }
                    }
                    // Only days up to today can be picked.
                    DatePicker("Date", selection: $date, in: ...Date.now, displayedComponents: .date)
                } footer: {
                    Text("This is saved in your log as a memory. Only activities you book and check in to earn XP and badges.")
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.hawayaBackground)
            .tint(Color.hawayaTeal)
            .navigationTitle("Add a past activity")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add", action: add)
                }
            }
        }
    }

    private func add() {
        if let activity = SampleData.activities.first(where: { $0.title == title }) {
            log.addPastActivity(activity, date: date)
        }
        dismiss()
    }
}

#Preview {
    AddPastActivityView()
        .environment(HobbyLog())
}
