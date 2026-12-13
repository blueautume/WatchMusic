import Foundation
import CoreGraphics

/// Rotate the full display and map the system clock into each page when visible.
struct WatchSurfaceMetrics {
    let physicalSize: CGSize
    let orientation: WatchTransferOrientation
    var hidesSystemClock = false

    var logicalSize: CGSize {
        orientation.isLandscape
            ? CGSize(width: physicalSize.height, height: physicalSize.width) : physicalSize
    }

    var physicalClockFrame: CGRect {
        guard !hidesSystemClock else { return .null }
        let width: CGFloat = physicalSize.width < 190 ? 90 : 98
        let height: CGFloat = physicalSize.width < 190 ? 32 : 36
        return CGRect(x: max(0, physicalSize.width - width), y: 0,
                      width: min(width, physicalSize.width), height: height)
    }

    var clockFrame: CGRect {
        let clock = physicalClockFrame
        guard !clock.isNull else { return .null }
        switch orientation {
        case .portrait: return clock
        case .landscapeRight:
            return CGRect(x: clock.minY, y: physicalSize.width - clock.maxX,
                          width: clock.height, height: clock.width)
        case .landscapeLeft:
            return CGRect(x: physicalSize.height - clock.maxY, y: clock.minX,
                          width: clock.height, height: clock.width)
        case .upsideDown:
            return CGRect(x: physicalSize.width - clock.maxX, y: physicalSize.height - clock.maxY,
                          width: clock.width, height: clock.height)
        }
    }

    func physicalCanvasCenter(in bounds: CGRect) -> CGPoint {
        CGPoint(x: bounds.midX, y: bounds.midY)
    }

    func pageInsets(hasAction: Bool) -> WatchPageInsets {
        let clock = clockFrame
        let buttonX: CGFloat = orientation == .landscapeRight && !clock.isNull
            ? logicalSize.width - 58 : 14
        let button = hasAction ? CGRect(x: buttonX, y: 6, width: 44, height: 44) : .null
        var contentTop: CGFloat = 16
        if orientation == .portrait, !clock.isNull {
            contentTop = max(contentTop, clock.maxY + 4)
        }
        if hasAction { contentTop = max(contentTop, button.maxY + 2) }

        return WatchPageInsets(size: logicalSize, contentTop: contentTop,
                               clockFrame: clock, backFrame: button)
    }
}

/// Insets constrain text and hit targets only. Backgrounds and scrolling rows
/// can still paint through the curved display edges and behind the close control.
struct WatchPageInsets {
    let contentTop: CGFloat
    let bodyClockFrame: CGRect
    let backFrame: CGRect
    let metadataLeading: CGFloat
    let metadataTrailing: CGFloat
    let bottomControlLeading: CGFloat
    let bottomControlTrailing: CGFloat
    let bottomControlBottom: CGFloat
    let scrollTop: CGFloat
    let scrollBottom: CGFloat
    let rowLeading: CGFloat
    let rowTrailing: CGFloat

    init(size: CGSize, contentTop: CGFloat, clockFrame: CGRect, backFrame: CGRect) {
        self.contentTop = contentTop
        self.backFrame = backFrame
        bodyClockFrame = clockFrame.offsetBy(dx: 0, dy: -contentTop)
        let height = max(0, size.height - contentTop)
        let metadataBand = CGRect(x: 0, y: 0, width: size.width, height: min(70, height))
        let bottomBand = CGRect(x: 0, y: max(0, height - 72), width: size.width, height: min(72, height))
        func sides(avoiding regions: [CGRect], in band: CGRect) -> (CGFloat, CGFloat) {
            var leading: CGFloat = 12
            var trailing: CGFloat = 12
            for region in regions where !region.isNull && region.intersects(band) {
                if region.midX < size.width / 2 { leading = max(leading, region.maxX + 6) }
                else { trailing = max(trailing, size.width - region.minX + 6) }
            }
            return (leading, trailing)
        }
        (metadataLeading, metadataTrailing) = sides(avoiding: [bodyClockFrame], in: metadataBand)
        let isBottomClock = bodyClockFrame.width > size.width * 0.4 && bodyClockFrame.intersects(bottomBand)
        (bottomControlLeading, bottomControlTrailing) = sides(
            avoiding: isBottomClock ? [] : [bodyClockFrame], in: bottomBand)
        bottomControlBottom = isBottomClock ? bodyClockFrame.height + 8 : 12
        scrollTop = 2
        scrollBottom = isBottomClock ? bodyClockFrame.height + 12 : 14
        let listBand = CGRect(x: 0, y: 0, width: size.width, height: height)
        (rowLeading, rowTrailing) = sides(avoiding: isBottomClock ? [] : [bodyClockFrame], in: listBand)
    }
}
