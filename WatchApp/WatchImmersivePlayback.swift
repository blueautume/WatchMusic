import CoreGraphics
import Foundation

/// A single deadline, invalidated on interaction or suspension. A late task
/// cannot put a newly touched or dismissed page back into immersive mode.
struct WatchImmersivePlayback {
    enum Availability {
        case suspended, preparing, ready

        init(isSelected: Bool, isBackground: Bool, hasTrack: Bool, isPlaying: Bool,
             isObstructed: Bool, isPreparing: Bool) {
            if !isSelected || isBackground || !hasTrack || !isPlaying || isObstructed { self = .suspended }
            else { self = isPreparing ? .preparing : .ready }
        }
    }

    struct IdleRequest: Equatable {
        let generation: UInt64
        let deadline: TimeInterval
    }

    static let idleInterval: TimeInterval = 5
    private static let timeOrigin = ContinuousClock.now
    static var now: TimeInterval {
        let elapsed = timeOrigin.duration(to: .now).components
        return Double(elapsed.seconds) + Double(elapsed.attoseconds) / 1e18
    }

    private(set) var isImmersive = false
    private(set) var idleRequest: IdleRequest?
    private var isEligible = false
    private var generation: UInt64 = 0

    mutating func updateAvailability(_ availability: Availability, at now: TimeInterval) {
        if availability == .suspended { suspend() }
        else { setEligible(availability == .ready, at: now) }
    }

    mutating func setEligible(_ eligible: Bool, at now: TimeInterval) {
        guard eligible != isEligible else { return }
        isEligible = eligible
        schedule(at: now)
    }

    mutating func interact(at now: TimeInterval) {
        isImmersive = false
        schedule(at: now)
    }

    mutating func suspend() {
        isEligible = false
        isImmersive = false
        generation &+= 1
        idleRequest = nil
    }

    @discardableResult
    mutating func enter(for request: IdleRequest, at now: TimeInterval) -> Bool {
        guard isEligible, idleRequest == request, now >= request.deadline else { return false }
        isImmersive = true
        idleRequest = nil
        return true
    }

    private mutating func schedule(at now: TimeInterval) {
        generation &+= 1
        idleRequest = isEligible && !isImmersive
            ? IdleRequest(generation: generation, deadline: now + Self.idleInterval) : nil
    }
}

enum WatchPlaybackProgress {
    static let height: CGFloat = 4

    static func fraction(elapsed: TimeInterval, duration: TimeInterval) -> Double {
        guard elapsed.isFinite, duration.isFinite, duration > 0 else { return 0 }
        return min(1, max(0, elapsed / duration))
    }
}

struct WatchPlaybackLayout {
    let compact: Bool
    let tight: Bool
    let artworkFrame: CGRect
    let titleFrame: CGRect
    let progressFrame: CGRect
    let optionsFrame: CGRect
    let transportHeight: CGFloat
    let horizontalInset: CGFloat
    let spacing: CGFloat

    init(size: CGSize, insets: WatchPageInsets?) {
        let top = insets?.contentTop ?? 16
        let minimumBottom = insets?.bottomControlBottom ?? 0
        let height = max(0, size.height - top - WatchPlaybackProgress.height)
        let profiles: [(metadata: CGFloat, options: CGFloat, transport: CGFloat, bottom: CGFloat)] =
            size.width < 180
            ? [(46, 40, 50, 12), (34, 34, 44, 10), (28, 30, 40, 8)]
            : [(64, 44, 64, 14), (46, 40, 50, 12), (34, 34, 44, 10), (28, 30, 40, 8)]
        let minimumSpacing: CGFloat = 3
        let profile = profiles.first {
            $0.metadata + $0.options + $0.transport + max($0.bottom, minimumBottom) + 3 * minimumSpacing <= height
        } ?? (metadata: 28, options: 30, transport: 40, bottom: 8)
        let metadataHeight = profile.metadata
        let optionsHeight = profile.options
        transportHeight = profile.transport
        compact = metadataHeight < 60 || size.width < 180
        tight = metadataHeight <= 34
        let artworkSize: CGFloat = tight ? metadataHeight : (compact ? 40 : 54)
        horizontalInset = size.width < 180 ? 12 : 14
        let bottomInset = max(minimumBottom, profile.bottom)
        // Equal gaps separate metadata, playback options, progress and transport.
        spacing = max(0, (height - metadataHeight - optionsHeight - transportHeight - bottomInset) / 3)
        let leading = max(horizontalInset, insets?.metadataLeading ?? 0)
        let trailing = max(horizontalInset, insets?.metadataTrailing ?? 0)
        artworkFrame = CGRect(x: leading, y: top + (metadataHeight - artworkSize) / 2,
                              width: artworkSize, height: artworkSize)
        let titleX = artworkFrame.maxX + (compact ? 8 : 10)
        titleFrame = CGRect(x: titleX, y: top, width: max(0, size.width - trailing - titleX), height: metadataHeight)
        let progressLeading = max(leading, insets?.bottomControlLeading ?? 0)
        let progressTrailing = max(trailing, insets?.bottomControlTrailing ?? 0)
        optionsFrame = CGRect(x: progressLeading, y: titleFrame.maxY + spacing,
                              width: max(0, size.width - progressLeading - progressTrailing), height: optionsHeight)
        progressFrame = CGRect(x: optionsFrame.minX, y: optionsFrame.maxY + spacing,
                               width: optionsFrame.width, height: WatchPlaybackProgress.height)
    }
}

/// Mirror any clock clearance across the full display so neither rotation nor
/// the controls' top inset can shift the cover, caption and progress away from center.
struct WatchImmersiveLayout {
    let artworkFrame: CGRect
    let titleFrame: CGRect
    let progressFrame: CGRect

    init(size: CGSize, clockFrame: CGRect = .null, titleHeight: CGFloat) {
        var horizontal: CGFloat = 12
        var vertical: CGFloat = 12
        let clock = CGRect(origin: .zero, size: size).intersection(clockFrame)
        if !clock.isEmpty {
            if clock.width > clock.height {
                vertical = max(vertical, min(clock.maxY, size.height - clock.minY) + 4)
            } else {
                horizontal = max(horizontal, min(clock.maxX, size.width - clock.minX) + 4)
            }
        }
        let titleGap: CGFloat = 8
        let progressGap: CGFloat = 6
        let captionHeight = titleGap + titleHeight + progressGap + WatchPlaybackProgress.height
        let width = max(0, size.width - 2 * horizontal)
        let side = max(0, min(width, size.height - 2 * vertical - captionHeight))
        let groupY = (size.height - side - captionHeight) / 2
        artworkFrame = CGRect(x: (size.width - side) / 2, y: groupY, width: side, height: side)
        titleFrame = CGRect(x: horizontal, y: artworkFrame.maxY + titleGap, width: width, height: titleHeight)
        // Keep the bar clear of both lower screen corners.
        let barWidth = min(side, width * 0.8)
        progressFrame = CGRect(x: (size.width - barWidth) / 2, y: titleFrame.maxY + progressGap,
                               width: barWidth, height: WatchPlaybackProgress.height)
    }
}
