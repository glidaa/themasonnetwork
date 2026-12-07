import SwiftUI

/// Shown under the header when live headlines can't be loaded.
struct NoticeBanner: View {
    let notice: String
    let retry: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .accessibilityHidden(true)
            Text(notice)
                .font(Theme.mono(.footnote))
                .frame(maxWidth: .infinity, alignment: .leading)
            Button(action: retry) {
                Text("Retry")
                    .font(Theme.mono(.footnote, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Theme.brand, in: Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("retryButton")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(Color.black.opacity(0.85))
    }
}
