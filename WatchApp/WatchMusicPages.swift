import SwiftUI

private enum WatchMusicPage: Hashable {
    case library, player
}

private enum WatchLibraryRoute: Hashable {
    case tracks(folder: String?)
    case newFolder, info
    case manageTrack(URL), renameTrack(URL), moveTrack(URL)
    case manageFolder(String), renameFolder(String)
}

struct WatchMusicPages: View {
    @EnvironmentObject private var library: WatchLibrary
    @EnvironmentObject private var player: WatchPlayer
    @Environment(\.watchContentViewport) private var viewport
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var selection = WatchMusicPage.library
    @State private var path: [WatchLibraryRoute] = []

    private var libraryTopInset: CGFloat {
        guard let viewport, viewport.orientation == .portrait, !viewport.clockFrame.isNull else { return 14 }
        return viewport.clockFrame.maxY + 4
    }

    private var libraryPage: some View {
        NavigationStack(path: $path) {
            FolderListView(showPlayer: showPlayer)
                .watchListPage()
                .safeAreaPadding(.top, libraryTopInset)
                .ignoresSafeArea(.container, edges: .top)
                .navigationDestination(for: WatchLibraryRoute.self) { route in
                    destination(route).watchListPage()
                }
        }
    }

    private var playerPage: some View {
        WatchLocalNowPlayingView(isSelected: selection == .player, returnToLibrary: { select(.library) })
    }

    var body: some View {
        Group {
            if let viewport, viewport.orientation.isLandscape {
                // watchOS sizes TabView pages to the physical portrait display.
                // Native scroll paging follows the rotated display's axes.
                let size = viewport.metrics.logicalSize
                ScrollView(.horizontal) {
                    HStack(spacing: 0) {
                        libraryPage.frame(width: size.width, height: size.height).id(WatchMusicPage.library)
                        playerPage.frame(width: size.width, height: size.height).id(WatchMusicPage.player)
                    }
                    .scrollTargetLayout()
                }
                .defaultScrollAnchor(selection == .player ? .trailing : .leading)
                .scrollIndicators(.hidden)
                .scrollTargetBehavior(.paging)
                .scrollPosition(id: Binding(
                    get: { selection },
                    set: { if let page = $0 { selection = page } }
                ), anchor: .center)
            } else {
                TabView(selection: $selection) {
                    libraryPage.tag(WatchMusicPage.library)
                    playerPage.tag(WatchMusicPage.player)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
            }
        }
        .ignoresSafeArea()
        .alert(L10n.text("音乐提示"), isPresented: Binding(
            get: { library.errorMessage != nil || player.errorMessage != nil },
            set: { if !$0 { library.errorMessage = nil; player.errorMessage = nil } }
        )) {
            Button(L10n.text("好"), role: .cancel) {}
        } message: { Text(L10n.message(library.errorMessage ?? player.errorMessage ?? "")) }
        #if DEBUG && targetEnvironment(simulator)
        .task { await applyPreview() }
        #endif
    }

    private func showPlayer() { select(.player) }

    private func select(_ page: WatchMusicPage) {
        withAnimation(reduceMotion ? nil : .default) { selection = page }
    }

    @ViewBuilder
    private func destination(_ route: WatchLibraryRoute) -> some View {
        switch route {
        case .tracks(let folder):
            WatchTrackListView(folderName: folder, showPlayer: showPlayer,
                               manageTrack: { path.append(.manageTrack($0)) })
        case .info:
            WatchLibraryInfoView()
        case .newFolder:
            WatchNameEntry(initial: "", prompt: L10n.text("目录名称")) { name, done in
                library.createFolder(name) { success in
                    done()
                    if success { close(.newFolder) }
                }
            }
        case .manageTrack(let track):
            WatchTrackActionsView(track: track) {
                library.deleteTrack(track) { success in
                    if success { finishTrackEdit(track) }
                }
            }
        case .renameTrack(let track):
            WatchNameEntry(initial: track.deletingPathExtension().lastPathComponent, prompt: L10n.text("歌曲名称")) { name, done in
                library.renameTrack(track, to: name) { success in
                    done()
                    if success { finishTrackEdit(track) }
                }
            }
        case .moveTrack(let track):
            WatchMoveTrackView(track: track) { folder in
                library.moveTrack(track, to: folder) { success in
                    if success { finishTrackEdit(track) }
                }
            }
        case .manageFolder(let folder):
            WatchFolderActionsView(folderName: folder) {
                let tracks = tracks(in: folder)
                library.deleteFolder(folder) { success in
                    if success { finishFolderEdit(folder, tracks: tracks) }
                }
            }
        case .renameFolder(let folder):
            WatchNameEntry(initial: folder, prompt: L10n.text("目录名称")) { name, done in
                let tracks = tracks(in: folder)
                library.renameFolder(folder, to: name) { success in
                    done()
                    if success { finishFolderEdit(folder, tracks: tracks) }
                }
            }
        }
    }

    // A completed edit can invalidate more than one destination. Keep the
    // original search/scroll state of the nearest surviving list.
    private func close(_ route: WatchLibraryRoute) {
        guard let index = path.firstIndex(of: route) else { return }
        path.removeSubrange(index...)
    }

    private func finishTrackEdit(_ track: URL) {
        if !FileManager.default.fileExists(atPath: track.path) { player.removeFromQueue(track) }
        close(.manageTrack(track))
    }

    private func tracks(in folder: String) -> [URL] {
        library.folders.first { $0.name == folder }?.tracks ?? []
    }

    private func finishFolderEdit(_ folder: String, tracks: [URL]) {
        for track in tracks where !FileManager.default.fileExists(atPath: track.path) {
            player.removeFromQueue(track)
        }
        close(.tracks(folder: folder))
    }

    #if DEBUG && targetEnvironment(simulator)
    private func applyPreview() async {
        let arguments = ProcessInfo.processInfo.arguments
        if arguments.contains("-preview-route-delay") {
            do { try await Task.sleep(for: .seconds(1)) } catch { return }
        }
        if arguments.contains("-preview-player") {
            let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            let fixture = documents.appendingPathComponent("Music/UI预览/测试旋律.flac")
            if FileManager.default.fileExists(atPath: fixture.path) { player.prepareLayoutPreview(fixture) }
            selection = .player
        } else if arguments.contains("-preview-track-list") || arguments.contains("-preview-track-list-direct") {
            path = [.tracks(folder: nil)]
        } else if arguments.contains("-preview-watch-info") {
            path = [.info]
        } else if arguments.contains("-preview-watch-new-folder") {
            path = [.newFolder]
        } else if arguments.contains("-preview-watch-folder-actions") || arguments.contains("-preview-watch-rename-folder") {
            let folder = "Evening Run Playlist"
            path = [.tracks(folder: folder), .manageFolder(folder)]
            if arguments.contains("-preview-watch-rename-folder") { path.append(.renameFolder(folder)) }
        }
    }
    #endif
}

private struct FolderListView: View {
    @EnvironmentObject private var library: WatchLibrary
    @EnvironmentObject private var player: WatchPlayer
    let showPlayer: () -> Void

    var body: some View {
        List {
            if player.currentURL != nil {
                Button(action: showPlayer) {
                    HStack(spacing: 8) {
                        MusicArtwork(title: player.title, data: player.artworkData)
                            .frame(width: 34, height: 34).clipShape(RoundedRectangle(cornerRadius: 8))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(player.isPlaying ? L10n.text("正在聆听") : L10n.text("继续聆听"))
                                .font(.caption2).foregroundStyle(.secondary)
                            Text(player.title).lineLimit(1)
                        }
                    }
                }
            }
            NavigationLink(value: WatchLibraryRoute.tracks(folder: nil)) {
                WatchListLabel(L10n.text("全部歌曲"), symbol: "music.note.list", color: .pink, count: library.trackCount)
            }
            if library.isReceiving && library.lanReception == nil {
                HStack { ProgressView().controlSize(.mini); Text(L10n.text("正在保存歌曲…")).font(.caption2) }
            }
            if library.folders.isEmpty {
                VStack(alignment: .leading, spacing: 3) {
                    Text(L10n.text("暂无歌曲"))
                    Text(L10n.text("从 iPhone 添加歌曲")).font(.caption2).foregroundStyle(.secondary)
                }
            }
            Section(L10n.text("音乐目录")) {
                ForEach(library.folders) { folder in
                    NavigationLink(value: WatchLibraryRoute.tracks(folder: folder.name)) {
                        WatchListLabel(folder.name, symbol: "folder.fill", color: .blue, count: folder.tracks.count)
                    }
                }
                NavigationLink(value: WatchLibraryRoute.newFolder) {
                    WatchListLabel(L10n.text("新建目录"), symbol: "plus", color: .green)
                }
            }
            NavigationLink(value: WatchLibraryRoute.info) {
                WatchListLabel(L10n.text("存储与连接"), symbol: "internaldrive.fill", color: .gray)
            }
        }
        .onAppear { library.refresh() }
    }
}

private struct WatchTrackListView: View {
    @EnvironmentObject private var library: WatchLibrary
    @EnvironmentObject private var player: WatchPlayer
    let folderName: String?
    let showPlayer: () -> Void
    let manageTrack: (URL) -> Void
    @State private var search = ""

    private var tracks: [URL] {
        let items: [URL]
        if let folderName { items = library.folders.first { $0.name == folderName }?.tracks ?? [] }
        else { items = library.allTracks }
        guard !search.isEmpty else { return items }
        return items.filter { $0.deletingPathExtension().lastPathComponent.localizedCaseInsensitiveContains(search) }
    }

    var body: some View {
        let items = tracks
        List {
            TextField(L10n.text("搜索歌曲"), text: $search)
            if let first = items.first {
                Button {
                    player.play(first, in: items)
                    showPlayer()
                } label: {
                    WatchListLabel(L10n.text("播放全部"), symbol: "play.fill", color: .pink, count: items.count)
                }
            }
            ForEach(items, id: \.self) { track in
                let name = track.deletingPathExtension().lastPathComponent
                HStack(spacing: 0) {
                    Button {
                        player.play(track, in: items)
                        showPlayer()
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(name).lineLimit(2)
                            HStack(spacing: 4) {
                                if player.currentURL == track {
                                    Image(systemName: "waveform").foregroundStyle(AppPalette.accent)
                                }
                                Text(AudioFileFormat.format(for: track)?.displayName ?? L10n.text("音频"))
                            }
                            .font(.caption2).foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                        .contentShape(Rectangle())
                    }
                    Button { manageTrack(track) } label: {
                        Image(systemName: "ellipsis.circle").foregroundStyle(.secondary)
                            .frame(width: 44, height: 44).contentShape(Rectangle())
                    }
                    .accessibilityLabel(L10n.format("管理 %@", name))
                }
                .buttonStyle(.plain)
            }
            if items.isEmpty {
                Text(search.isEmpty ? L10n.text("此处还没有歌曲") : L10n.text("没有匹配的歌曲"))
                    .font(.caption).foregroundStyle(.secondary)
            }
            if let folderName {
                NavigationLink(value: WatchLibraryRoute.manageFolder(folderName)) {
                    WatchListLabel(L10n.text("管理此目录"), symbol: "folder.badge.gearshape", color: .blue)
                }
            }
        }
    }
}

private struct WatchTrackActionsView: View {
    let track: URL
    let delete: () -> Void
    @State private var deleting = false

    var body: some View {
        List {
            VStack(alignment: .leading, spacing: 3) {
                Text(track.deletingPathExtension().lastPathComponent).lineLimit(3)
                Text("\(AudioFileFormat.format(for: track)?.displayName ?? L10n.text("音频")) · \(track.deletingLastPathComponent().lastPathComponent)")
                    .font(.caption2).foregroundStyle(.secondary)
            }
            NavigationLink(value: WatchLibraryRoute.renameTrack(track)) {
                WatchListLabel(L10n.text("重命名"), symbol: "pencil", color: .orange)
            }
            NavigationLink(value: WatchLibraryRoute.moveTrack(track)) {
                WatchListLabel(L10n.text("移动到目录"), symbol: "folder.fill", color: .blue)
            }
            Button(role: .destructive) { deleting = true } label: {
                WatchListLabel(L10n.text("删除歌曲"), symbol: "trash.fill", color: .red)
            }
        }
        .confirmationDialog(L10n.text("从手表删除歌曲？"), isPresented: $deleting, titleVisibility: .visible) {
            Button(L10n.text("删除"), role: .destructive, action: delete)
            Button(L10n.text("取消"), role: .cancel) {}
        } message: { Text(L10n.text("手机副本会保留。")) }
    }
}

private struct WatchMoveTrackView: View {
    @EnvironmentObject private var library: WatchLibrary
    let track: URL
    let move: (String) -> Void

    var body: some View {
        let folders = library.folders.filter { $0.name != track.deletingLastPathComponent().lastPathComponent }
        List {
            ForEach(folders) { folder in
                Button { move(folder.name) } label: {
                    WatchListLabel(folder.name, symbol: "folder.fill", color: .blue)
                }
            }
            if folders.isEmpty {
                Text(L10n.text("请先在音乐库中新建另一个目录。")).font(.caption).foregroundStyle(.secondary)
            }
        }
    }
}

private struct WatchFolderActionsView: View {
    let folderName: String
    let delete: () -> Void
    @State private var deleting = false

    var body: some View {
        List {
            Text(folderName).lineLimit(3)
            NavigationLink(value: WatchLibraryRoute.renameFolder(folderName)) {
                WatchListLabel(L10n.text("重命名目录"), symbol: "pencil", color: .orange)
            }
            Button(role: .destructive) { deleting = true } label: {
                WatchListLabel(L10n.text("删除目录"), symbol: "trash.fill", color: .red)
            }
        }
        .confirmationDialog(L10n.text("删除此目录及全部歌曲？"), isPresented: $deleting, titleVisibility: .visible) {
            Button(L10n.text("删除目录"), role: .destructive, action: delete)
            Button(L10n.text("取消"), role: .cancel) {}
        }
    }
}

private struct WatchNameEntry: View {
    let prompt: String
    let save: (String, @escaping () -> Void) -> Void
    @State private var value: String
    @State private var saving = false

    init(initial: String, prompt: String, save: @escaping (String, @escaping () -> Void) -> Void) {
        _value = State(initialValue: initial)
        self.prompt = prompt
        self.save = save
    }

    var body: some View {
        Form {
            TextField(prompt, text: $value)
            Button(saving ? L10n.text("正在保存…") : L10n.text("保存")) {
                saving = true
                save(value) { saving = false }
            }
            .disabled(saving || value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
    }
}

private struct WatchLibraryInfoView: View {
    @EnvironmentObject private var library: WatchLibrary

    var body: some View {
        List {
            Section(L10n.text("手表本地资料")) {
                Text(L10n.format("版本 %@", WatchLibrary.versionDescription)).font(.caption)
                Label(L10n.format("%@ 首歌曲", String(library.trackCount)), systemImage: "music.note.list")
                storageRow(title: L10n.text("音乐占用"), bytes: library.totalBytes)
                storageRow(title: L10n.text("设备可用"), bytes: library.availableBytes)
            }
            Section(L10n.text("连接")) {
                Label(L10n.message(library.connectionStatus), systemImage: "iphone.and.arrow.forward").font(.caption)
                if let message = library.lastTransferMessage {
                    Text(L10n.message(message)).font(.caption2).foregroundStyle(AppPalette.accent)
                }
            }
        }
    }

    private func storageRow(title: String, bytes: Int64) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title).font(.caption2).foregroundStyle(.secondary)
            Text(ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)).monospacedDigit()
        }
    }
}
