import SwiftUI

/// The way into podcasts: something to listen to between sets.
struct ListenCard: View {
    @Environment(Router.self) private var router

    var body: some View {
        Button { router.open(.podcasts) } label: {
            HStack(spacing: 12) {
                IconTile(symbol: "headphones", tint: .white, fill: AzmColor.lilac, size: 44)
                VStack(alignment: .leading, spacing: 2) {
                    Text(T("استمع وأنت تتمرّن", "Listen while you train")).font(AzmFont.body(15, .bold)).foregroundStyle(UF.ink)
                    Text(T("رياضة، تاريخ، تعلّم الإنجليزية، والذكاء الاصطناعي. يكمل في الخلفية.", "Sport, history, English and AI podcasts that keep playing in the background."))
                        .font(AzmFont.body(12)).foregroundStyle(UF.muted)
                        .lineLimit(2).fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 4)
                Image(systemName: "chevron.forward").font(.system(size: 13, weight: .semibold)).foregroundStyle(UF.muted)
            }
            .softCard(padding: 14, radius: 16)
        }
        .buttonStyle(UFPressStyle(scale: 0.98))
    }
}
