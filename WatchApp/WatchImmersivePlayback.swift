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

/// Mirror any clock clearance across the full display so neither rotation nor
/// the controls' top inset can shift the cover and caption away from center.
struct WatchImmersiveLayout {
    let artworkFrame: CGRect
    let titleFrame: CGRect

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
        let gap: CGFloat = 8
        let width = max(0, size.width - 2 * horizontal)
        let side = max(0, min(width, size.height - 2 * vertical - titleHeight - gap))
        let groupY = (size.height - side - gap - titleHeight) / 2
        artworkFrame = CGRect(x: (size.width - side) / 2, y: groupY, width: side, height: side)
        titleFrame = CGRect(x: horizontal, y: artworkFrame.maxY + gap, width: width, height: titleHeight)
    }
}
