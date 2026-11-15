import Foundation

/// A shared NotProton prefix managed by Steam for Mac.
public struct NativeSteam: Codable, Sendable, Equatable {
    public let id: String
    public let steamRoot: String
    public let steamApp: String

    public var root: URL { URL(fileURLWithPath: steamRoot, isDirectory: true) }
    public var app: URL { URL(fileURLWithPath: steamApp, isDirectory: true) }

    public func url(action: String, appid: Int? = nil) -> URL {
        URL(string: "steam://\(action)\(appid.map { "/\($0)" } ?? "")")!
    }

    /// NotProton lets Steam for Mac install Windows depots, so LauncherPath alone does not
    /// identify the installed platform. Check the Windows launch files declared by Steam.
    public static func windowsGames(root: URL) -> [SteamGame] {
        let games = MacSteam.manifestGames(root: root)
        let info = (try? SteamAppInfo.read(root.appending(path: "appcache/appinfo.vdf"),
                                          only: Set(games.map(\.appid)))) ?? [:]
        return games.filter { game in
            guard game.isFullyInstalled, let folder = game.installFolder else { return false }
            return isWindowsBuild(folder: folder, executables: info[game.appid]?.windowsLaunchExecutables ?? [])
        }
    }

    static func isWindowsBuild(folder: URL, executables: [String]) -> Bool {
        SteamGameIdentity.launchPaths(executables, in: folder).contains {
            PEExportName.isWindowsExecutable(at: URL(fileURLWithPath: $0))
        }
    }
}
