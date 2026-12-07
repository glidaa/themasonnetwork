import SwiftUI

struct HomeView: View {
    @State private var model = HomeViewModel()
    @State private var article: ArticleLink?

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            VStack(spacing: 0) {
                header
                if let notice = model.notice {
                    NoticeBanner(notice: notice) { Task { await model.refresh() } }
                }
                content
                footer
            }
            .foregroundStyle(.white)
        }
        .task { await model.loadIfNeeded() }
        .sheet(item: $article) { link in
            SafariView(url: link.url)
                .ignoresSafeArea()
        }
    }

    @ViewBuilder
    private var content: some View {
        if model.jokes.isEmpty {
            ProgressView("Loading headlines…")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            VStack(spacing: 0) {
                NewsTickerView(jokes: model.jokes, currentIndex: Binding(
                    get: { model.currentIndex },
                    set: { model.show($0) }
                ))
                .padding(.vertical, 4)
                if let joke = model.currentJoke {
                    JokeCardView(
                        joke: joke,
                        position: model.currentIndex,
                        count: model.jokes.count,
                        onPrevious: model.showPrevious,
                        onNext: model.showNext,
                        onOpenArticle: {
                            if let url = joke.url { article = ArticleLink(url: url) }
                        },
                        onRefresh: { await model.refresh() }
                    )
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                }
            }
        }
    }

    private var header: some View {
        Text("The Mason Network")
            .font(Theme.mono(.title, weight: .bold))
            .accessibilityAddTraits(.isHeader)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(Theme.brand.ignoresSafeArea(edges: .top))
    }

    private var footer: some View {
        Text(verbatim: "©\(Calendar.current.component(.year, from: Date())) Michael Castleman")
            .font(Theme.mono(.footnote))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
            .background(Color.black.ignoresSafeArea(edges: .bottom))
    }
}

private struct ArticleLink: Identifiable {
    let url: URL

    var id: String { url.absoluteString }
}

#Preview {
    HomeView()
}
