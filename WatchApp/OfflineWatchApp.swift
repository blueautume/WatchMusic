import SwiftUI
import WatchKit

@main
struct OfflineWatchApp: App {
    @WKApplicationDelegateAdaptor(WatchAppDelegate.self) private var appDelegate
    @StateObject private var library = WatchLibrary.shared
    @StateObject private var player: WatchPlayer
    @StateObject private var display = WatchAppDisplay()
    @Environment(\.scenePhase) private var scenePhase

    init() {
        let engine = WatchPlayer()
        _player = StateObject(wrappedValue: engine)
    }
    var body: some Scene {
        WindowGroup {
            WatchAppSurface { rootView }
                .environmentObject(library).environmentObject(player).environmentObject(display)
                .tint(AppPalette.accent)
                .onAppear {
                    player.setApplicationInBackground(scenePhase == .background)
                    player.setApplicationActive(scenePhase == .active)
                    display.start(foreground: scenePhase == .active)
                    library.updateLANAvailability(scenePhase.lanReceiverAvailability)
                    #if DEBUG
                    library.recordLANScenePhase(scenePhase == .background ? "background" : (scenePhase == .active ? "active" : "inactive"))
                    #endif
                }
                .onChange(of: scenePhase) { _, phase in
                    if phase != .active { player.savePlaybackPosition() }
                    player.setApplicationInBackground(phase == .background)
                    player.setApplicationActive(phase == .active)
                    library.updateLANAvailability(phase.lanReceiverAvailability)
                    display.setForeground(phase == .active)
                    #if DEBUG
                    library.recordLANScenePhase(phase == .background ? "background" : (phase == .active ? "active" : "inactive"))
                    if phase == .active { library.startLANPreviewIfRequested() }
                    #endif
                }
                #if DEBUG
                .task {
                    if scenePhase == .active { library.startLANPreviewIfRequested() }
                }
                #endif
        }
    }

    @ViewBuilder private var rootView: some View {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-preview-lan-transfer") {
            LANTransferView(reception: transferPreview, cancel: {})
                .environment(\.isLuminanceReduced, ProcessInfo.processInfo.arguments.contains("-preview-lan-dimmed"))
        } else { applicationView }
        #else
        applicationView
        #endif
    }

    #if DEBUG
    private var transferPreview: LANReceptionStatus {
        let arguments = ProcessInfo.processInfo.arguments
        let samples: [(String, Int64, Int64, LANBackgroundTransferState.Phase)] = [
            ("Midnight Melody · Evening Run Playlist.flac", 63, 100, .downloading),
            ("周末随想 · 一段很长的中文歌曲名称.mp3", 18, 24, .downloading),
            ("A Quiet Morning.flac", 46, 46, .validating),
            ("山间来信.mp3", 0, 95, .queued),
            ("Blue Horizon.flac", 8, 28, .paused),
            ("雨后的街道.mp3", 20, 20, .stored),
            ("Last Light.flac", 4, 30, .failed)
        ]
        let selected = arguments.contains("-preview-lan-single") ? Array(samples.prefix(1)) : samples
        let files = selected.enumerated().map { index, sample in
            let saving = arguments.contains("-preview-lan-saving")
            let paused = arguments.contains("-preview-lan-paused")
            let phase = saving ? LANBackgroundTransferState.Phase.validating :
                (paused && sample.3.isPending ? .paused : sample.3)
            return LANReceptionFileStatus(id: "preview-transfer-\(index)", fileName: sample.0,
                completedBytes: (saving ? sample.2 : sample.1) * 1_000_000,
                totalBytes: sample.2 * 1_000_000, phase: phase)
        }
        return LANReceptionStatus(files: files)
    }
    #endif

    @ViewBuilder private var applicationView: some View {
        if let reception = library.lanReception {
            LANTransferView(reception: reception, cancel: library.cancelLANTransfer)
        } else { WatchMusicPages() }
    }
}

private extension ScenePhase {
    var lanReceiverAvailability: LANReceiverAvailability {
        switch self {
        case .active: .active
        case .inactive: .inactive
        case .background: .background
        @unknown default: .background
        }
    }
}

final class WatchAppDelegate: NSObject, WKApplicationDelegate {
    func handle(_ backgroundTasks: Set<WKRefreshBackgroundTask>) {
        for task in backgroundTasks {
            if let task = task as? WKWatchConnectivityRefreshBackgroundTask { WatchLibrary.shared.addBackgroundTask(task) }
            else if let task = task as? WKURLSessionRefreshBackgroundTask { WatchLibrary.shared.addURLSessionBackgroundTask(task) }
            else { task.setTaskCompletedWithSnapshot(false) }
        }
    }
}
