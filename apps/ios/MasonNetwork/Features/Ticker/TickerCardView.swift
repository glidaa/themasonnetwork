import SwiftUI

struct TickerCardView: View {
    let joke: Joke
    /// Position of the headline in the full list.
    let index: Int
    let height: CGFloat
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 6) {
                Text(joke.title)
                    .font(Theme.mono(.headline))
                    .foregroundStyle(.black)
                if let description = joke.description {
                    Text(description)
                        .font(Theme.mono(.caption))
                        .foregroundStyle(.gray)
                }
                Spacer(minLength: 0)
                Text(joke.quotedJoke)
                    .font(Theme.mono(.footnote))
                    .foregroundStyle(.black)
            }
            .lineLimit(2)
            .multilineTextAlignment(.leading)
            .padding(12)
            .frame(width: NewsTickerView.cardWidth, height: height, alignment: .topLeading)
            .background(.white, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(isSelected ? Theme.brand : .clear, lineWidth: 3)
            }
            .shadow(color: .black.opacity(0.25), radius: 3, y: 3)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(joke.title). \(joke.joke)")
        .accessibilityIdentifier("tickerCard.\(index)")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
