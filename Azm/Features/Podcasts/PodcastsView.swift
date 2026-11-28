import SwiftUI

/// Podcasts to train to: shelves of sport, football, fitness and mindset shows, and a search
/// over Apple's whole free directory.
struct PodcastsView: View {
    @Environment(Router.self) private var router
    @Environment(PodcastPlayer.self) private var player
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    /// What the last finished search returned, and for which words. Shown only while the field
    /// still holds those words, so a new query never shows the old one's results.
    @State private var results: (term: String, shows: [PodcastShow])?
    @State private var searchFailed: String?
    @State private var searching = false
    @State private var shelves: [String: [PodcastShow]] = [:]
    @State private var failed = false
    @State private var shown = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                header.padding(.horizontal, AzmMetric.gutter).ufRise(shown)
                searchField.padding(.horizontal, AzmMetric.gutter).ufLift(shown, delay: 0.05)
                if query.trimmingCharacters(in: .whitespaces).isEmpty {
                    ForEach(Array(PodcastDirectory.shelves.enumerated()), id: \.element.id) { i, shelf in
                        ShelfRow(title: shelf.title, shows: shelves[shelf.id]) { router.open(.podcastShow($0)) }
                            .ufLift(shown, delay: 0.08 + UFMotion.stagger(i))
                    }
                    if failed { offline }
                } else {
                    searchResults.padding(.horizontal, AzmMetric.gutter)
                }
            }
            .padding(.top, 8)
            .padding(.bottom, 40)
        }
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.immediately)
        .background(AzmBackground())
        .qaInsets()
        .onFirstAppear { shown = true }
        .task { await loadShelves() }
        .task(id: query) { await search() }
    }

    private var header: some View {
        HStack(spacing: 12) {
            SoftIconButton(symbol: "chevron.backward", label: T("رجوع", "Back")) { dismiss() }
            VStack(alignment: .leading, spacing: 0) {
                Text(T("بودكاست", "Podcasts")).font(AzmFont.display(22, .bold)).foregroundStyle(UF.ink)
                    .accessibilityAddTraits(.isHeader)
                Text(T("استمع بين المجموعات، يكمل في الخلفية", "Listen between sets, keeps playing in the background"))
                    .font(AzmFont.body(12)).foregroundStyle(UF.muted).lineLimit(1).minimumScaleFactor(0.85)
            }
            Spacer()
        }
    }

    private var searchField: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass").foregroundStyle(UF.muted)
            TextField(T("ابحث عن برنامج", "Search shows"), text: $query)
                .font(AzmFont.body(15))
                .submitLabel(.search)
                .autocorrectionDisabled()
            if !query.isEmpty {
                Button { query = "" } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(UF.muted)
                }
                .accessibilityLabel(T("مسح", "Clear"))
            }
        }
        .padding(.horizontal, 14)
        .frame(height: 48)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(AzmColor.card.opacity(0.85)))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(UF.line, lineWidth: 0.75))
    }

    private var term: String { query.trimmingCharacters(in: .whitespaces) }

    @ViewBuilder
    private var searchResults: some View {
        let current = results?.term == term ? results?.shows : nil
        if searchFailed == term {
            Button { Task { await search(debounce: false) } } label: {
                Label(T("تعذّر البحث، أعد المحاولة", "Search failed. Try again"), systemImage: "wifi.exclamationmark")
                    .font(AzmFont.body(14, .medium)).foregroundStyle(AzmColor.coralText)
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .padding(.vertical, 28)
        } else if current == nil {
            ProgressView().frame(maxWidth: .infinity).padding(.vertical, 40)
        } else if let current, current.isEmpty {
            Text(T("لا نتائج", "No results"))
                .font(AzmFont.body(14)).foregroundStyle(UF.muted)
                .frame(maxWidth: .infinity).padding(.vertical, 40)
        } else if let current {
            VStack(spacing: 10) {
                ForEach(current) { show in
                    Button { router.open(.podcastShow(show)) } label: {
                        HStack(spacing: 12) {
                            Artwork(url: show.artwork, size: 60, local: show.cover)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(show.title).font(AzmFont.body(15, .semibold)).foregroundStyle(UF.ink).lineLimit(2)
                                Text(show.author).font(AzmFont.body(12)).foregroundStyle(UF.muted).lineLimit(1)
                            }
                            Spacer(minLength: 4)
                            Image(systemName: "chevron.forward").font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(UF.muted)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .softCard(padding: 10, radius: 16)
                    }
                    .buttonStyle(UFPressStyle(scale: 0.98))
                }
            }
        }
    }

    private var offline: some View {
        Button {
            Task { await loadShelves() }
        } label: {
            Label(T("تعذّر الاتصال، أعد المحاولة", "Couldn't connect. Try again"), systemImage: "wifi.exclamationmark")
                .font(AzmFont.body(14, .medium))
                .foregroundStyle(AzmColor.coralText)
                .frame(maxWidth: .infinity, minHeight: 44)
        }
    }

    private func loadShelves() async {
        failed = false
        await withTaskGroup(of: (String, [PodcastShow]?).self) { group in
            for shelf in PodcastDirectory.shelves where shelves[shelf.id] == nil {
                group.addTask { (shelf.id, try? await PodcastDirectory.shelf(shelf)) }
            }
            for await (id, shows) in group {
                if let shows { shelves[id] = shows } else { failed = true }
            }
        }
    }

    private func search(debounce: Bool = true) async {
        let term = self.term
        guard !term.isEmpty else { results = nil; searchFailed = nil; return }
        if debounce {
            try? await Task.sleep(for: .milliseconds(350)) // wait for the typing to pause
            guard !Task.isCancelled else { return }
        }
        searching = true
        defer { searching = false }
        searchFailed = nil
        do {
            let found = try await PodcastDirectory.search(term)
            guard !Task.isCancelled else { return }
            results = (term, found)
        } catch {
            guard !Task.isCancelled else { return }
            searchFailed = term
        }
    }
}

private struct ShelfRow: View {
    var title: String
    var shows: [PodcastShow]?
    var open: (PodcastShow) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: title).padding(.horizontal, AzmMetric.gutter)
            ScrollView(.horizontal) {
                HStack(alignment: .top, spacing: 12) {
                    if let shows {
                        ForEach(shows) { show in
                            Button { open(show) } label: {
                                VStack(alignment: .leading, spacing: 6) {
                                    Artwork(url: show.artwork, size: 128, radius: 18, local: show.cover)
                                        .shadow(color: AzmColor.shadow.opacity(0.12), radius: 10, y: 6)
                                    Text(show.title)
                                        .font(AzmFont.body(13, .semibold)).foregroundStyle(UF.ink)
                                        .lineLimit(2).multilineTextAlignment(.leading)
                                    Text(show.author)
                                        .font(AzmFont.body(11)).foregroundStyle(UF.muted).lineLimit(1)
                                }
                                .frame(width: 128, alignment: .leading)
                            }
                            .buttonStyle(UFPressStyle(scale: 0.96))
                        }
                    } else {
                        ForEach(0..<4, id: \.self) { _ in
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .fill(AzmColor.track)
                                .frame(width: 128, height: 128)
                        }
                    }
                }
                .padding(.horizontal, AzmMetric.gutter)
                .padding(.bottom, 8)
            }
            .scrollIndicators(.hidden)
            // Rebuilt when the shows arrive: a right-to-left scroll view that grows after it
            // appears can otherwise open at its far end.
            .id(shows?.count ?? 0)
        }
    }
}
