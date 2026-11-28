import Foundation
#if canImport(FoundationModels)
import FoundationModels

// The coach runs on Apple's on-device language model (Foundation Models). It reads the user's log only
// through these tools, each answering from `CoachData`; it never writes anything. Changes it proposes
// (a plan) come back as a draft the user approves on screen.

@available(iOS 26.0, *)
struct RecentWorkoutsTool: Tool {
    let data: CoachData
    let name = "recentWorkouts"
    let description = "Lists the user's logged workout sessions with every set (weight×reps, ✗ = not done) for the last N days."
    @Generable struct Arguments {
        @Guide(description: "How many days back to look, 1 to 60", .range(1...60)) var days: Int
    }
    func call(arguments: Arguments) async throws -> String { data.recent(days: arguments.days) }
}

@available(iOS 26.0, *)
struct ExerciseProgressTool: Tool {
    let data: CoachData
    let name = "exerciseProgress"
    let description = "Shows one exercise's history: best set per session and estimated 1RM over time. Pass the exercise name in the user's words (Arabic or English)."
    @Generable struct Arguments {
        @Guide(description: "Exercise name, e.g. squat, bench press, سكوات, بنش برس") var exercise: String
    }
    func call(arguments: Arguments) async throws -> String { data.progress(of: arguments.exercise) }
}

@available(iOS 26.0, *)
struct OverviewTool: Tool {
    let data: CoachData
    let name = "planOverview"
    let description = "The user's name, current weekly plan, today's workout, progression rule, and work sets per muscle in the last 7 days."
    @Generable struct Arguments {}
    func call(arguments: Arguments) async throws -> String { data.overview }
}

@available(iOS 26.0, *)
struct RecordsTool: Tool {
    let data: CoachData
    let name = "personalRecords"
    let description = "The user's heaviest-weight personal records, newest first."
    @Generable struct Arguments {}
    func call(arguments: Arguments) async throws -> String { data.recordsText }
}

@available(iOS 26.0, *)
struct BodyNutritionTool: Tool {
    let data: CoachData
    let name = "bodyAndNutrition"
    let description = "Body weight trend and goal, and today's calories and macros against the goals."
    @Generable struct Arguments {}
    func call(arguments: Arguments) async throws -> String { data.bodyText }
}

/// A plan the coach drafts. Exercise ids are limited to the app's library, so every move is real.
@available(iOS 26.0, *)
@Generable
struct PlanDraft {
    @Guide(description: "A short name for the plan, in the user's language") var title: String
    @Guide(description: "One sentence on why this plan fits, in the user's language") var why: String
    @Guide(description: "The training days", .count(2...6)) var days: [DayDraft]
}

@available(iOS 26.0, *)
@Generable
struct DayDraft {
    @Guide(description: "Weekday: 1 Sunday, 2 Monday, 3 Tuesday, 4 Wednesday, 5 Thursday, 6 Friday, 7 Saturday", .range(1...7)) var weekday: Int
    @Guide(description: "A short name for the day, in the user's language") var name: String
    @Guide(description: "The moves for the day", .count(3...7)) var moves: [MoveDraft]
}

@available(iOS 26.0, *)
@Generable
struct MoveDraft {
    @Guide(description: "Exercise id from the library list", .anyOf(CoachLibrary.ids)) var id: String
    @Guide(description: "Working sets", .range(2...5)) var sets: Int
    @Guide(description: "Reps per set (for planks and cardio this means seconds/5)", .range(4...20)) var reps: Int
}

/// The library as the model sees it: id — English name — target, one per line.
enum CoachLibrary {
    static let ids: [String] = Catalogue.exercises.keys.sorted()
    static var lines: String {
        ids.compactMap { id in Catalogue.exercise(id).map { "\(id) — \($0.name) — \($0.target) — \($0.equipment)" } }.joined(separator: "\n")
    }
}

@available(iOS 26.0, *)
@MainActor
final class CoachEngine {
    private var session: LanguageModelSession
    let data: CoachData

    init(data: CoachData) {
        self.data = data
        session = Self.makeSession(data)
    }

    static func makeSession(_ data: CoachData) -> LanguageModelSession {
        let tools: [any Tool] = [OverviewTool(data: data), RecentWorkoutsTool(data: data), ExerciseProgressTool(data: data),
                                 RecordsTool(data: data), BodyNutritionTool(data: data)]
        return LanguageModelSession(tools: tools, instructions: """
        You are Azm's strength coach (عزم), inside the user's iPhone. Answer in \(data.arabic ? "Modern Standard Arabic" : "plain, simple English"), \
        short and concrete: at most 5 short sentences or up to 4 bullet points. Summarise; never list every session or repeat a phrase. Always call a tool before stating any number \
        about the user; never invent workouts, weights, dates or time spans, and quote the span the tool gives. If the data \
        contradicts the user's premise (e.g. they say a lift is stuck but the trend is rising), say so kindly first. \
        Write numbers with Western digits. If the data is missing, \
        say so. You may suggest changes (weights, sets, rest, exercise swaps) but the user applies them; say "you can" \
        rather than "I changed". No medical diagnosis: for pain or injury advise seeing a professional.
        """)
    }

    var isBusy: Bool { session.isResponding }

    /// Calm and short: a small model rambles and repeats at high temperature or with no length cap.
    static let options = GenerationOptions(temperature: 0.3, maximumResponseTokens: 320)

    /// The whole answer at once (used when it will be translated before showing).
    func answer(_ question: String) async throws -> String {
        try await session.respond(to: question, options: Self.options).content
    }

    /// Streams the answer; each value is the whole text so far.
    func ask(_ question: String) -> AsyncThrowingStream<String, Error> {
        let stream = session.streamResponse(to: question, options: Self.options)
        return AsyncThrowingStream { continuation in
            let task = Task {
                do {
                    for try await snapshot in stream { continuation.yield(snapshot.content) }
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    /// Starts over (after a context overflow, or when the user clears the chat).
    func reset() { session = Self.makeSession(data) }

    /// Drafts a weekly plan in a fresh session so the chat's context stays free.
    func draftPlan(days: Int, goal: String, equipment: String) async throws -> PlanDraft {
        let planner = LanguageModelSession(instructions: """
        You design weekly strength plans. Use only exercise ids from this library (id — name — target — equipment):
        \(CoachLibrary.lines)
        Balance push, pull and legs across the week, put big compound moves first, and leave a rest day between hard days when possible.
        Write names in \(data.arabic ? "Modern Standard Arabic" : "English").
        """)
        let prompt = "Make a \(days)-day plan. Goal: \(goal). Equipment: \(equipment). The user's recent training: \(data.overview)"
        return try await planner.respond(to: prompt, generating: PlanDraft.self, options: GenerationOptions(temperature: 0.5)).content
    }

    static func message(for error: Error) -> String {
        if let e = error as? LanguageModelSession.GenerationError {
            switch e {
            case .exceededContextWindowSize: return T("طالت المحادثة. بدأتُ محادثة جديدة، أعد سؤالك.", "The chat got too long. I started a new one; ask again.")
            case .guardrailViolation: return T("لا أستطيع الإجابة عن هذا السؤال.", "I can't answer that one.")
            case .unsupportedLanguageOrLocale: return T("النموذج على جهازك لا يدعم هذه اللغة بعد. جرّب الإنجليزية من الإعدادات.", "The on-device model doesn't support this language yet.")
            case .rateLimited: return T("النموذج مشغول، حاول بعد لحظات.", "The model is busy; try again in a moment.")
            default: break
            }
        }
        return T("تعذّرت الإجابة الآن. حاول مرة أخرى.", "Couldn't answer just now. Try again.")
    }
}
#endif

/// Whether the on-device model can run here, worded for the screen. Works on every iOS version.
enum CoachAvailability: Equatable {
    case ready, oldSystem, notEligible, turnedOff, downloading, unknown

    @MainActor static var current: CoachAvailability {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            switch SystemLanguageModel.default.availability {
            case .available: return .ready
            case .unavailable(.deviceNotEligible): return .notEligible
            case .unavailable(.appleIntelligenceNotEnabled): return .turnedOff
            case .unavailable(.modelNotReady): return .downloading
            default: return .unknown
            }
        }
        #endif
        return .oldSystem
    }

    /// Whether the model reads and writes the current language (checked at runtime: Apple adds languages over time).
    @MainActor static var speaksCurrentLanguage: Bool {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            return SystemLanguageModel.default.supportsLocale(Locale(identifier: isAR ? "ar" : "en"))
        }
        #endif
        return false
    }
}

#if canImport(FoundationModels)
@available(iOS 26.0, *)
enum FoundationModelsErrorCheck {
    typealias ErrorType = LanguageModelSession.GenerationError
    static func isOverflow(_ e: ErrorType) -> Bool {
        if case .exceededContextWindowSize = e { return true }
        return false
    }
}
#endif
