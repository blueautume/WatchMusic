import Foundation

@main
struct WatchFavoritesTests {
    static func main() {
        let suite = "WatchFavoritesTests-" + UUID().uuidString
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        var favorites = WatchFavorites(defaults: defaults)

        func song(_ path: String, container: String = "new") -> URL {
            URL(fileURLWithPath: "/\(container)/Documents/Music/\(path)", isDirectory: false)
        }
        let first = song("夜跑/咖啡 #1%.flac")
        let other = song("夜跑 2/咖啡 #1%.flac")
        let mp3 = song("夜跑/咖啡 #1%.mp3")
        let library = [first, mp3, other]
        precondition(favorites.tracks(in: library).isEmpty)
        precondition(favorites.toggle(song("夜跑/咖啡 #1%.flac", container: "old")))
        favorites = WatchFavorites(defaults: defaults)
        precondition(favorites.tracks(in: library) == [first], "Container-independent path includes folder and extension")
        precondition(favorites.toggle(other))
        precondition(!favorites.toggle(first))
        precondition(favorites.tracks(in: library) == [other])
        precondition(favorites.toggle(first))
        precondition(favorites.toggle(mp3))
        precondition(favorites.tracks(in: []) == [], "Incomplete scans never expose unavailable files")
        precondition(WatchFavorites(defaults: defaults).tracks(in: library) == [mp3, first, other], "Newest first")

        let renamed = song("夜跑/新名字.flac")
        let moved = song("收藏/新名字.flac")
        favorites.updateTrack(first, to: renamed)
        precondition(favorites.tracks(in: [first, other, mp3, renamed]) == [mp3, renamed, other])
        favorites.updateTrack(renamed, to: moved)
        favorites.updateFolder("夜跑", to: "散步")
        let relocated = song("散步/咖啡 #1%.mp3")
        let expanded = library + [renamed, moved, relocated]
        favorites = WatchFavorites(defaults: defaults)
        precondition(favorites.tracks(in: expanded) == [relocated, moved, other], "Moves preserve order")
        favorites.updateTrack(moved, to: nil)
        favorites.updateFolder("散步", to: nil)
        precondition(WatchFavorites(defaults: defaults).tracks(in: expanded) == [other], "A re-import is not liked")
        favorites.updateFolder("夜跑", to: nil)
        precondition(favorites.tracks(in: expanded) == [other], "Folder prefix is not a match")
        print("PASS: Watch favorites persistence, filtering, relocation and deletion")
    }
}
