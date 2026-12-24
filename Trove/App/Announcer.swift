import Accessibility
import Foundation

/// Tells someone using VoiceOver what the screen has just begun to say.
protocol Announcer {
    func announce(_ sentence: String)
}

struct VoiceOverAnnouncer: Announcer {
    /// At high priority, or the name of the button just tapped cuts it off.
    func announce(_ sentence: String) {
        var words = AttributedString(sentence)
        words.accessibilitySpeechAnnouncementPriority = .high
        AccessibilityNotification.Announcement(words).post()
    }
}
