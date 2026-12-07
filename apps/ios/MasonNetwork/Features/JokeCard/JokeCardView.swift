import SwiftUI

/// The selected headline: its title, the joke about it, and controls for
/// stepping through headlines or opening the source article. The text scrolls
/// on its own so the controls stay in reach however long a headline is.
struct JokeCardView: View {
    let joke: Joke
    let position: Int
    let count: Int
    let onPrevious: () -> Void
    let onNext: () -> Void
    let onOpenArticle: () -> Void
    let onRefresh: () async -> Void

    private var isPreviousEnabled: Bool { position > 0 }
    private var isNextEnabled: Bool { position < count - 1 }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            headlineText
            controls
        }
        .padding(20)
        .frame(maxWidth: 600, maxHeight: 560, alignment: .topLeading)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 15, style: .continuous))
        .shadow(color: .black.opacity(0.2), radius: 8, y: 4)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(.rect)
        .gesture(swipeToChangeHeadline)
        .sensoryFeedback(.selection, trigger: position)
    }

    private var headlineText: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                if let imageURL = joke.imageURL {
                    articleImage(url: imageURL)
                }
                Text(joke.title)
                    .font(Theme.mono(.title2, weight: .bold))
                    .foregroundStyle(.black)
                    .accessibilityIdentifier("jokeTitle")
                if let byline = byline {
                    Text(byline)
                        .font(Theme.mono(.caption))
                        .foregroundStyle(.gray)
                }
                Text(joke.quotedJoke)
                    .font(Theme.mono(.title3))
                    .foregroundStyle(.black)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        // A new identity per headline starts each one scrolled to the top.
        .id(joke.id)
        .refreshable { await onRefresh() }
    }

    private var byline: String? {
        var parts = [joke.source].compactMap { $0 }
        if let publishedAt = joke.publishedAt {
            parts.append(publishedAt.formatted(date: .abbreviated, time: .omitted))
        }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    private func articleImage(url: URL) -> some View {
        AsyncImage(url: url) { phase in
            switch phase {
            case .success(let image):
                image.resizable().scaledToFill()
            case .failure:
                Rectangle().fill(Color.black.opacity(0.06))
                    .overlay(Image(systemName: "photo").foregroundStyle(.gray))
            default:
                Rectangle().fill(Color.black.opacity(0.06))
            }
        }
        .frame(height: 180)
        .frame(maxWidth: .infinity)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .accessibilityHidden(true)
    }

    private var controls: some View {
        VStack(spacing: 8) {
            Text(verbatim: "\(position + 1) of \(count)")
                .font(Theme.mono(.caption))
                .foregroundStyle(.gray)
                .frame(maxWidth: .infinity)
            HStack(spacing: 12) {
                arrow("chevron.left.2", label: "Previous headline", enabled: isPreviousEnabled, action: onPrevious)
                    .accessibilityIdentifier("previousJoke")
                Spacer(minLength: 0)
                Button(action: onOpenArticle) {
                    Text("Article Link")
                        .font(Theme.mono(.headline))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 12)
                        .background(Theme.brand, in: Capsule())
                }
                .buttonStyle(.plain)
                .disabled(joke.url == nil)
                .opacity(joke.url == nil ? 0.5 : 1)
                .accessibilityIdentifier("openArticle")
                Spacer(minLength: 0)
                arrow("chevron.right.2", label: "Next headline", enabled: isNextEnabled, action: onNext)
                    .accessibilityIdentifier("nextJoke")
            }
        }
    }

    private func arrow(_ symbol: String, label: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.title)
                .fontWeight(.medium)
                .foregroundStyle(enabled ? Color.black : Theme.disabled)
                .frame(width: 44, height: 44)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .accessibilityLabel(label)
    }

    private var swipeToChangeHeadline: some Gesture {
        DragGesture(minimumDistance: 40)
            .onEnded { value in
                let horizontal = value.translation.width
                guard abs(horizontal) > abs(value.translation.height) else { return }
                if horizontal < 0 { onNext() } else { onPrevious() }
            }
    }
}

#Preview {
    JokeCardView(
        joke: Joke(
            id: "1",
            title: "Local Man Finally Reads Terms and Conditions, Still Doesn't Understand Them",
            description: "After eleven years and four cups of coffee.",
            author: "Sample Reporter",
            url: URL(string: "https://example.com"),
            imageURL: nil,
            joke: "A local man finished reading the terms and conditions and says the ending was predictable.",
            content: nil,
            source: "The Sample Gazette",
            publishedAt: nil,
            createdAt: nil,
            updatedAt: nil
        ),
        position: 0,
        count: 8,
        onPrevious: {},
        onNext: {},
        onOpenArticle: {},
        onRefresh: {}
    )
    .padding()
    .background(Theme.background)
}
