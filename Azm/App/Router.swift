import SwiftUI
import Observation

enum AzmTab: String, CaseIterable, Hashable {
    case home, workouts, matches, progress, nutrition

    var icon: String {
        switch self {
        case .home: "house"
        case .workouts: "dumbbell"
        case .matches: "sportscourt"
        case .progress: "chart.bar"
        case .nutrition: "carrot"
        }
    }

    var title: String {
        switch self {
        case .home: T("الرئيسية", "Home")
        case .workouts: T("التمارين", "Workouts")
        case .matches: T("المباريات", "Matches")
        case .progress: T("التقدّم", "Progress")
        case .nutrition: T("التغذية", "Nutrition")
        }
    }
}

enum Route: Hashable {
    case history, records, day(Date), recap(UUID)
    case routine(String)
    case exercise(String)
    case plans
    case builder
    case editRoutine(Routine)
    case coach
    case podcasts
    case podcastShow(PodcastShow)
}

@MainActor
@Observable
final class Router {
    var tab: AzmTab = .home
    var path: [Route] = []
    var showSettings = false
    var showLogFood = false
    var showWeigh = false
    var showSession = false
    var pendingSummary: Workout?
    var finished: Workout?
    var zoomSource: String?

    init() {
        switch QA.page {
        case "workouts", "library": tab = .workouts
        case "progress": tab = .progress
        case "history": path = [.history]
        case "records": path = [.records]
        case "matches": tab = .matches
        case "podcasts": path = [.podcasts]
        case "nutrition": tab = .nutrition
        case "routine": path = [.routine(QA.value("-routine") ?? "push")]
        case "exercise": path = [.exercise(QA.value("-exercise") ?? "0025")]
        case "plans": path = [.plans]
        case "builder": path = [.builder]
        case "coach": path = [.coach]
        case "editor": path = [.editRoutine(Catalogue.routine(QA.value("-routine") ?? "push")!)]
        case "settings": showSettings = true
        case "logfood": tab = .nutrition; showLogFood = true
        case "weigh": tab = .progress; showWeigh = true
        default: break
        }
    }

    func open(_ route: Route) {
        Feedback.play(.open)
        path.append(route)
    }

    func back(from route: Route) {
        guard path.last == route else { return }
        path.removeLast()
    }
}
