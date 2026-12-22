import SwiftUI
import SwiftData

/// The evening worry dump: write the worry, rate how strong it feels, say
/// what you expect to happen if you want, then close it and be done for the
/// night. One screen, no barrage of follow-up questions in the moment.
struct WorryDumpView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var notificationManager: NotificationManager

    @State private var worryText = ""
    @State private var intensity = 3
    @State private var expectedText = ""
    @State private var followUpDays = 3
    @FocusState private var worryFieldFocused: Bool

    private static let prompts = [
        "What is circling tonight?",
        "What is the worst you are imagining, in one line?",
        "What would you tell a friend with this worry?",
        "What is actually in your control here?",
        "What will this look like in a week?"
    ]

    @State private var prompt = WorryDumpView.prompts.randomElement() ?? WorryDumpView.prompts[0]

    private var canSave: Bool {
        !worryText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 28) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(prompt)
                                .font(JournalTheme.journalHeadline)
                                .foregroundStyle(JournalTheme.inkNavy)

                            Text("Write it down, close it, and be done for the night. Quill will ask once, in a few days, what actually happened.")
                                .font(JournalTheme.journalCaption)
                                .foregroundStyle(JournalTheme.inkCharcoal.opacity(0.6))
                        }

                        TextEditor(text: $worryText)
                            .font(JournalTheme.journalBody)
                            .foregroundStyle(JournalTheme.inkNavy)
                            .scrollContentBackground(.hidden)
                            .frame(minHeight: 120)
                            .padding(12)
                            .background(JournalTheme.cream)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .focused($worryFieldFocused)

                        VStack(alignment: .leading, spacing: 12) {
                            Text("How strong does it feel?")
                                .font(JournalTheme.serifFont(size: 16, weight: .medium))
                                .foregroundStyle(JournalTheme.inkNavy)

                            HStack(spacing: 10) {
                                ForEach(1...5, id: \.self) { value in
                                    Button {
                                        intensity = value
                                    } label: {
                                        Text("\(value)")
                                            .font(JournalTheme.serifFont(size: 17, weight: .medium))
                                            .frame(width: 44, height: 44)
                                            .background(intensity == value ? JournalTheme.goldAccent : JournalTheme.cream)
                                            .foregroundStyle(intensity == value ? JournalTheme.warmWhite : JournalTheme.inkCharcoal)
                                            .clipShape(Circle())
                                    }
                                }
                            }

                            Text(WorryEntry.intensityLabel(intensity))
                                .font(JournalTheme.journalCaption)
                                .foregroundStyle(JournalTheme.inkCharcoal.opacity(0.6))
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            Text("What do you think will happen? (optional)")
                                .font(JournalTheme.serifFont(size: 16, weight: .medium))
                                .foregroundStyle(JournalTheme.inkNavy)

                            TextField("Only if you want to", text: $expectedText, axis: .vertical)
                                .font(JournalTheme.journalBody)
                                .lineLimit(2...4)
                                .padding(12)
                                .background(JournalTheme.cream)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            Text("Ask me again in")
                                .font(JournalTheme.serifFont(size: 16, weight: .medium))
                                .foregroundStyle(JournalTheme.inkNavy)

                            Picker("Follow-up", selection: $followUpDays) {
                                Text("Tomorrow").tag(1)
                                Text("3 days").tag(3)
                                Text("A week").tag(7)
                            }
                            .pickerStyle(.segmented)
                        }

                        NavigationLink {
                            BreathingView()
                        } label: {
                            HStack {
                                Image(systemName: "wind")
                                Text("Take a breathing pause first")
                            }
                            .font(JournalTheme.serifFont(size: 16))
                            .foregroundStyle(JournalTheme.goldAccent)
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
            .navigationTitle("Evening Worry Dump")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(JournalTheme.warmWhite, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .font(JournalTheme.serifFont(size: 16))
                        .foregroundStyle(JournalTheme.inkCharcoal)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Close it") { save() }
                        .font(JournalTheme.serifFont(size: 16, weight: .medium))
                        .foregroundStyle(canSave ? JournalTheme.goldAccent : JournalTheme.inkCharcoal.opacity(0.3))
                        .disabled(!canSave)
                }
            }
            .onAppear { worryFieldFocused = true }
        }
    }

    private func save() {
        let calendar = Calendar.current
        let day = calendar.date(byAdding: .day, value: followUpDays, to: .now) ?? .now
        let followUp = calendar.date(bySettingHour: 20, minute: 0, second: 0, of: day) ?? day

        let worry = WorryEntry(
            text: worryText.trimmingCharacters(in: .whitespacesAndNewlines),
            intensity: intensity,
            expectedOutcome: expectedText.trimmingCharacters(in: .whitespacesAndNewlines),
            followUpDate: followUp
        )
        modelContext.insert(worry)
        try? modelContext.save()

        Task {
            await notificationManager.scheduleWorryFollowUp(for: worry)
        }
        dismiss()
    }
}

#Preview {
    WorryDumpView()
        .modelContainer(for: [GratitudeEntry.self, WorryEntry.self], inMemory: true)
        .environmentObject(NotificationManager.shared)
}
