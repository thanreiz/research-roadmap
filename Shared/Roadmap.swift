import Foundation

/// Everything in roadmap.json that the app shows. Every field can be missing.
struct Roadmap: Decodable {
    var updated: String?
    var roadmapUrl: String?
    var goal: String?
    var stations: [Station] = []
    var currentModule: String?
    var nextStep: NextStep?
    var fdeLane: [Milestone] = []
    var reproductionPrereqs: [Prereq] = []
    var papers: Papers?
    var dualCredibility: [Milestone] = []
    var timeline: [Period] = []
    var weeklyCommitment: WeeklyCommitment?

    struct Station: Decodable {
        var name: String
        var phase: String?
        var status: String?
        var isQuantum: Bool { phase?.localizedCaseInsensitiveContains("quantum") ?? false }
    }

    struct NextStep: Decodable {
        var label: String?
        var url: String?
    }

    /// Used for both `fde_lane` and `dual_credibility`.
    struct Milestone: Decodable {
        var milestone: String
        var status: String?
        var academe: String?
        var industry: String?
    }

    struct Prereq: Decodable {
        var item: String
        var done: Bool?
    }

    struct Papers: Decodable {
        var lessonsSent: Int?
        var verifiedRead: Int?
        var unverified: Int?
    }

    struct Period: Decodable {
        var period: String
        var focus: String?
        var status: String?
    }

    struct WeeklyCommitment: Decodable {
        var era: String?
        var targetHoursPerWeek: Double?
        var hoursLoggedThisWeek: Double?
        var thisWeekDone: ThisWeekDone?
        var streakWeeks: Int?
    }

    struct ThisWeekDone: Decodable {
        var video: Bool?
        var paper: Bool?
    }
}

// MARK: - Values the views need

extension Roadmap {
    var title: String { weeklyCommitment?.era ?? "Research Roadmap" }
    var currentIndex: Int? { stations.firstIndex { $0.status.matches("current") } }
    var moduleName: String? { currentModule ?? currentIndex.map { stations[$0].name } }
    var link: URL? { roadmapUrl.flatMap(URL.init(string:)) }
    /// The weekly goal, or nil if it is missing or zero.
    var targetHours: Double? { weeklyCommitment?.targetHoursPerWeek.flatMap { $0 > 0 ? $0 : nil } }
    var hasPapers: Bool { papers?.verifiedRead != nil || papers?.unverified != nil || papers?.lessonsSent != nil }
    var hasContent: Bool {
        weeklyCommitment?.era != nil || weeklyCommitment?.streakWeeks != nil
            || moduleName != nil || nextStep?.label != nil || targetHours != nil || hasPapers || !minimumWins.isEmpty
            || !stations.isEmpty || !timeline.isEmpty || !fdeLane.isEmpty
            || !dualCredibility.isEmpty || !reproductionPrereqs.isEmpty
    }
    var prereqsLeft: Int { reproductionPrereqs.filter { $0.done != true }.count }

    var minimumWins: [(name: String, done: Bool)] {
        let done = weeklyCommitment?.thisWeekDone
        return [("Video", done?.video), ("Paper", done?.paper)].compactMap { name, value in
            value.map { (name, $0) }
        }
    }

    /// Dated "Upcoming" milestones first, finished ones last.
    var sortedCredibility: [Milestone] {
        dualCredibility.filter { $0.status.matches("upcoming") }
            + dualCredibility.filter { !$0.status.matches("upcoming") && !$0.status.matches("done") }
            + dualCredibility.filter { $0.status.matches("done") }
    }
}

extension Optional where Wrapped == String {
    /// Compares a status such as "In progress" without caring about capital letters.
    func matches(_ status: String) -> Bool { self?.lowercased() == status }
}

extension String {
    /// "Math for ML (probability/stats)" becomes "Math for ML", for tight spaces.
    var withoutParentheses: String {
        replacingOccurrences(of: #"\s*\([^)]*\)"#, with: "", options: .regularExpression)
    }
}

// MARK: - Forgiving decoding

extension Roadmap {
    struct NoRoadmapInFile: Error {}

    static func decode(_ data: Data) throws -> Roadmap {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let roadmap = try decoder.decode(Roadmap.self, from: data)
        // A file with nothing to show must not replace the saved copy.
        guard roadmap.hasContent else { throw NoRoadmapInFile() }
        return roadmap
    }

    enum CodingKeys: CodingKey {
        case updated, roadmapUrl, goal, stations, currentModule, nextStep, fdeLane
        case reproductionPrereqs, papers, dualCredibility, timeline, weeklyCommitment
    }

    init(from decoder: Decoder) throws {
        let json = try decoder.container(keyedBy: CodingKeys.self)
        updated = json.value(.updated)
        roadmapUrl = json.value(.roadmapUrl)
        goal = json.value(.goal)
        stations = json.list(.stations)
        currentModule = json.value(.currentModule)
        nextStep = json.value(.nextStep)
        fdeLane = json.list(.fdeLane)
        reproductionPrereqs = json.list(.reproductionPrereqs)
        papers = json.value(.papers)
        dualCredibility = json.list(.dualCredibility)
        timeline = json.list(.timeline)
        weeklyCommitment = json.value(.weeklyCommitment)
    }
}

extension Roadmap.WeeklyCommitment {
    enum CodingKeys: CodingKey {
        case era, targetHoursPerWeek, hoursLoggedThisWeek, thisWeekDone, streakWeeks
    }

    init(from decoder: Decoder) throws {
        let json = try decoder.container(keyedBy: CodingKeys.self)
        era = json.value(.era)
        targetHoursPerWeek = json.value(.targetHoursPerWeek)
        hoursLoggedThisWeek = json.value(.hoursLoggedThisWeek)
        thisWeekDone = json.value(.thisWeekDone)
        streakWeeks = json.value(.streakWeeks)
    }
}

/// Holds one list item, or nil if that item could not be read.
private struct Lossy<Value: Decodable>: Decodable {
    let value: Value?
    init(from decoder: Decoder) { value = try? Value(from: decoder) }
}

private extension KeyedDecodingContainer {
    /// Reads a field, or gives nil if it is missing or has the wrong type.
    func value<T: Decodable>(_ key: Key) -> T? { try? decode(T.self, forKey: key) }

    /// Reads a list and skips any item that cannot be read.
    func list<T: Decodable>(_ key: Key) -> [T] {
        let items: [Lossy<T>]? = value(key)
        return items?.compactMap(\.value) ?? []
    }
}
