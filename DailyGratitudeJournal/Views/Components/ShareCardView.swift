import SwiftUI
import UIKit

// MARK: - Share Card Format

enum ShareCardFormat: String, CaseIterable, Identifiable {
    case feed
    case story

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .feed: return "Feed 4:5"
        case .story: return "Story 9:16"
        }
    }

    /// Point size of the card. Rendered at 3x this gives 1080 px wide,
    /// matching Instagram's feed (1080x1350) and story (1080x1920) sizes.
    var size: CGSize {
        switch self {
        case .feed: return CGSize(width: 360, height: 450)
        case .story: return CGSize(width: 360, height: 640)
        }
    }
}

// MARK: - Entry Share Card

/// A journal entry rendered as a designed, shareable image card.
/// Uses the entry's own ink colour and typeface so the card looks like
/// the journal page it came from. Branding is a small footer only -
/// no App Store link burned into the image.
struct ShareCardView: View {
    let text: String
    let date: Date
    let inkColor: InkColor
    let font: JournalFont
    let gratefulFor: String
    let format: ShareCardFormat

    private var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE, MMM d, yyyy"
        return formatter.string(from: date)
    }

    var body: some View {
        ZStack {
            JournalTheme.cream

            VStack(spacing: 0) {
                // Date header
                VStack(spacing: 10) {
                    HStack(spacing: 14) {
                        Rectangle()
                            .fill(JournalTheme.goldAccent.opacity(0.35))
                            .frame(height: 1)

                        Image(systemName: "leaf.fill")
                            .font(.system(size: 13))
                            .foregroundStyle(JournalTheme.goldAccent.opacity(0.65))

                        Rectangle()
                            .fill(JournalTheme.goldAccent.opacity(0.35))
                            .frame(height: 1)
                    }

                    Text(formattedDate)
                        .font(JournalTheme.serifFont(size: 13))
                        .foregroundStyle(JournalTheme.inkCharcoal.opacity(0.6))
                }

                Spacer(minLength: 24)

                // Entry text in the writer's own ink and typeface
                InkText(
                    text,
                    inkColor: inkColor,
                    font: font.font(size: 21),
                    lineSpacing: font.lineSpacing
                )
                .frame(maxWidth: .infinity, alignment: .leading)

                Spacer(minLength: 24)

                if !gratefulFor.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Text("Grateful for: \(gratefulFor.trimmingCharacters(in: .whitespacesAndNewlines))")
                        .font(JournalTheme.serifFont(size: 15))
                        .italic()
                        .foregroundStyle(JournalTheme.inkCharcoal.opacity(0.75))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.bottom, 20)
                }

                // Footer branding
                VStack(spacing: 8) {
                    Rectangle()
                        .fill(JournalTheme.goldAccent.opacity(0.3))
                        .frame(height: 1)

                    HStack(spacing: 6) {
                        Image(systemName: "leaf.fill")
                            .font(.system(size: 10))
                            .foregroundStyle(JournalTheme.goldAccent.opacity(0.7))

                        Text("Written in Quill")
                            .font(JournalTheme.serifFont(size: 12, weight: .medium))
                            .foregroundStyle(JournalTheme.inkCharcoal.opacity(0.55))
                    }
                }
            }
            .padding(30)
        }
        .frame(width: format.size.width, height: format.size.height)
        .overlay(
            Rectangle()
                .stroke(JournalTheme.goldAccent.opacity(0.35), lineWidth: 1)
                .padding(10)
        )
    }
}

// MARK: - Milestone Share Card

/// Streak milestone card: the number travels, the journal text does not.
struct MilestoneCardView: View {
    let streak: Int
    let format: ShareCardFormat

    var body: some View {
        ZStack {
            JournalTheme.cream

            VStack(spacing: 0) {
                Spacer()

                Image(systemName: "flame.fill")
                    .font(.system(size: 30))
                    .foregroundStyle(JournalTheme.copperAccent)
                    .padding(.bottom, 16)

                Text("\(streak)")
                    .font(JournalTheme.serifFont(size: 84, weight: .medium))
                    .foregroundStyle(JournalTheme.inkNavy)

                Text(streak == 1 ? "day of gratitude" : "days of gratitude")
                    .font(JournalTheme.serifFont(size: 20))
                    .foregroundStyle(JournalTheme.inkCharcoal.opacity(0.7))

                Spacer()

                VStack(spacing: 8) {
                    Rectangle()
                        .fill(JournalTheme.goldAccent.opacity(0.3))
                        .frame(height: 1)

                    HStack(spacing: 6) {
                        Image(systemName: "leaf.fill")
                            .font(.system(size: 10))
                            .foregroundStyle(JournalTheme.goldAccent.opacity(0.7))

                        Text("Written in Quill")
                            .font(JournalTheme.serifFont(size: 12, weight: .medium))
                            .foregroundStyle(JournalTheme.inkCharcoal.opacity(0.55))
                    }
                }
            }
            .padding(30)
        }
        .frame(width: format.size.width, height: format.size.height)
        .overlay(
            Rectangle()
                .stroke(JournalTheme.goldAccent.opacity(0.35), lineWidth: 1)
                .padding(10)
        )
    }

    /// The largest milestone at or below the current streak, if any.
    static func milestone(for streak: Int) -> Int? {
        [7, 30, 100, 365].filter { streak >= $0 }.max()
    }
}

// MARK: - Share Sheet

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

// MARK: - Share Card Editor

/// Preview and customise a share card before sharing. Editing here only
/// changes the card - the journal entry itself is never touched.
struct ShareCardEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage("shareCardShareCount") private var shareCount = 0

    private enum Source {
        case entry(GratitudeEntry)
        case milestone(Int)
    }

    private let source: Source

    @State private var format: ShareCardFormat = .feed
    @State private var cardText: String
    @State private var gratefulFor: String = ""
    @State private var shareImage: UIImage?

    init(entry: GratitudeEntry) {
        source = .entry(entry)
        _cardText = State(initialValue: entry.content)
    }

    init(milestone: Int) {
        source = .milestone(milestone)
        _cardText = State(initialValue: "")
    }

    private var isMilestone: Bool {
        if case .milestone = source { return true }
        return false
    }

    @ViewBuilder
    private var cardPreview: some View {
        switch source {
        case .entry(let entry):
            ShareCardView(
                text: cardText,
                date: entry.date,
                inkColor: entry.inkColor,
                font: entry.font,
                gratefulFor: gratefulFor,
                format: format
            )
        case .milestone(let streak):
            MilestoneCardView(streak: streak, format: format)
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // Live preview, scaled to fit the screen
                    cardPreview
                        .scaleEffect(previewScale)
                        .frame(height: format.size.height * previewScale)
                        .shadow(color: .black.opacity(0.12), radius: 10, y: 5)
                        .padding(.top, 8)

                    // Format toggle
                    Picker("Format", selection: $format) {
                        ForEach(ShareCardFormat.allCases) { f in
                            Text(f.displayName).tag(f)
                        }
                    }
                    .pickerStyle(.segmented)

                    if !isMilestone {
                        // Card text edit (card only, never the entry)
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Card text")
                                .font(JournalTheme.serifFont(size: 13))
                                .foregroundStyle(JournalTheme.inkCharcoal.opacity(0.6))

                            TextEditor(text: $cardText)
                                .font(JournalTheme.journalBody)
                                .frame(minHeight: 90)
                                .padding(8)
                                .background(JournalTheme.cream)
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8)
                                        .stroke(JournalTheme.goldAccent.opacity(0.3), lineWidth: 1)
                                )
                        }

                        // Optional "Grateful for" line
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Grateful for (optional)")
                                .font(JournalTheme.serifFont(size: 13))
                                .foregroundStyle(JournalTheme.inkCharcoal.opacity(0.6))

                            TextField("@name", text: $gratefulFor)
                                .font(JournalTheme.journalBody)
                                .padding(10)
                                .background(JournalTheme.cream)
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8)
                                        .stroke(JournalTheme.goldAccent.opacity(0.3), lineWidth: 1)
                                )

                            if !gratefulFor.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                Text("Sharing to Instagram? Tag them in Instagram's editor so they see it.")
                                    .font(JournalTheme.serifFont(size: 12))
                                    .italic()
                                    .foregroundStyle(JournalTheme.inkCharcoal.opacity(0.5))
                            }
                        }
                    }

                    // Share button
                    Button {
                        share()
                    } label: {
                        Label("Share Card", systemImage: "square.and.arrow.up")
                            .font(JournalTheme.serifFont(size: 16, weight: .medium))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(JournalTheme.goldAccent)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                    .disabled(!isMilestone && cardText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                    Spacer(minLength: 20)
                }
                .padding(.horizontal, JournalTheme.pageMargin)
                .frame(maxWidth: JournalTheme.contentMaxWidth)
                .frame(maxWidth: .infinity)
            }
            .journalBackground()
            .navigationTitle("Share Card")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(JournalTheme.warmWhite, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        dismiss()
                    } label: {
                        Text("Done")
                            .font(JournalTheme.serifFont(size: 16))
                            .foregroundStyle(JournalTheme.goldAccent)
                    }
                }
            }
            .sheet(item: $shareImage) { image in
                ShareSheet(items: [image])
                    .ignoresSafeArea()
            }
        }
    }

    private var previewScale: CGFloat {
        // Fit the 360pt-wide card inside the padded content width.
        let available = JournalTheme.contentMaxWidth - (JournalTheme.pageMargin * 2)
        return min(1, available / format.size.width)
    }

    @MainActor
    private func share() {
        let renderer = ImageRenderer(content: cardPreview)
        renderer.scale = 3
        renderer.isOpaque = true
        if let image = renderer.uiImage {
            shareCount += 1
            shareImage = image
        }
    }
}

extension UIImage: @retroactive Identifiable {
    public var id: ObjectIdentifier { ObjectIdentifier(self) }
}

#Preview("Entry card - feed") {
    ShareCardView(
        text: "Had a wonderful day at the park with family. The weather was perfect and we had a great picnic under the old oak tree.",
        date: .now,
        inkColor: .emeraldOfChivor,
        font: .classicSerif,
        gratefulFor: "@carrie",
        format: .feed
    )
}

#Preview("Milestone card - story") {
    MilestoneCardView(streak: 30, format: .story)
}
