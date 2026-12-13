import SwiftUI

extension View {
    /// Leave navigation and the Back control to watchOS. Hide only the title
    /// and material above the list, consistently at every stack depth.
    func watchListPage() -> some View {
        self
            .navigationTitle("")
            .toolbarTitleDisplayMode(.inline)
            .toolbarBackground(.hidden, for: .navigationBar)
            .watchListStyle()
    }

    @ViewBuilder func watchListStyle() -> some View {
        if #available(watchOS 26, *) {
            self.listStyle(.automatic).scrollEdgeEffectHidden(true, for: .top)
        } else {
            self.listStyle(.automatic)
        }
    }
}

/// The system List owns the backgrounds, spacing, press and scroll effects.
struct WatchListLabel: View {
    let title: String
    let symbol: String
    let color: Color
    let count: Int?

    init(_ title: String, symbol: String, color: Color, count: Int? = nil) {
        self.title = title
        self.symbol = symbol
        self.color = color
        self.count = count
    }

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: symbol)
                .font(.system(size: 12, weight: .semibold))
                .frame(width: 24, height: 24)
                .foregroundStyle(.white)
                .background(color, in: Circle())
                .accessibilityHidden(true)
            Text(title).lineLimit(2)
            if let count {
                Spacer(minLength: 0)
                Text(String(count)).foregroundStyle(.secondary).lineLimit(1)
                    .minimumScaleFactor(0.75).layoutPriority(1)
                    .accessibilityLabel(L10n.format("%@ 首", String(count)))
            }
        }
    }
}
