import SwiftUI

/// A simple box breathing pause (4-4-4-4). Plain animation and haptics only:
/// no HealthKit, no claims, no tracking. Reachable from the worry flow and
/// the worry log; never forced on the user.
struct BreathingView: View {
    @Environment(\.dismiss) private var dismiss

    private enum Phase: String, CaseIterable {
        case inhale = "Breathe in"
        case holdAfterInhale = "Hold"
        case exhale = "Breathe out"
        case holdAfterExhale = "Hold"

        var duration: TimeInterval { 4 }
    }

    @State private var isRunning = false
    @State private var phaseIndex = 0
    @State private var phaseProgress: CGFloat = 0
    @State private var completedCycles = 0
    @State private var phaseTask: Task<Void, Never>?

    private var phase: Phase { Phase.allCases[phaseIndex] }

    private var circleScale: CGFloat {
        switch phase {
        case .inhale: return 0.7 + 0.3 * phaseProgress
        case .holdAfterInhale: return 1.0
        case .exhale: return 1.0 - 0.3 * phaseProgress
        case .holdAfterExhale: return 0.7
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                VStack(spacing: 32) {
                    Spacer()

                    ZStack {
                        Circle()
                            .fill(JournalTheme.goldAccent.opacity(0.15))
                            .frame(width: 220, height: 220)
                            .scaleEffect(circleScale)

                        Circle()
                            .stroke(JournalTheme.goldAccent.opacity(0.4), lineWidth: 1)
                            .frame(width: 220, height: 220)
                            .scaleEffect(circleScale)

                        Text(isRunning ? phase.rawValue : "Ready")
                            .font(JournalTheme.serifFont(size: 22, weight: .medium))
                            .foregroundStyle(JournalTheme.inkNavy)
                    }

                    if completedCycles > 0 {
                        Text("\(completedCycles) \(completedCycles == 1 ? "round" : "rounds")")
                            .font(JournalTheme.journalCaption)
                            .foregroundStyle(JournalTheme.inkCharcoal.opacity(0.6))
                    }

                    Button {
                        isRunning ? stop() : start()
                    } label: {
                        Text(isRunning ? "Stop" : "Begin")
                            .font(JournalTheme.serifFont(size: 18, weight: .medium))
                            .foregroundStyle(JournalTheme.warmWhite)
                            .padding(.horizontal, 40)
                            .padding(.vertical, 14)
                            .background(JournalTheme.goldAccent)
                            .clipShape(Capsule())
                    }

                    Text("In for four, hold for four, out for four, hold for four. Stop whenever you like.")
                        .font(JournalTheme.journalCaption)
                        .foregroundStyle(JournalTheme.inkCharcoal.opacity(0.6))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, JournalTheme.pageMargin)

                    Spacer()
                }
                .frame(maxWidth: .infinity)
                .journalBackground()

                BannerAdView()
            }
            .navigationTitle("A Breathing Pause")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(JournalTheme.warmWhite, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        stop()
                        dismiss()
                    }
                    .font(JournalTheme.serifFont(size: 16))
                    .foregroundStyle(JournalTheme.goldAccent)
                }
            }
            .sensoryFeedback(.impact(weight: .light), trigger: phaseIndex)
            .onDisappear { stop() }
        }
    }

    private func start() {
        isRunning = true
        phaseIndex = 0
        completedCycles = 0
        runPhase()
    }

    private func stop() {
        isRunning = false
        phaseTask?.cancel()
        phaseTask = nil
        phaseProgress = 0
    }

    private func runPhase() {
        phaseTask?.cancel()
        phaseProgress = 0
        let duration = phase.duration
        withAnimation(.linear(duration: duration)) {
            phaseProgress = 1
        }
        phaseTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: UInt64(duration * 1_000_000_000))
            guard !Task.isCancelled, isRunning else { return }
            let next = (phaseIndex + 1) % Phase.allCases.count
            if next == 0 { completedCycles += 1 }
            phaseIndex = next
            runPhase()
        }
    }
}

#Preview {
    BreathingView()
        .modelContainer(for: [GratitudeEntry.self, WorryEntry.self], inMemory: true)
}
