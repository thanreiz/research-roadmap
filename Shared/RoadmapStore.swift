import Foundation

/// Downloads roadmap.json and keeps the last good copy in the App Group,
/// where the app and the widgets can both read it.
struct RoadmapStore {
    enum Source { case live, saved, bundled }

    private let folder: URL
    private let bundle: Bundle
    private let fetch: (URL) async throws -> Data

    init(folder: URL = Self.sharedFolder,
         bundle: Bundle = .main,
         fetch: @escaping (URL) async throws -> Data = Self.download) {
        self.folder = folder
        self.bundle = bundle
        self.fetch = fetch
    }

    /// Tries the internet first, then falls back to the saved copy.
    func load() async -> (roadmap: Roadmap, source: Source) {
        do {
            let data = try await fetch(Self.dataURL)
            let roadmap = try Roadmap.decode(data)
            try? data.write(to: savedFile, options: .atomic)
            return (roadmap, .live)
        } catch {
            return saved()
        }
    }

    /// The last good download, or the copy built into the app if there is none yet.
    func saved() -> (roadmap: Roadmap, source: Source) {
        if let data = try? Data(contentsOf: savedFile), let roadmap = try? Roadmap.decode(data) {
            return (roadmap, .saved)
        }
        let bundled = bundle.url(forResource: "roadmap", withExtension: "json")
            .flatMap { try? Data(contentsOf: $0) }
            .flatMap { try? Roadmap.decode($0) }
        return (bundled ?? Roadmap(), .bundled)
    }

    private var savedFile: URL { folder.appendingPathComponent("roadmap.json") }

    // MARK: Settings (these come from Config/Settings.xcconfig through Info.plist)

    private static var dataURL: URL {
        let text = Bundle.main.object(forInfoDictionaryKey: "RoadmapURL") as? String
        return text.flatMap(URL.init(string:)) ?? URL(string: "https://invalid.invalid")!
    }

    private static var sharedFolder: URL {
        let group = Bundle.main.object(forInfoDictionaryKey: "AppGroup") as? String ?? ""
        let files = FileManager.default
        // macOS gives an address even when this build may not use the folder, so check that it works.
        if let shared = files.containerURL(forSecurityApplicationGroupIdentifier: group),
           (try? files.createDirectory(at: shared, withIntermediateDirectories: true)) != nil,
           files.isWritableFile(atPath: shared.path) {
            return shared
        }
        return files.urls(for: .cachesDirectory, in: .userDomainMask)[0]
    }

    private static func download(_ url: URL) async throws -> Data {
        let request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 15)
        let (data, response) = try await URLSession.shared.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        return data
    }
}
