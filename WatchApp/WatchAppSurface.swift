import SwiftUI

struct WatchContentViewport {
    let metrics: WatchSurfaceMetrics

    var orientation: WatchTransferOrientation { metrics.orientation }
    var clockFrame: CGRect { metrics.clockFrame }
}

private struct WatchContentViewportKey: EnvironmentKey {
    static let defaultValue: WatchContentViewport? = nil
}

private struct WatchPageInsetsKey: EnvironmentKey {
    static let defaultValue: WatchPageInsets? = nil
}

extension EnvironmentValues {
    var watchContentViewport: WatchContentViewport? {
        get { self[WatchContentViewportKey.self] }
        set { self[WatchContentViewportKey.self] = newValue }
    }
    var watchPageInsets: WatchPageInsets? {
        get { self[WatchPageInsetsKey.self] }
        set { self[WatchPageInsetsKey.self] = newValue }
    }
}

/// Navigation owns each page's local coordinates. Only the outer full-size
/// canvas rotates, without a rectangular clock strip or ancestor scroll mask.
struct WatchAppSurface<Content: View>: View {
    @EnvironmentObject private var display: WatchAppDisplay
    @Environment(\.isLuminanceReduced) private var reducedLuminance
    private let content: Content

    init(@ViewBuilder content: () -> Content) { self.content = content() }

    var body: some View {
        #if DEBUG
        // The public overlay preference leaves the watchOS clock visible.
        surface(hidesSystemClock: true)
            ._statusBarHidden(true)
        #else
        surface(hidesSystemClock: false)
        #endif
    }

    private func surface(hidesSystemClock: Bool) -> some View {
        GeometryReader { geometry in
            let metrics = WatchSurfaceMetrics(physicalSize: geometry.size, orientation: display.orientation,
                                              hidesSystemClock: hidesSystemClock)
            content
                .environment(\.watchContentViewport, WatchContentViewport(metrics: metrics))
                .frame(width: metrics.logicalSize.width, height: metrics.logicalSize.height)
                .background(AppPalette.background)
                .rotationEffect(.degrees(Double(display.orientation.rawValue)))
                .position(metrics.physicalCanvasCenter(in: CGRect(origin: .zero, size: geometry.size)))
                .animation(reducedLuminance ? nil : .easeInOut(duration: 0.2), value: display.orientation)
        }
        .ignoresSafeArea(.container, edges: .all)
        .foregroundStyle(AppPalette.textPrimary)
        .background(AppPalette.background)
    }
}
