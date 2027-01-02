import Foundation

/// Everything in roadmap.json that the app shows. Every field can be missing.
struct Roadmap: Decodable {
    var updated: String?
    var roadmapUrl: String?
    var stations: [Station] = []
    var currentModule: String?
    var nextStep: NextStep?
    var fdeLane: [Milestone] = []
    var reproductionPrereqs: [Prereq] = []
    var papers: Papers?
    var dualCredibility: [Milestone] = []
    var weeklyCommitment: WeeklyCommitment?

    struct Station: Decodable {
        var name: String
        @Lenient var phase: String?
        @Lenient var status: String?
        var isQuantum: Bool { phase?.localizedCaseInsensitiveContains("quantum") ?? false }
    }

    struct NextStep: Decodable {
        @Lenient var label: String?
        @Lenient var url: String?
    }

    /// Used for both `fde_lane` and `dual_credibility`.
    struct Milestone: Decodable {
        var milestone: String
        @Lenient var status: String?
    }

    struct Prereq: Decodable {
        var item: String
        @Lenient var done: Bool?
    }

    struct Papers: Decodable {
        @Lenient var lessonsSent: Int?
        @Lenient var verifiedRead: Int?
    }

    struct WeeklyCommitment: Decodable {
        @Lenient var targetHoursPerWeek: Double?
        @Lenient var hoursLoggedThisWeek: Double?
        /// The Monday these hours belong to, such as "2027-01-04".
        @Lenient var weekOf: String?
        @Lenient var thisWeekDone: ThisWeekDone?
    }

    struct ThisWeekDone: Decodable {
        @Lenient var video: Bool?
        @Lenient var paper: Bool?
    }
}

// MARK: - Values the views need

extension Roadmap {
    var currentIndex: Int? { stations.firstIndex { $0.status.matches("current") } }
    var moduleName: String? { currentModule ?? currentIndex.map { stations[$0].name } }
    /// Opens when a widget is tapped: the next step, or the full roadmap if it has no link.
    var link: URL? {
        [nextStep?.url, roadmapUrl].compactMap { $0.flatMap(URL.init(string:)) }.first(where: \.isWebPage)
    }
    /// The weekly goal, or nil if it is missing or zero.
    var targetHours: Double? { weeklyCommitment?.targetHoursPerWeek.flatMap { $0 > 0 ? $0 : nil } }
    var hoursLogged: Double { max(weeklyCommitment?.hoursLoggedThisWeek ?? 0, 0) }
    /// From 0 to 1.
    var weekProgress: Double { targetHours.map { min(max(hoursLogged / $0, 0), 1) } ?? 0 }
    var hoursText: String? { targetHours.map { "\(hoursLogged.formatted()) of \($0.formatted()) h" } }

    var minimumWinText: String? {
        minimumWins.isEmpty ? nil : "\(minimumWins.filter(\.done).count) of \(minimumWins.count)"
    }
    var prereqsText: String? {
        reproductionPrereqs.isEmpty ? nil : "\(reproductionPrereqs.filter { $0.done != true }.count) left"
    }
    var fdeText: String? {
        fdeLane.isEmpty ? nil : "\(fdeLane.filter { $0.status.matches("done") }.count) of \(fdeLane.count)"
    }

    var hasContent: Bool {
        moduleName != nil || nextStep?.label != nil || targetHours != nil || papers?.verifiedRead != nil
            || !minimumWins.isEmpty || !stations.isEmpty || !fdeLane.isEmpty
            || !dualCredibility.isEmpty || !reproductionPrereqs.isEmpty
    }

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

// MARK: - A new week starts at zero

extension Roadmap {
    /// The roadmap as it should look on `date`. Hours and minimum wins from an earlier week count as zero.
    /// A `week_of` that is not written like "2027-01-04" is ignored.
    func shown(on date: Date, calendar: Calendar = .study) -> Roadmap {
        guard let weekOf = weeklyCommitment?.weekOf,
              weekOf.wholeMatch(of: /[0-9]{4}-[0-9]{2}-[0-9]{2}/) != nil,
              weekOf < calendar.monday(of: date) else { return self }
        var copy = self
        copy.weeklyCommitment?.hoursLoggedThisWeek = 0
        if let done = weeklyCommitment?.thisWeekDone {
            copy.weeklyCommitment?.thisWeekDone = ThisWeekDone(video: done.video.map { _ in false },
                                                              paper: done.paper.map { _ in false })
        }
        return copy
    }
}

extension Calendar {
    /// Weeks start on Monday, in the device's time zone.
    static var study: Calendar { Calendar(identifier: .iso8601) }

    /// The Monday of this week as text, such as "2027-01-04". Text in this form sorts by date.
    func monday(of date: Date) -> String {
        let start = dateInterval(of: .weekOfYear, for: date)?.start ?? date
        let day = dateComponents([.year, .month, .day], from: start)
        return String(format: "%04d-%02d-%02d", day.year ?? 0, day.month ?? 0, day.day ?? 0)
    }

    func nextMonday(after date: Date) -> Date? { dateInterval(of: .weekOfYear, for: date)?.end }
}

extension URL {
    var isWebPage: Bool { ["http", "https"].contains(scheme?.lowercased()) && host()?.isEmpty == false }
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
        case updated, roadmapUrl, stations, currentModule, nextStep, fdeLane
        case reproductionPrereqs, papers, dualCredibility, weeklyCommitment
    }

    init(from decoder: Decoder) throws {
        let json = try decoder.container(keyedBy: CodingKeys.self)
        updated = json.value(.updated)
        roadmapUrl = json.value(.roadmapUrl)
        stations = json.list(.stations).filter { !$0.name.isBlank }
        currentModule = json.value(.currentModule)
        nextStep = json.value(.nextStep)
        fdeLane = json.list(.fdeLane).filter { !$0.milestone.isBlank }
        reproductionPrereqs = json.list(.reproductionPrereqs).filter { !$0.item.isBlank }
        papers = json.value(.papers)
        dualCredibility = json.list(.dualCredibility).filter { !$0.milestone.isBlank }
        weeklyCommitment = json.value(.weeklyCommitment)
    }
}

/// Gives nil when a field is missing, blank or the wrong type, so the fields beside it still show.
@propertyWrapper
struct Lenient<Value: Decodable>: Decodable {
    var wrappedValue: Value?

    init(wrappedValue: Value?) { self.wrappedValue = wrappedValue }

    init(from decoder: Decoder) {
        let value = try? Value(from: decoder)
        wrappedValue = (value as? String)?.isBlank == true ? nil : value
    }
}

private extension String {
    var isBlank: Bool { allSatisfy(\.isWhitespace) }
}

private extension KeyedDecodingContainer {
    /// Swift calls this for every `@Lenient` field.
    func decode<T>(_ type: Lenient<T>.Type, forKey key: Key) throws -> Lenient<T> {
        try decodeIfPresent(type, forKey: key) ?? Lenient(wrappedValue: nil)
    }

    func value<T: Decodable>(_ key: Key) -> T? {
        (try? decode(Lenient<T>.self, forKey: key))?.wrappedValue
    }

    /// Reads a list and skips any item that cannot be read.
    func list<T: Decodable>(_ key: Key) -> [T] {
        let items: [Lenient<T>]? = value(key)
        return items?.compactMap(\.wrappedValue) ?? []
    }
}
