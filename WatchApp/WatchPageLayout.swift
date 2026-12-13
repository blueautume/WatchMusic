import SwiftUI

extension View {
    func watchPage(action: (() -> Void)? = nil, symbol: String = "xmark") -> some View {
        watchPage(action: action, symbol: symbol) { AppPalette.background }
    }

    func watchPage<Background: View>(action: (() -> Void)? = nil, symbol: String = "xmark",
                                     @ViewBuilder background: () -> Background) -> some View {
        modifier(WatchPageLayout(action: action, symbol: symbol, pageBackground: background()))
    }
}

private struct WatchPageLayout<Background: View>: ViewModifier {
    @Environment(\.watchContentViewport) private var viewport
    let action: (() -> Void)?
    let symbol: String
    let pageBackground: Background

    func body(content: Content) -> some View {
        GeometryReader { geometry in
            let metrics = viewport?.metrics ?? WatchSurfaceMetrics(physicalSize: geometry.size, orientation: .portrait)
            let insets = metrics.pageInsets(hasAction: action != nil)
            content
                .environment(\.watchPageInsets, insets)
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
                .scrollClipDisabled()
                .contentMargins(.top, insets.scrollTop, for: .scrollContent)
                .contentMargins(.bottom, insets.scrollBottom, for: .scrollContent)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(.top, insets.contentTop)
                .frame(width: geometry.size.width, height: geometry.size.height)
                .background { pageBackground }
                .overlay(alignment: .topLeading) {
                    if let action {
                        navigationButton(action: action)
                            .offset(x: insets.backFrame.minX, y: insets.backFrame.minY)
                    }
                }
        }
        .ignoresSafeArea(.container, edges: .all)
        .navigationTitle("")
        .navigationBarBackButtonHidden()
        .toolbar(.hidden, for: .navigationBar)
    }

    private func navigationButton(action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 15, weight: .semibold))
                .frame(width: 32, height: 32)
                .background(AppPalette.surface, in: Circle())
                .frame(width: 44, height: 44).contentShape(Rectangle())
        }
        .buttonStyle(.plain).foregroundStyle(AppPalette.textPrimary)
        .accessibilityLabel(symbol == "chevron.left" ? L10n.text("返回") : L10n.text("关闭"))
    }
}
