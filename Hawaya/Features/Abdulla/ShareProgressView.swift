//
//  ShareProgressView.swift
//  Hawaya · Owner: Abdulla Albuti (202401334) · F7 Hobby log and badges
//
//  Sprint 3 (tutor feedback: share to any app, like Instagram).
//  Draws the user's progress as a picture and shares it through the iPhone
//  share sheet. Because it is an image (not just text), it can go to
//  Instagram (story or post), WhatsApp, Snapchat, X, Messages, Mail, or be
//  saved to Photos.
//

import SwiftUI

struct ShareProgressView: View {
    @Environment(HobbyLog.self) private var log
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                // What will be shared, at a size that fits the screen.
                ProgressShareCard(log: log)
                    .frame(width: 300, height: 300)
                    .clipShape(RoundedRectangle(cornerRadius: 24))
                    .shadow(color: .black.opacity(0.12), radius: 12, y: 6)
                    .padding(.top, 12)

                Text("Share your progress to Instagram, WhatsApp, Snapchat or any app.")
                    .font(.subheadline)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Color.hawayaMuted)

                Spacer()

                if let image = renderImage() {
                    // ShareLink opens the system share sheet with every app
                    // on the phone that can take a picture.
                    ShareLink(
                        item: image,
                        message: Text(log.shareText),
                        preview: SharePreview("My Hawaya progress", image: image)
                    ) {
                        Label("Share", systemImage: "square.and.arrow.up")
                    }
                    .buttonStyle(.hawayaPrimary)
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.hawayaBackground)
            .navigationTitle("Share progress")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }

    /// Draws the card as a 1080 × 1080 picture (Instagram's square size).
    @MainActor
    private func renderImage() -> Image? {
        let renderer = ImageRenderer(content: ProgressShareCard(log: log).frame(width: 360, height: 360))
        renderer.scale = 3      // 360 pt × 3 = 1080 px
        guard let uiImage = renderer.uiImage else { return nil }
        return Image(uiImage: uiImage)
    }
}

/// The picture that gets shared: level, streak, stats and top badges.
struct ProgressShareCard: View {
    let log: HobbyLog

    /// The user's best badges (highest level first), up to 3.
    private var topBadges: [(badge: Badge, level: Int)] {
        Badge.all
            .map { (badge: $0, level: log.level(of: $0)) }
            .filter { $0.level > 0 }
            .sorted { $0.level > $1.level }
            .prefix(3)
            .map { $0 }
    }

    var body: some View {
        GeometryReader { geo in
            let unit = geo.size.width / 360      // scale everything with the card size

            VStack(alignment: .leading, spacing: 14 * unit) {
                HStack(spacing: 8 * unit) {
                    Image("Logo")
                        .resizable()
                        .scaledToFit()
                        .frame(height: 24 * unit)
                    Text("Hawaya")
                        .font(.system(size: 18 * unit, weight: .bold))
                    Spacer()
                    Label("\(log.weekStreak)-week streak", systemImage: "flame.fill")
                        .font(.system(size: 12 * unit, weight: .semibold))
                        .padding(.horizontal, 10 * unit)
                        .padding(.vertical, 6 * unit)
                        .background(Color.white.opacity(0.18), in: Capsule())
                }

                VStack(alignment: .leading, spacing: 2 * unit) {
                    Text("Level \(log.level)")
                        .font(.system(size: 44 * unit, weight: .heavy))
                    Text(log.levelTitle)
                        .font(.system(size: 15 * unit, weight: .semibold))
                        .opacity(0.85)
                }

                HStack(spacing: 10 * unit) {
                    shareStat("\(log.activityCount)", "activities", unit)
                    shareStat("\(log.hobbyCount)", "hobbies", unit)
                    shareStat("\(log.areaCount)", "areas", unit)
                }

                HStack(spacing: 10 * unit) {
                    ForEach(topBadges, id: \.badge.id) { item in
                        HStack(spacing: 6 * unit) {
                            Image(systemName: item.badge.symbol)
                                .font(.system(size: 12 * unit, weight: .bold))
                                .foregroundStyle(Color.white)
                                .frame(width: 26 * unit, height: 26 * unit)
                                .background(Color(hex: Badge.levelColors[item.level - 1]), in: Circle())
                            Text(Badge.levelNames[item.level - 1])
                                .font(.system(size: 11 * unit, weight: .semibold))
                        }
                    }
                }

                Spacer(minLength: 0)

                Text("Discover hobbies in Bahrain · #Hawaya")
                    .font(.system(size: 11 * unit, weight: .medium))
                    .opacity(0.75)
            }
            .foregroundStyle(Color.white)
            .padding(24 * unit)
            .frame(width: geo.size.width, height: geo.size.height, alignment: .topLeading)
            .background(
                LinearGradient(colors: [Color.hawayaTealFill, Color(hex: "0A4A47")],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
            )
        }
    }

    /// One number with its label, e.g. "4 activities".
    private func shareStat(_ value: String, _ label: String, _ unit: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 2 * unit) {
            Text(value)
                .font(.system(size: 24 * unit, weight: .bold))
            Text(label)
                .font(.system(size: 11 * unit, weight: .medium))
                .opacity(0.8)
        }
        .padding(10 * unit)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.14), in: RoundedRectangle(cornerRadius: 12 * unit))
    }
}

#Preview {
    ShareProgressView()
        .environment(HobbyLog())
}
