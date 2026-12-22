import SwiftUI
import Translation
import UIKit

/// The coach: Apple's on-device model, reading your log through tools. Nothing leaves the phone.
struct CoachView: View {
    @Environment(AzmStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var availability = CoachAvailability.current
    @State private var messages: [Message] = []
    @State private var input = ""
    @State private var engine: AnyObject?
    @State private var streaming = false
    /// The reply being written. New chat and leaving the screen cancel it, so a late token can't
    /// land in a conversation that no longer has its message.
    @State private var reply: Task<Void, Never>?
    @State private var drafting = false
    @State private var translation: CoachTranslator.State = .notNeeded
    @State private var downloadConfig: TranslationSession.Configuration?
    @FocusState private var typing: Bool

    /// Talk to the model in English and translate on the device (Arabic UI, model without Arabic).
    private var bridging: Bool { translation == .ready }

    struct Message: Identifiable, Equatable {
        let id = UUID()
        var fromUser: Bool
        var text: String
        var failed = false
    }

    private var suggestions: [String] {
        [T("كيف كان أسبوعي؟", "How was my week?"),
         T("لماذا لم يرتفع وزن السكوات؟", "Why isn't my squat going up?"),
         T("أي عضلة أهملتها هذا الأسبوع؟", "Which muscle did I neglect this week?"),
         T("هل بروتيني اليوم كافٍ؟", "Is my protein enough today?")]
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            if availability == .ready {
                chat
            } else {
                ScrollView { unavailable.padding(AzmMetric.gutter) }.scrollIndicators(.hidden)
            }
        }
        .background(AzmBackground(tone: .cool))
        .qaInsets()
        .onAppear { availability = CoachAvailability.current }
        .onDisappear { reply?.cancel() }
        .task { translation = await CoachTranslator.shared.state() }
        .translationTask(downloadConfig) { session in
            try? await session.prepareTranslation()
            translation = await CoachTranslator.shared.state()
            engine = nil
        }
        .sheet(isPresented: $drafting) {
            PlanDraftSheet(bridging: bridging)
                .environment(store)
                .presented()
                .presentationDetents([.large])
                .presentationCornerRadius(34)
                .presentationDragIndicator(.visible)
        }
    }

    private var header: some View {
        HStack(spacing: 12) {
            SoftIconButton(symbol: "chevron.backward", label: T("رجوع", "Back")) { dismiss() }
            VStack(alignment: .leading, spacing: 1) {
                Text(T("مدرّبك", "Your coach")).font(AzmFont.display(20, .bold)).foregroundStyle(UF.ink)
                Label(T("على جهازك · بياناتك لا تغادره", "On your phone · your data stays here"), systemImage: "lock.fill")
                    .font(AzmFont.body(11)).foregroundStyle(UF.muted)
            }
            Spacer()
            if availability == .ready && !messages.isEmpty {
                SoftIconButton(symbol: "arrow.counterclockwise", label: T("محادثة جديدة", "New chat")) { newChat() }
            }
        }
        .padding(.horizontal, AzmMetric.gutter)
        .padding(.vertical, 8)
    }

    // MARK: Chat

    private var chat: some View {
        VStack(spacing: 0) {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        languageNote
                        if messages.isEmpty { intro }
                        ForEach(messages) { m in
                            if !(m.text.isEmpty && !m.fromUser) { bubble(m).id(m.id) }
                        }
                        if streaming, messages.last?.text.isEmpty == true {
                            ThinkingDots().padding(.leading, 6)
                        }
                    }
                    .padding(.horizontal, AzmMetric.gutter)
                    .padding(.vertical, 8)
                }
                .scrollIndicators(.hidden)
                .scrollDismissesKeyboard(.interactively)
                .onChange(of: messages.last?.text) { _, _ in
                    if let id = messages.last?.id { withAnimation(.easeOut(duration: 0.2)) { proxy.scrollTo(id, anchor: .bottom) } }
                }
            }
            inputBar
        }
    }

    @ViewBuilder private var languageNote: some View {
        switch translation {
        case .ready:
            Label(T("نموذج Apple لا يدعم العربية بعد، فيفكّر المدرّب بالإنجليزية ويُترجم لك على جهازك.",
                    "Apple's model doesn't speak this language yet; answers are translated on your phone."), systemImage: "character.bubble")
                .font(AzmFont.body(12)).foregroundStyle(UF.muted)
                .softCard(padding: 12, radius: 14)
        case .needsDownload:
            VStack(alignment: .leading, spacing: 10) {
                Label(T("نموذج Apple لا يدعم العربية بعد. حمّل لغة الترجمة مرة واحدة ليجيبك المدرّب بعربية سليمة، على جهازك.",
                        "Download the translation language once so the coach can answer in Arabic, on your phone."), systemImage: "character.bubble")
                    .font(AzmFont.body(12)).foregroundStyle(UF.ink)
                Button {
                    downloadConfig = .init(source: Locale.Language(identifier: "en"), target: Locale.Language(identifier: "ar"))
                } label: { Text(T("تحميل لغة الترجمة", "Download translation")) }
                .buttonStyle(AzmButtonStyle(tone: .teal, height: 44))
            }
            .softCard(padding: 12, radius: 14)
        case .unavailable:
            Label(T("نموذج Apple على جهازك لا يدعم العربية بعد، فقد تأتي الإجابات ضعيفة. للأفضل بدّل لغة التطبيق إلى الإنجليزية.",
                    "Apple's on-device model may not support this language yet."), systemImage: "globe")
                .font(AzmFont.body(12)).foregroundStyle(AzmColor.coralText)
                .softCard(padding: 12, radius: 14)
        case .notNeeded:
            EmptyView()
        }
    }

    private var intro: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                IconTile(symbol: "sparkles", tint: AzmColor.onAccent, fill: AzmColor.tealDeep, size: 46)
                Text(T("أقرأ تمارينك وأوزانك وأرقامك القياسية وغذاءك من سجلك، وأجيب منها.",
                       "I read your workouts, weights, records and food from your log, and answer from them."))
                    .font(AzmFont.body(14)).foregroundStyle(UF.ink)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity)
            .softCard(padding: 14)
            Button { drafting = true } label: {
                Label(T("اقترح لي خطة أسبوعية", "Draft me a weekly plan"), systemImage: "calendar.badge.plus")
            }
            .buttonStyle(.azm)
            FlowLayout(spacing: 8) {
                ForEach(suggestions, id: \.self) { s in
                    Button { send(s) } label: {
                        Text(s).font(AzmFont.body(13, .medium)).foregroundStyle(UF.ink)
                            .padding(.horizontal, 14).padding(.vertical, 10)
                            .background(Capsule().fill(AzmColor.card.opacity(0.85)))
                            .overlay(Capsule().strokeBorder(Color.white.opacity(0.8), lineWidth: 0.75))
                    }
                    .buttonStyle(UFPressStyle(scale: 0.96))
                }
            }
        }
    }

    private func bubble(_ m: Message) -> some View {
        HStack {
            if m.fromUser { Spacer(minLength: 40) }
            Text(m.fromUser ? AttributedString(m.text) : Self.render(m.text))
                .font(AzmFont.body(15)).lineSpacing(4)
                .foregroundStyle(m.fromUser ? AzmColor.onAccent : (m.failed ? AzmColor.coralText : UF.ink))
                .textSelection(.enabled)
                .padding(.horizontal, 14).padding(.vertical, 10)
                .background {
                    if m.fromUser {
                        RoundedRectangle(cornerRadius: 18, style: .continuous).fill(AzmColor.tealDeep)
                    } else {
                        RoundedRectangle(cornerRadius: 18, style: .continuous).fill(AzmColor.card.opacity(0.9))
                            .shadow(color: AzmColor.shadow.opacity(0.08), radius: 8, y: 4)
                    }
                }
            if !m.fromUser { Spacer(minLength: 40) }
        }
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }

    /// The model writes light markdown: bullets become "•", **bold** and *italics* render.
    static func render(_ text: String) -> AttributedString {
        let lines = text.components(separatedBy: "\n").map { line -> String in
            let t = line.trimmingCharacters(in: .whitespaces)
            for p in ["* ", "- ", "• "] where t.hasPrefix(p) { return "• " + t.dropFirst(p.count) }
            return line
        }
        let joined = lines.joined(separator: "\n")
        return (try? AttributedString(markdown: joined, options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace)))
            ?? AttributedString(joined)
    }

    private var inputBar: some View {
        HStack(spacing: 10) {
            TextField(T("اسأل مدرّبك…", "Ask your coach…"), text: $input, axis: .vertical)
                .font(AzmFont.body(15)).foregroundStyle(UF.ink)
                .lineLimit(1...4)
                .focused($typing)
                .submitLabel(.send)
                .onSubmit { send(input) }
                .padding(.horizontal, 16).padding(.vertical, 12)
                .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(AzmColor.card.opacity(0.9)))
            Button { send(input) } label: {
                Image(systemName: streaming ? "ellipsis" : "arrow.up")
                    .font(.system(size: 16, weight: .bold)).foregroundStyle(canSend ? AzmColor.onAccent : .white)
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(canSend ? AzmColor.tealDeep : UF.muted.opacity(0.35)))
                    .symbolEffect(.pulse, isActive: streaming)
            }
            .disabled(!canSend)
            .accessibilityLabel(T("إرسال", "Send"))
        }
        .padding(.horizontal, AzmMetric.gutter)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial)
    }

    private var canSend: Bool { !streaming && !input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    private func send(_ text: String) {
        let q = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty, !streaming else { return }
        input = ""
        Feedback.play(.tap)
        let pending = Message(fromUser: false, text: "")
        withAnimation(.snappy) {
            messages.append(Message(fromUser: true, text: q))
            messages.append(pending)
        }
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            let engine = (self.engine as? CoachEngine) ?? CoachEngine(data: CoachData(store: store, arabic: bridging ? false : isAR))
            self.engine = engine
            streaming = true
            let bridge = bridging
            reply = Task {
                do {
                    if bridge {
                        // English in, English out, Arabic shown: the model is stronger in a language it supports.
                        let english = try await CoachTranslator.shared.toEnglish(q)
                        let answer = try await engine.answer(english)
                        let arabic = (try? await CoachTranslator.shared.toArabic(answer)) ?? answer
                        guard !Task.isCancelled else { return }
                        withAnimation(.snappy) { update(pending.id) { $0.text = arabic } }
                    } else {
                        for try await text in engine.ask(q) {
                            guard !Task.isCancelled else { return }
                            update(pending.id) { $0.text = text }
                        }
                    }
                    Feedback.play(.pluck)
                } catch {
                    guard !Task.isCancelled else { return }
                    update(pending.id) {
                        $0.text = CoachEngine.message(for: error)
                        $0.failed = true
                    }
                    if case LanguageModelSessionErrorBox.overflow = LanguageModelSessionErrorBox(error) { engine.reset() }
                }
                streaming = false
            }
        }
        #endif
    }

    /// Changes one message if it is still in the conversation.
    private func update(_ id: UUID, _ change: (inout Message) -> Void) {
        guard let i = messages.firstIndex(where: { $0.id == id }) else { return }
        change(&messages[i])
    }

    private func newChat() {
        Feedback.play(.close)
        reply?.cancel()
        reply = nil
        streaming = false
        withAnimation(.snappy) { messages = [] }
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) { engine = CoachEngine(data: CoachData(store: store, arabic: bridging ? false : isAR)) }
        #endif
    }

    // MARK: Unavailable

    private var unavailable: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 10) {
                IconTile(symbol: "sparkles", tint: AzmColor.onAccent, fill: AzmColor.tealDeep, size: 52)
                Text(unavailableTitle).font(AzmFont.display(22, .bold)).foregroundStyle(UF.ink)
                Text(unavailableBody).font(AzmFont.body(14)).foregroundStyle(UF.muted).lineSpacing(4)
                    .fixedSize(horizontal: false, vertical: true)
                if availability == .turnedOff, let url = URL(string: UIApplication.openSettingsURLString) {
                    Link(destination: url) { Text(T("افتح الإعدادات", "Open Settings")) }
                        .buttonStyle(.azm)
                }
                if availability == .downloading {
                    Button { availability = CoachAvailability.current } label: { Text(T("تحقّق مرة أخرى", "Check again")) }
                        .buttonStyle(.azmQuiet)
                }
            }
            .softCard(padding: 18, lifted: true)
            Text(T("ما يفعله المدرّب حين يعمل", "What the coach does")).font(AzmFont.display(17, .bold)).foregroundStyle(UF.ink)
            ForEach([("chart.line.uptrend.xyaxis", T("يقرأ تقدّم كل تمرين ويشرح لماذا ثبت الوزن", "Reads each lift's progress and explains a stall")),
                     ("figure.strengthtraining.traditional", T("يرى العضلات التي أهملتها هذا الأسبوع", "Spots muscles you've skipped this week")),
                     ("calendar.badge.plus", T("يكتب لك خطة أسبوعية تعتمدها بنقرة", "Drafts a weekly plan you approve in one tap")),
                     ("fork.knife", T("يقارن غذاءك اليوم بأهدافك", "Checks today's food against your goals"))], id: \.1) { item in
                HStack(spacing: 12) {
                    IconTile(symbol: item.0, tint: AzmColor.tealDeep, fill: AzmColor.tealSoft, size: 38)
                    Text(item.1).font(AzmFont.body(14)).foregroundStyle(UF.ink)
                    Spacer(minLength: 0)
                }
            }
        }
    }

    private var unavailableTitle: String {
        switch availability {
        case .notEligible: T("جوالك لا يدعم المدرّب", "This iPhone can't run the coach")
        case .turnedOff: T("فعّل Apple Intelligence", "Turn on Apple Intelligence")
        case .downloading: T("النموذج يُجهَّز", "The model is getting ready")
        case .oldSystem: T("يحتاج iOS 26", "Needs iOS 26")
        default: T("المدرّب غير متاح الآن", "The coach isn't available right now")
        }
    }

    private var unavailableBody: String {
        switch availability {
        case .notEligible: T("المدرّب يعمل بنموذج Apple الذكي على الجهاز نفسه، فلا تغادر بياناتك جوالك. يحتاج جهازًا يدعم Apple Intelligence، مثل iPhone 15 Pro أو أحدث.",
                             "The coach runs on Apple's on-device model, so your data never leaves the phone. It needs an Apple Intelligence iPhone (iPhone 15 Pro or later).")
        case .turnedOff: T("جوالك يدعم المدرّب. فعّل Apple Intelligence من الإعدادات ← Apple Intelligence وSiri، ثم عُد إلى هنا.",
                           "Your iPhone supports the coach. Turn on Apple Intelligence in Settings → Apple Intelligence & Siri, then come back.")
        case .downloading: T("يُنزِّل الجهاز نموذج Apple في الخلفية. أبقِ الجوال على الشحن والواي فاي قليلًا.",
                             "Your iPhone is downloading Apple's model in the background. Keep it on Wi-Fi and power for a while.")
        case .oldSystem: T("حدّث جوالك إلى iOS 26 أو أحدث ليعمل المدرّب.", "Update to iOS 26 or later to use the coach.")
        default: T("حاول لاحقًا.", "Try again later.")
        }
    }
}

/// Three soft dots while the first words arrive.
private struct ThinkingDots: View {
    @State private var on = false
    var body: some View {
        HStack(spacing: 5) {
            ForEach(0..<3) { i in
                Circle().fill(AzmColor.teal).frame(width: 7, height: 7)
                    .opacity(on ? 1 : 0.3)
                    .animation(.easeInOut(duration: 0.6).repeatForever().delay(Double(i) * 0.18), value: on)
            }
        }
        .padding(.horizontal, 14).padding(.vertical, 12)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(AzmColor.card.opacity(0.9)))
        .onAppear { on = true }
        .accessibilityLabel(T("المدرّب يكتب", "Coach is typing"))
    }
}

/// Tells a context overflow apart from other errors without importing the framework at the call site.
enum LanguageModelSessionErrorBox {
    case overflow, other
    init(_ error: Error) {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *), let e = error as? FoundationModelsErrorCheck.ErrorType, FoundationModelsErrorCheck.isOverflow(e) {
            self = .overflow; return
        }
        #endif
        self = .other
    }
}
