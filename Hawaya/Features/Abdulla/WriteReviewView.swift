//
//  WriteReviewView.swift
//  Hawaya · Owner: Abdulla Albuti (202401334) · F8 Reviews
//
//  Sprint 1: the layout of the "Write a review" screen from the Figma
//  prototype: the activity being reviewed, a star rating, quick tags,
//  a text box and a "Show my name" switch.
//

import SwiftUI

struct WriteReviewView: View {
    /// The activity the user is reviewing.
    let activity: Activity

    @State private var stars = 0
    @State private var selectedTags: Set<String> = []
    @State private var text = ""
    @State private var showName = true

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
        }
        .background(Color.hawayaBackground)
        .navigationTitle("Write a review")
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom) {
            Button("Post review") { }
                .buttonStyle(.hawayaPrimary)
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
                .background(Color.hawayaBackground)
        }
    }

    // MARK: - Sections

    /// Which activity this review is for.
    private var activityHeader: some View {
        HStack(spacing: 14) {
            Image(systemName: activity.symbol)
                .font(.title2)
                .foregroundStyle(Color.hawayaInk)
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
            .background(Color.white, in: RoundedRectangle(cornerRadius: 16))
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
                Text(showName ? "Others will see \"Abdulla A.\"" : "Posted as \"Anonymous explorer\"")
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
}
