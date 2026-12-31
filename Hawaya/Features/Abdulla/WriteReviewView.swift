//
//  WriteReviewView.swift
//  Hawaya · Owner: Abdulla Albuti (202401334) · F8 Reviews
//
//  Sprint 1: the layout of the "Write a review" screen from the Figma
//  prototype: the activity being reviewed, a star rating, quick tags,
//  a text box and a "Show my name" switch.
//  Sprint 2: "Post review" only works once a star is picked, the text is
//  capped at 500 characters, and posting saves the review to ReviewStore.
//  Sprint 2 (week 2 additions): the same screen edits an existing review.
//  It opens filled in with that review, and saving replaces it.
//

import SwiftUI

struct WriteReviewView: View {
    /// The activity the user is reviewing.
    let activity: Activity
    /// The review being edited, or nil when writing a new one.
    let editing: Review?

    @Environment(ReviewStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var stars: Int
    @State private var selectedTags: Set<String>
    @State private var text: String
    @State private var showName: Bool
    @State private var showPostedAlert = false

    /// New review: everything starts empty. Editing: everything starts
    /// with the review's saved values.
    init(activity: Activity, editing: Review? = nil) {
        self.activity = activity
        self.editing = editing
        _stars = State(initialValue: editing?.stars ?? 0)
        _selectedTags = State(initialValue: Set(editing?.tags ?? []))
        _text = State(initialValue: editing?.text ?? "")
        _showName = State(initialValue: editing?.showName ?? true)
    }

    private var isEditing: Bool { editing != nil }

    /// The user must pick at least one star before posting.
    private var canPost: Bool { stars > 0 }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                activityHeader
                starSection
                tagSection
                textSection
                nameSection
            }
            .padding(20)
            .readableWidth()
        }
        .background(Color.hawayaBackground)
        .navigationTitle(isEditing ? "Edit review" : "Write a review")
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 6) {
                if !canPost {
                    Text("Pick at least one star to post")
                        .font(.footnote)
                        .foregroundStyle(Color.hawayaMuted)
                }
                Button(isEditing ? "Save changes" : "Post review", action: post)
                    .buttonStyle(.hawayaPrimary)
                    .disabled(!canPost)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .background(Color.hawayaBackground)
        }
        // Stop typing past the limit.
        .onChange(of: text) { _, newValue in
            if newValue.count > ReviewOptions.maxCharacters {
                text = String(newValue.prefix(ReviewOptions.maxCharacters))
            }
        }
        .alert(isEditing ? "Review updated" : "Review posted", isPresented: $showPostedAlert) {
            Button("Done") { dismiss() }
        } message: {
            Text(isEditing ? "Your changes are saved." : "Thanks! Your review helps other explorers choose.")
        }
    }

    // MARK: - Actions

    /// Builds the review from what the user picked and saves it.
    /// When editing, it keeps the same id and first date, so it replaces
    /// the old review instead of adding a new one.
    private func post() {
        guard canPost else { return }
        let review = Review(
            id: editing?.id ?? UUID(),
            activityTitle: activity.title,
            stars: stars,
            tags: ReviewOptions.tags.filter { selectedTags.contains($0) },   // keep the same order as on screen
            text: text.trimmingCharacters(in: .whitespacesAndNewlines),
            showName: showName,
            date: editing?.date ?? .now,
            editedDate: isEditing ? .now : nil
        )
        if isEditing {
            store.update(review)
        } else {
            store.add(review)
        }
        showPostedAlert = true
    }

    // MARK: - Sections

    /// Which activity this review is for.
    private var activityHeader: some View {
        HStack(spacing: 14) {
            Image(systemName: activity.symbol)
                .font(.title2)
                .foregroundStyle(Color.hawayaDarkInk)
                .frame(width: 56, height: 56)
                .background(Color(hex: activity.colorHex), in: RoundedRectangle(cornerRadius: 14))
            VStack(alignment: .leading, spacing: 2) {
                Text(activity.title)
                    .font(.headline)
                    .foregroundStyle(Color.hawayaInk)
                Text("\(activity.provider) · \(activity.area)")
                    .font(.subheadline)
                    .foregroundStyle(Color.hawayaMuted)
            }
        }
        .hawayaCard()
    }

    /// Five big stars. Tapping a star sets the rating to that number.
    private var starSection: some View {
        VStack(spacing: 10) {
            Text("How was it?")
                .font(.title3.bold())
                .foregroundStyle(Color.hawayaInk)
            HStack(spacing: 12) {
                ForEach(1...5, id: \.self) { number in
                    Button {
                        stars = number
                    } label: {
                        Image(systemName: number <= stars ? "star.fill" : "star")
                            .font(.system(size: 36))
                            .foregroundStyle(number <= stars ? Color.hawayaCoral : Color.hawayaBorder)
                            .frame(width: 48, height: 48)   // big enough to tap easily
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(number) star\(number == 1 ? "" : "s")")
                }
            }
            Text(ReviewOptions.label(for: stars))
                .font(.subheadline)
                .foregroundStyle(Color.hawayaMuted)
        }
        .frame(maxWidth: .infinity)
        .hawayaCard(padding: 20)
    }

    /// Quick tags. Tap to select, tap again to remove.
    private var tagSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("What stood out?")
                .font(.headline)
                .foregroundStyle(Color.hawayaInk)
            FlowLayout(spacing: 8) {
                ForEach(ReviewOptions.tags, id: \.self) { tag in
                    Chip(title: tag, isOn: selectedTags.contains(tag)) {
                        if selectedTags.contains(tag) {
                            selectedTags.remove(tag)
                        } else {
                            selectedTags.insert(tag)
                        }
                    }
                }
            }
        }
    }

    /// The optional written review, with a character counter.
    private var textSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Tell others about it (optional)")
                .font(.headline)
                .foregroundStyle(Color.hawayaInk)
            ZStack(alignment: .topLeading) {
                if text.isEmpty {
                    Text("What did you enjoy? What should people know before they go?")
                        .foregroundStyle(Color.hawayaMuted.opacity(0.7))
                        .padding(.horizontal, 5)
                        .padding(.vertical, 8)
                }
                TextEditor(text: $text)
                    .scrollContentBackground(.hidden)
                    .frame(minHeight: 120)
            }
            .padding(10)
            .background(Color.hawayaSurface, in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.hawayaBorder, lineWidth: 1.5))

            Text("\(text.count)/\(ReviewOptions.maxCharacters)")
                .font(.caption)
                .foregroundStyle(Color.hawayaMuted)
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
    }

    /// Lets the user post without their name.
    private var nameSection: some View {
        Toggle(isOn: $showName) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Show my name")
                    .font(.headline)
                    .foregroundStyle(Color.hawayaInk)
                Text(showName ? "Others will see \"\(ReviewOptions.myName)\"" : "Posted as \"Anonymous explorer\"")
                    .font(.subheadline)
                    .foregroundStyle(Color.hawayaMuted)
            }
        }
        .tint(Color.hawayaTeal)
        .hawayaCard()
    }
}

#Preview {
    NavigationStack {
        WriteReviewView(activity: SampleData.activities[0])
    }
    .environment(ReviewStore())
}
