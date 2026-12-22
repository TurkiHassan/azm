import SwiftUI

@main
struct AzmApp: App {
    @State private var store: AzmStore
    @State private var router = Router()
    @State private var steps = StepCounter()
    @State private var podcasts = PodcastPlayer()

    init() {
        AzmTheme.configureWorld()
        let locale = Locale_.shared // resolve the language (and -lang) before any default copy is chosen
        locale.onAppearanceChange = { AzmTheme.apply(appearance: $0) }
        AzmTheme.apply(appearance: locale.effectiveAppearance)
        KitSound.shared.palette = AzmTheme.soundPalette
        _store = State(initialValue: AzmStore())
    }

    @Environment(\.scenePhase) private var phase

    var body: some Scene {
        WindowGroup {
            KitRoot(scheme: nil) {
                RootView()
                    .environment(store)
                    .environment(router)
                    .environment(steps)
                    .environment(podcasts)
                    .tint(AzmColor.tealDeep)
                    // QA: `-width 320` narrows the app to the owner's Display Zoom width on any simulator.
                    .frame(maxWidth: QA.value("-width").flatMap(Double.init).map { CGFloat($0) } ?? .infinity)
                    .frame(maxWidth: .infinity)
                    .background(Color.black.ignoresSafeArea())
                    .onAppear(perform: wire)
                    .onChange(of: phase) { _, p in
                        if p == .active { steps.refresh(useHealth: store.healthOn) }
                        if p == .background { store.saveNow() } // don't leave an edit in the debounce
                        WidgetBridge.publish(store, steps: steps)
                    }
                    .onChange(of: steps.today) { _, _ in WidgetBridge.publish(store, steps: steps) }
            }
        }
    }

    /// Connects the services that live outside SwiftUI: notifications, the widget snapshot, Live Activity buttons.
    private func wire() {
        Reminders.shared.install()
        Pictures.prewarm(store.allRoutines.flatMap { [$0.image, $0.header] } + ["hero-lunge", "avatar"])
        store.onSaved = { [store, steps] in WidgetBridge.publish(store, steps: steps) }
        RestBridge.adjust = { [store] s in store.adjustRest(by: s) }
        RestBridge.skip = { [store] in store.skipRest() }
        if store.session != nil {
            LiveSession.shared.resume(store)
            store.restDidChange() // re-arm the rest alert for a restored rest (or clear a stale one)
        } else {
            LiveSession.shared.cleanUp(hasSession: false)
        }
        Reminders.shared.reschedule(store)
        WidgetBridge.publish(store, steps: steps)
    }
}
