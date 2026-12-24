import SwiftUI
import SwiftData

/// One worry, in full: what was written, what was expected, and (after the
/// follow-up) what actually happened and how strong it feels looking back.
struct WorryDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var notificationManager: NotificationManager

    @Bindable var worry: WorryEntry

    @State private var actualText = ""
    @State private var closedIntensity = 2
    @State private var showingDeleteConfirm = false

    private var followUpDue: Bool {
        !worry.isClosed && worry.followUpDate <= .now
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(worry.formattedDate)
                            .font(JournalTheme.dateStamp)
                            .foregroundStyle(JournalTheme.goldAccent)

                        InkText(worry.text, inkColor: worry.inkColor, font: worry.font.bodyFont, lineSpacing: worry.font.lineSpacing)

                        Text("Felt: \(worry.intensity) - \(WorryEntry.intensityLabel(worry.intensity))")
                            .font(JournalTheme.journalCaption)
                            .foregroundStyle(JournalTheme.inkCharcoal.opacity(0.6))
                    }

                    if !worry.expectedOutcome.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("What you expected")
                                .font(JournalTheme.serifFont(size: 16, weight: .medium))
                                .foregroundStyle(JournalTheme.inkNavy)

                            Text(worry.expectedOutcome)
                                .font(JournalTheme.journalBody)
                                .foregroundStyle(JournalTheme.inkCharcoal)
                        }
                    }

                    if worry.isClosed {
                        closedSection
                    } else if followUpDue {
                        followUpSection
                    } else {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Still open")
                                .font(JournalTheme.serifFont(size: 16, weight: .medium))
                                .foregroundStyle(JournalTheme.inkNavy)

                            Text("Quill will ask what actually happened on \(worry.followUpDate.formatted(date: .long, time: .omitted)). You can close it sooner from the button below.")
                                .font(JournalTheme.journalCaption)
                                .foregroundStyle(JournalTheme.inkCharcoal.opacity(0.6))

                            Button("Close it now") {
                                closeWorry()
                            }
                            .font(JournalTheme.serifFont(size: 16, weight: .medium))
                            .foregroundStyle(JournalTheme.goldAccent)
                        }
                    }
                }
                .padding(.horizontal, JournalTheme.pageMargin)
                .padding(.top, 24)
                .padding(.bottom, 40)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .journalBackground()

            BannerAdView()
        }
        .navigationTitle("Worry")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(JournalTheme.warmWhite, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button(role: .destructive) {
                        showingDeleteConfirm = true
                    } label: {
                        Label("Delete Worry", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .foregroundStyle(JournalTheme.goldAccent)
                }
            }
        }
        .confirmationDialog("Delete this worry?", isPresented: $showingDeleteConfirm, titleVisibility: .visible) {
            Button("Delete", role: .destructive) { deleteWorry() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This removes the worry from your log. It cannot be undone.")
        }
    }

    private var closedSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("What actually happened")
                .font(JournalTheme.serifFont(size: 16, weight: .medium))
                .foregroundStyle(JournalTheme.inkNavy)

            if worry.actualOutcome.isEmpty {
                Text("Closed without a note.")
                    .font(JournalTheme.journalBody)
                    .foregroundStyle(JournalTheme.inkCharcoal.opacity(0.6))
            } else {
                Text(worry.actualOutcome)
                    .font(JournalTheme.journalBody)
                    .foregroundStyle(JournalTheme.inkCharcoal)
            }

            if worry.closedIntensity > 0 {
                Text("Looking back: \(worry.closedIntensity) - \(WorryEntry.intensityLabel(worry.closedIntensity))")
                    .font(JournalTheme.journalCaption)
                    .foregroundStyle(JournalTheme.inkCharcoal.opacity(0.6))
            }

            if let closedAt = worry.closedAt {
                Text("Closed \(closedAt.formatted(date: .long, time: .omitted))")
                    .font(JournalTheme.journalCaption)
                    .foregroundStyle(JournalTheme.inkCharcoal.opacity(0.6))
            }
        }
    }

    private var followUpSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("What actually happened?")
                .font(JournalTheme.serifFont(size: 16, weight: .medium))
                .foregroundStyle(JournalTheme.inkNavy)

            TextEditor(text: $actualText)
                .font(JournalTheme.journalBody)
                .foregroundStyle(JournalTheme.inkNavy)
                .scrollContentBackground(.hidden)
                .frame(minHeight: 90)
                .padding(12)
                .background(JournalTheme.cream)
                .clipShape(RoundedRectangle(cornerRadius: 12))

            Text("How strong does it feel now?")
                .font(JournalTheme.serifFont(size: 16, weight: .medium))
                .foregroundStyle(JournalTheme.inkNavy)

            HStack(spacing: 10) {
                ForEach(1...5, id: \.self) { value in
                    Button {
                        closedIntensity = value
                    } label: {
                        Text("\(value)")
                            .font(JournalTheme.serifFont(size: 17, weight: .medium))
                            .frame(width: 44, height: 44)
                            .background(closedIntensity == value ? JournalTheme.goldAccent : JournalTheme.cream)
                            .foregroundStyle(closedIntensity == value ? JournalTheme.warmWhite : JournalTheme.inkCharcoal)
                            .clipShape(Circle())
                    }
                }
            }

            Button {
                closeWorry()
            } label: {
                Text("Close this worry")
                    .font(JournalTheme.serifFont(size: 17, weight: .medium))
                    .foregroundStyle(JournalTheme.warmWhite)
                    .padding(.horizontal, 32)
                    .padding(.vertical, 13)
                    .background(JournalTheme.goldAccent)
                    .clipShape(Capsule())
            }
        }
    }

    private func closeWorry() {
        worry.actualOutcome = actualText.trimmingCharacters(in: .whitespacesAndNewlines)
        worry.closedIntensity = closedIntensity
        worry.isClosed = true
        worry.closedAt = .now
        try? modelContext.save()
        notificationManager.cancelWorryFollowUp(for: worry)
    }

    private func deleteWorry() {
        notificationManager.cancelWorryFollowUp(for: worry)
        modelContext.delete(worry)
        try? modelContext.save()
        dismiss()
    }
}

#Preview {
    NavigationStack {
        WorryDetailView(worry: WorryEntry(
            text: "The presentation on Friday will go badly.",
            intensity: 4,
            expectedOutcome: "I will freeze and forget the numbers.",
            followUpDate: .now
        ))
    }
    .modelContainer(for: [GratitudeEntry.self, WorryEntry.self], inMemory: true)
    .environmentObject(NotificationManager.shared)
}
