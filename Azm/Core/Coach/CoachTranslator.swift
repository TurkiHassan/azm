import Foundation
#if canImport(Translation)
import Translation
#endif

/// Apple's on-device translation, used when the on-device model doesn't speak Arabic yet: the question
/// goes in as English, the answer comes back as Arabic. Nothing leaves the phone either way.
@MainActor
final class CoachTranslator {
    enum State { case notNeeded, ready, needsDownload, unavailable }

    static let shared = CoachTranslator()
    private let ar = Locale.Language(identifier: "ar")
    private let en = Locale.Language(identifier: "en")

    /// Whether Arabic answers should go through translation, and whether that can run now.
    func state() async -> State {
        guard isAR, !CoachAvailability.speaksCurrentLanguage else { return .notNeeded }
        #if canImport(Translation)
        if #available(iOS 26.0, *) {
            switch await LanguageAvailability().status(from: en, to: ar) {
            case .installed: return .ready
            case .supported: return .needsDownload
            default: return .unavailable
            }
        }
        #endif
        return .unavailable
    }

    func toEnglish(_ text: String) async throws -> String { try await translate(text, from: ar, to: en) }
    func toArabic(_ text: String) async throws -> String { try await translate(text, from: en, to: ar) }

    private func translate(_ text: String, from: Locale.Language, to: Locale.Language) async throws -> String {
        #if canImport(Translation)
        if #available(iOS 26.0, *) {
            let session = TranslationSession(installedSource: from, target: to)
            return try await session.translate(text).targetText
        }
        #endif
        return text
    }
}
