import SwiftUI
import SwiftData

/// The worry log tab: tonight's worry dump, the open worries, and the closed
/// ones. Closing a worry is the whole point, so closed worries stay visible
/// as the record of what actually happened.
struct WorryLogView: View {
    @Query(sort: \WorryEntry.createdAt, order: .reverse) private var worries: [WorryEntry]
    @State private var showingDump = false
    @State private var showingBreathing = false

    private var openWorries: [WorryEntry] { WorryEntry.openWorries(from: worries) }
    private var closedWorries: [WorryEntry] { WorryEntry.closedWorries(from: worries) }
    private var dueWorries: [WorryEntry] { WorryEntry.dueForFollowUp(from: worries) }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 28) {
                        dumpCard

                        if !dueWorries.isEmpty {
                            sectionHeader("Ready to look back")
                            ForEach(dueWorries) { worry in
                                worryRow(worry, highlight: true)
                            }
                        }

                        if !openWorries.isEmpty {
                            sectionHeader("Open")
                            ForEach(openWorries.filter { worry in !dueWorries.contains(where: { $0.id == worry.id }) }) { worry in
                                worryRow(worry, highlight: false)
                            }
                        }

                        if !closedWorries.isEmpty {
                            sectionHeader("Closed - \(closedWorries.count) \(closedWorries.count == 1 ? "worry" : "worries") put down")
                            ForEach(closedWorries) { worry in
                                worryRow(worry, highlight: false)
                            }
                        }

                        if worries.isEmpty {
                            emptyState
                        }

                        breathingRow
                        crisisFooter
                    }
                    .padding(.horizontal, JournalTheme.pageMargin)
                    .padding(.top, 24)
                    .padding(.bottom, 40)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .journalBackground()

                BannerAdView()
            }
            .navigationTitle("Worries")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(JournalTheme.warmWhite, for: .navigationBar)
            .sheet(isPresented: $showingDump) {
                WorryDumpView()
            }
            .sheet(isPresented: $showingBreathing) {
                BreathingView()
            }
        }
    }

    private var dumpCard: some View {
        Button {
            showingDump = true
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: "moon.stars.fill")
                    Text("Evening Worry Dump")
                        .font(JournalTheme.serifFont(size: 18, weight: .medium))
                }
                .foregroundStyle(JournalTheme.warmWhite)

                Text("Write down whatever is circling, close it, and be done for the night.")
                    .font(JournalTheme.journalCaption)
                    .foregroundStyle(JournalTheme.warmWhite.opacity(0.85))
                    .multilineTextAlignment(.leading)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(20)
            .background(JournalTheme.inkNavy)
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
    }

    private func sectionHeader(_ title: String) -> some View {
        Text(title)
            .font(JournalTheme.serifFont(size: 15, weight: .medium))
            .foregroundStyle(JournalTheme.inkCharcoal.opacity(0.6))
            .textCase(.uppercase)
    }

    private func worryRow(_ worry: WorryEntry, highlight: Bool) -> some View {
        NavigationLink {
            WorryDetailView(worry: worry)
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                Text(worry.text)
                    .font(JournalTheme.journalBody)
                    .foregroundStyle(JournalTheme.inkNavy)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)

                HStack(spacing: 12) {
                    Text(worry.shortDate)
                    Text("Felt \(worry.intensity) of 5")
                    if worry.isClosed {
                        Text("Closed")
                            .foregroundStyle(JournalTheme.goldAccent)
                    } else if highlight {
                        Text("What happened?")
                            .foregroundStyle(JournalTheme.goldAccent)
                    }
                }
                .font(JournalTheme.journalCaption)
                .foregroundStyle(JournalTheme.inkCharcoal.opacity(0.6))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .background(highlight ? JournalTheme.goldAccent.opacity(0.12) : JournalTheme.cream)
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "wind")
                .font(.system(size: 40))
                .foregroundStyle(JournalTheme.goldAccent.opacity(0.5))

            Text("Nothing circling right now")
                .font(JournalTheme.journalHeadline)
                .foregroundStyle(JournalTheme.inkNavy)

            Text("When something is, write it down here and close it for the night.")
                .font(JournalTheme.journalCaption)
                .foregroundStyle(JournalTheme.inkCharcoal.opacity(0.6))
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
    }

    private var breathingRow: some View {
        Button {
            showingBreathing = true
        } label: {
            HStack {
                Image(systemName: "wind")
                Text("A breathing pause")
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption)
            }
            .font(JournalTheme.serifFont(size: 16))
            .foregroundStyle(JournalTheme.inkNavy)
            .padding(16)
            .background(JournalTheme.cream)
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }

    private var crisisFooter: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Quill is a journal for self-reflection, not medical advice.")
                .font(JournalTheme.journalCaption)
                .foregroundStyle(JournalTheme.inkCharcoal.opacity(0.6))

            Link("In crisis? Call or text 988 (US Suicide and Crisis Lifeline)", destination: URL(string: "tel:988")!)
                .font(JournalTheme.journalCaption)
                .foregroundStyle(JournalTheme.goldAccent)
        }
        .padding(.top, 8)
    }
}

#Preview {
    WorryLogView()
        .modelContainer(for: [GratitudeEntry.self, WorryEntry.self], inMemory: true)
        .environmentObject(NotificationManager.shared)
}
