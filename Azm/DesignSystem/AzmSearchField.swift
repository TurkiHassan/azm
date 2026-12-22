import SwiftUI

struct AzmSearchField: View {
    var placeholder: String
    @Binding var text: String
    @FocusState private var searching: Bool

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass").foregroundStyle(UF.muted)
            TextField(placeholder, text: $text)
                .autocorrectionDisabled()
                .font(AzmFont.body(15))
                .foregroundStyle(UF.ink)
                .focused($searching)
                .submitLabel(.search)
                .onSubmit { searching = false }
            if !text.isEmpty {
                Button {
                    text = ""
                    Feedback.play(.tap)
                } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(UF.muted)
                        .frame(width: AzmMetric.touchTarget, height: AzmMetric.touchTarget)
                }
                .accessibilityLabel(T("مسح البحث", "Clear search"))
            }
        }
        .padding(.horizontal, 14)
        .frame(minHeight: 52)
        .background(Capsule().fill(AzmColor.card.opacity(0.75)))
        .overlay(Capsule().strokeBorder(searching ? AzmColor.teal : UF.line, lineWidth: searching ? 1.5 : 0.75))
        .shadow(color: AzmColor.shadow.opacity(0.06), radius: 10, y: 5)
        .animation(UFMotion.snappy, value: searching)
    }
}
