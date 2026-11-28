import SwiftUI

struct RootView: View {
    @Environment(AzmStore.self) private var store
    @Environment(Router.self) private var router
    @Environment(PodcastPlayer.self) private var player
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Namespace private var zoom
    @State private var forceOnboarding = QA.page == "onboarding"

    var body: some View {
        @Bindable var router = router
        Group {
            if store.onboarded && !forceOnboarding {
                main
                    .transition(.opacity.combined(with: .scale(scale: 1.02)))
            } else {
                OnboardingView { forceOnboarding = false }
                    .transition(.opacity)
            }
        }
        .animation(reduceMotion ? .easeOut(duration: 0.2) : .smooth(duration: 0.6), value: store.onboarded)
        .onAppear {
            UFToastPresenter.shared.install()
            runQA()
        }
        .onOpenURL { url in openLink(url) }
    }

    /// Links from widgets and the Live Activity: azm://today, azm://session.
    private func openLink(_ url: URL) {
        guard store.onboarded else { return }
        if store.session != nil { router.showSession = true; return }
        guard url.host == "today" else { return }
        router.tab = .home
        if let r = store.todayRoutine ?? store.nextRoutine?.routine { router.path = [.routine(r.id)] }
    }

    private var main: some View {
        @Bindable var router = router
        @Bindable var player = player
        return NavigationStack(path: $router.path) {
            ZStack {
                ZStack {
                    switch router.tab {
                    case .home: HomeView()
                    case .workouts: WorkoutsView()
                    case .matches: MatchesView()
                    case .progress: ProgressScreen()
                    case .nutrition: NutritionView()
                    }
                }
                .id(router.tab)
                .transition(reduceMotion ? .opacity : .ufTab(edge: 0))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            // The dock (resume bar, podcast bar, tab bar) is a safe-area inset: every tab's scroll
            // ends above whatever the dock holds right now, with no per-screen estimate.
            .safeAreaInset(edge: .bottom, spacing: 0) {
                VStack(spacing: 10) {
                    if store.session != nil && !router.showSession {
                        ResumeBar()
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                    if player.episode != nil {
                        MiniPlayer()
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                    AzmTabBar(selection: $router.tab, tabs: AzmTab.allCases, icon: \.icon, title: \.title)
                }
            }
            .ignoresSafeArea(.keyboard, edges: .bottom)
            .animation(reduceMotion ? .easeOut(duration: 0.2) : .spring(response: 0.46, dampingFraction: 0.86), value: router.tab)
            .animation(.smooth, value: store.session == nil)
            .animation(.smooth, value: player.episode == nil)
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: Route.self) { route in
                destination(route)
                    .toolbar(.hidden, for: .navigationBar)
            }
        }
        .environment(\.ufZoom, zoom)
        .fullScreenCover(isPresented: $router.showSession) {
            SessionView()
                .environment(store)
                .environment(router)
                .environment(player)
                .presented()
        }
        .sheet(item: $router.finished) { workout in
            FinishView(workout: workout)
                .environment(store)
                .presented()
                .presentationDetents([.large])
                .presentationCornerRadius(34)
        }
        .sheet(isPresented: $player.showFull) {
            NowPlayingView()
                .environment(player)
                .presented()
                .presentationDetents([.large])
                .presentationCornerRadius(34)
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $router.showSettings) {
            SettingsView()
                .environment(store)
                .environment(router)
                .presented()
                .presentationDetents([.large])
                .presentationCornerRadius(34)
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $router.showLogFood) {
            LogFoodSheet()
                .environment(store)
                .presented()
                .presentationDetents([.medium, .large])
                .presentationCornerRadius(34)
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $router.showWeigh) {
            WeighSheet()
                .environment(store)
                .presented()
                .presentationDetents([.height(420)])
                .presentationCornerRadius(34)
                .presentationDragIndicator(.visible)
        }
    }

    @ViewBuilder
    private func destination(_ route: Route) -> some View {
        switch route {
        case .routine(let id):
            if let routine = store.routine(id) {
                RoutineDetailView(initial: routine)
                    .navigationTransition(.zoom(sourceID: "routine-\(id)", in: zoom))
            }
        case .exercise(let id):
            if let ex = Catalogue.exercise(id) { ExerciseDetailView(exercise: ex) }
        case .plans:
            PlansView()
        case .builder:
            PlanBuilderView()
        case .editRoutine(let routine):
            RoutineEditorView(original: routine)
        case .coach:
            CoachView()
        case .podcasts:
            PodcastsView()
        case .podcastShow(let show):
            PodcastShowView(show: show)
        }
    }

    private func runQA() {
        switch QA.page {
        case "session":
            if store.session == nil, let r = store.routine(QA.value("-routine") ?? "push") { store.startSession(r) }
            if QA.flag("-tick") { store.toggleSet(entry: 0, set: 0); store.toggleSet(entry: 0, set: 1) }
            router.showSession = true
        case "finish":
            router.finished = store.workouts.last
        default: break
        }
    }
}

/// When a session is running and its screen is closed: one bar to get back to it.
private struct ResumeBar: View {
    @Environment(AzmStore.self) private var store
    @Environment(Router.self) private var router

    var body: some View {
        Button {
            Feedback.play(.open)
            router.showSession = true
        } label: {
            HStack(spacing: 12) {
                Circle().fill(AzmColor.teal).frame(width: 9, height: 9)
                    .shadow(color: AzmColor.teal, radius: 4)
                    .symbolEffect(.pulse)
                VStack(alignment: .leading, spacing: 1) {
                    Text(T("تمرينك مستمر", "Workout in progress"))
                        .font(AzmFont.body(14, .semibold)).foregroundStyle(.white)
                    if let s = store.session, let r = store.routine(s.routineID) {
                        TimelineView(.periodic(from: .now, by: 1)) { _ in
                            Text(verbatim: "\(r.title) · \(Fmt.clock(Int(s.duration)))")
                                .font(AzmFont.body(12)).foregroundStyle(.white.opacity(0.75))
                        }
                    }
                }
                Spacer()
                Text(T("عودة", "Resume"))
                    .font(AzmFont.body(13, .bold)).foregroundStyle(AzmColor.tealDeep)
                    .padding(.horizontal, 14).frame(height: 32)
                    .background(Capsule().fill(.white))
            }
            .padding(.horizontal, 16)
            .frame(height: 58)
            .background(Capsule(style: .continuous).fill(Color(hex: 0x16302A)))
            .shadow(color: .black.opacity(0.2), radius: 14, y: 8)
        }
        .buttonStyle(UFPressStyle(scale: 0.97))
        .padding(.horizontal, 18)
    }
}
