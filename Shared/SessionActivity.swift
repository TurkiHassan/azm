import ActivityKit
import AppIntents
import Foundation

/// The running workout on the Lock Screen and in the Dynamic Island: elapsed time while you lift,
/// a countdown with −15 / +15 / skip while you rest.
struct SessionActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var restEnds: Date?
        var restTotal: Int
        var exercise: String
        var detail: String          // e.g. "70 kg × 8 · set 2 of 4"
        var done: Int
        var total: Int
        /// The picture of the next set's load. Optional so an activity started by an earlier version still decodes.
        var art: String? = nil
    }

    var routine: String
    var started: Date
    var arabic: Bool
}

/// Hooks the app fills in at launch; Live Activity buttons call them inside the app's process.
@MainActor
enum RestBridge {
    static var adjust: ((Int) -> Void)?
    static var skip: (() -> Void)?
}

struct AddRestIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Add 15 seconds of rest"
    @Parameter(title: "Seconds") var seconds: Int
    init() { seconds = 15 }
    init(seconds: Int) { self.seconds = seconds }
    func perform() async throws -> some IntentResult {
        await MainActor.run { RestBridge.adjust?(seconds) }
        return .result()
    }
}

struct SkipRestIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Skip rest"
    init() {}
    func perform() async throws -> some IntentResult {
        await MainActor.run { RestBridge.skip?() }
        return .result()
    }
}
