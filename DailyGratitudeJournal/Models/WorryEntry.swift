import Foundation
import SwiftData
import SwiftUI

/// A single worry written down in the evening worry dump, with an optional
/// expectation of what will happen and, after the follow-up, what actually
/// happened. Stored on device only, same as GratitudeEntry.
@Model
final class WorryEntry {
    var id: UUID
    var createdAt: Date
    var text: String
    /// How strong the worry felt when written, 1 (a little) to 5 (overwhelming).
    var intensity: Int
    /// What the user expected to happen. Optional; the dump never requires it.
    var expectedOutcome: String
    /// When the gentle follow-up notification fires.
    var followUpDate: Date
    /// What actually happened, written at follow-up. Empty until then.
    var actualOutcome: String
    /// How strong the worry feels looking back, 1 to 5. 0 until follow-up.
    var closedIntensity: Int
    var isClosed: Bool
    var closedAt: Date?
    var inkColorRaw: String
    var fontRaw: String

    init(text: String,
         intensity: Int,
         expectedOutcome: String = "",
         followUpDate: Date,
         inkColor: InkColor = .stormyGrey,
         font: JournalFont = .classicSerif) {
        self.id = UUID()
        self.createdAt = .now
        self.text = text
        self.intensity = min(max(intensity, 1), 5)
        self.expectedOutcome = expectedOutcome
        self.followUpDate = followUpDate
        self.actualOutcome = ""
        self.closedIntensity = 0
        self.isClosed = false
        self.closedAt = nil
        self.inkColorRaw = inkColor.rawValue
        self.fontRaw = font.rawValue
    }

    var inkColor: InkColor {
        get { InkColor(rawValue: inkColorRaw) ?? .stormyGrey }
        set { inkColorRaw = newValue.rawValue }
    }

    var font: JournalFont {
        get { JournalFont(rawValue: fontRaw) ?? .classicSerif }
        set { fontRaw = newValue.rawValue }
    }

    var formattedDate: String {
        createdAt.formatted(date: .long, time: .omitted)
    }

    var shortDate: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d, yyyy"
        return formatter.string(from: createdAt)
    }

    static func intensityLabel(_ value: Int) -> String {
        switch value {
        case 1: return "A little"
        case 2: return "Mild"
        case 3: return "Moderate"
        case 4: return "Strong"
        case 5: return "Overwhelming"
        default: return ""
        }
    }

    /// Default follow-up: three days after writing, at 8:00 PM local time,
    /// matching the daily reminder's default hour.
    static func defaultFollowUpDate(from date: Date = .now) -> Date {
        let calendar = Calendar.current
        let day = calendar.date(byAdding: .day, value: 3, to: date) ?? date
        return calendar.date(bySettingHour: 20, minute: 0, second: 0, of: day) ?? day
    }
}

extension WorryEntry {
    static func openWorries(from worries: [WorryEntry]) -> [WorryEntry] {
        worries.filter { !$0.isClosed }.sorted { $0.createdAt > $1.createdAt }
    }

    static func closedWorries(from worries: [WorryEntry]) -> [WorryEntry] {
        worries.filter { $0.isClosed }.sorted { ($0.closedAt ?? $0.createdAt) > ($1.closedAt ?? $1.createdAt) }
    }

    /// Worries whose follow-up time has arrived and are ready to close.
    static func dueForFollowUp(from worries: [WorryEntry], now: Date = .now) -> [WorryEntry] {
        worries.filter { !$0.isClosed && $0.followUpDate <= now }
            .sorted { $0.followUpDate < $1.followUpDate }
    }
}
