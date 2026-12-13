import Foundation

/// Newest first. Keep only library-relative paths so a new app container, or a
/// replacement file synced to the same destination, preserves the user's choice.
struct WatchFavorites {
    private static let key = "watch.favoriteTracks"
    private let defaults: UserDefaults
    private var paths: [String] {
        didSet { defaults.set(paths, forKey: Self.key) }
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        paths = defaults.stringArray(forKey: Self.key) ?? []
    }

    static func path(_ track: URL) -> String {
        track.deletingLastPathComponent().lastPathComponent + "/" + track.lastPathComponent
    }

    /// Only expose URLs from a successful library scan. A temporarily unreadable
    /// directory should not cause the user's saved selections to be forgotten.
    func tracks(in library: some Sequence<URL>) -> [URL] {
        guard !paths.isEmpty else { return [] }
        let wanted = Set(paths)
        var found: [String: URL] = [:]
        for track in library {
            let key = Self.path(track)
            if wanted.contains(key) { found[key] = track }
        }
        return paths.compactMap { found[$0] }
    }

    mutating func toggle(_ track: URL) -> Bool {
        let key = Self.path(track)
        if let index = paths.firstIndex(of: key) {
            paths.remove(at: index)
            return false
        }
        paths.insert(key, at: 0)
        return true
    }

    mutating func updateTrack(_ track: URL, to destination: URL?) {
        guard let index = paths.firstIndex(of: Self.path(track)) else { return }
        if let destination { paths[index] = Self.path(destination) }
        else { paths.remove(at: index) }
    }

    mutating func updateFolder(_ folder: String, to destination: String?) {
        let prefix = folder + "/"
        guard paths.contains(where: { $0.hasPrefix(prefix) }) else { return }
        paths = paths.compactMap { path in
            guard path.hasPrefix(prefix) else { return path }
            return destination.map { $0 + "/" + path.dropFirst(prefix.count) }
        }
    }
}
