import SwiftUI
import XCTest

final class RoadmapTests: XCTestCase {
    private var folder: URL!

    override func setUpWithError() throws {
        folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: folder)
    }

    private var seed: Data {
        get throws {
            let url = Bundle(for: RoadmapTests.self).url(forResource: "roadmap", withExtension: "json")
            return try Data(contentsOf: XCTUnwrap(url))
        }
    }

    private func store(_ fetch: @escaping (URL) async throws -> Data) -> RoadmapStore {
        RoadmapStore(folder: folder, bundle: Bundle(for: RoadmapTests.self), fetch: fetch)
    }

    // MARK: Reading the JSON

    func testSeedFileFillsEverySection() throws {
        let roadmap = try Roadmap.decode(seed)
        XCTAssertFalse(roadmap.stations.isEmpty)
        XCTAssertNotNil(roadmap.currentIndex)
        XCTAssertNotNil(roadmap.moduleName)
        XCTAssertNotNil(roadmap.nextStep?.label)
        XCTAssertNotNil(roadmap.link)
        XCTAssertNotNil(roadmap.weeklyCommitment?.targetHoursPerWeek)
        XCTAssertFalse(roadmap.minimumWins.isEmpty)
        XCTAssertFalse(roadmap.fdeLane.isEmpty)
        XCTAssertFalse(roadmap.dualCredibility.isEmpty)
        XCTAssertFalse(roadmap.reproductionPrereqs.isEmpty)
        XCTAssertNotNil(roadmap.papers)
    }

    func testAnyTopLevelFieldCanBeMissingOrTheWrongType() throws {
        let full = try XCTUnwrap(JSONSerialization.jsonObject(with: seed) as? [String: Any])
        for key in full.keys {
            var missing = full
            missing[key] = nil
            XCTAssertNoThrow(try Roadmap.decode(JSONSerialization.data(withJSONObject: missing)), "missing \(key)")
            var wrong = full
            wrong[key] = 42
            XCTAssertNoThrow(try Roadmap.decode(JSONSerialization.data(withJSONObject: wrong)), "wrong type \(key)")
        }
    }

    func testOneBadListItemDoesNotHideTheOthers() throws {
        let json = #"{"stations": [{"name": "A", "status": "done"}, 7, {"name": "B", "status": "current"}]}"#
        let roadmap = try Roadmap.decode(Data(json.utf8))
        XCTAssertEqual(roadmap.stations.map(\.name), ["A", "B"])
        XCTAssertEqual(roadmap.currentIndex, 1)
    }

    func testOneBadWeeklyFieldDoesNotHideTheOthers() throws {
        let json = #"{"weekly_commitment": {"target_hours_per_week": 8, "hours_logged_this_week": "three"}}"#
        let weekly = try Roadmap.decode(Data(json.utf8)).weeklyCommitment
        XCTAssertEqual(weekly?.targetHoursPerWeek, 8)
        XCTAssertNil(weekly?.hoursLoggedThisWeek)
    }

    func testOneBadInnerFieldDoesNotHideTheOthers() throws {
        let roadmap = try Roadmap.decode(Data(#"""
        {"next_step": {"label": "Read", "url": 5},
         "papers": {"verified_read": 3, "lessons_sent": "79"},
         "weekly_commitment": {"this_week_done": {"video": "yes", "paper": true}},
         "reproduction_prereqs": [{"item": "P", "done": "no"}],
         "stations": [{"name": "A", "status": 1}, {"name": "B", "status": "current"}]}
        """#.utf8))
        XCTAssertEqual(roadmap.nextStep?.label, "Read")
        XCTAssertEqual(roadmap.papers?.verifiedRead, 3)
        XCTAssertEqual(roadmap.minimumWins.map(\.name), ["Paper"])
        XCTAssertEqual(roadmap.prereqsText, "1 left")
        XCTAssertEqual(roadmap.stations.map(\.name), ["A", "B"])
        XCTAssertEqual(roadmap.currentIndex, 1)
    }

    func testBlankTextCountsAsMissing() throws {
        for json in [#"{"current_module": ""}"#, #"{"next_step": {"label": "  "}}"#, #"{"fde_lane": [{"milestone": ""}]}"#,
                     #"{"stations": [{"name": ""}]}"#, #"{"reproduction_prereqs": [{"item": ""}]}"#] {
            XCTAssertThrowsError(try Roadmap.decode(Data(json.utf8)), json)
        }
        let json = #"{"current_module": "", "stations": [{"name": "Real", "status": "current"}]}"#
        XCTAssertEqual(try Roadmap.decode(Data(json.utf8)).moduleName, "Real")
    }

    func testJSONWithNoRoadmapInItIsRejected() {
        XCTAssertThrowsError(try Roadmap.decode(Data("{}".utf8)))
        XCTAssertThrowsError(try Roadmap.decode(Data(#"{"message": "Not Found"}"#.utf8)))
        XCTAssertThrowsError(try Roadmap.decode(Data("404: Not Found".utf8)))
        let empty = #"{"stations": [], "next_step": {}, "weekly_commitment": {}, "papers": {}}"#
        XCTAssertThrowsError(try Roadmap.decode(Data(empty.utf8)))
    }

    func testFileWithOnlyOneSectionIsAccepted() {
        for json in [#"{"reproduction_prereqs": [{"item": "P"}]}"#, #"{"fde_lane": [{"milestone": "M"}]}"#,
                     #"{"papers": {"verified_read": 3}}"#, #"{"next_step": {"label": "Read"}}"#] {
            XCTAssertNoThrow(try Roadmap.decode(Data(json.utf8)), json)
        }
    }

    func testSummaryTextAndProgress() throws {
        let roadmap = try Roadmap.decode(Self.inProgress)
        XCTAssertEqual(roadmap.hoursText, "\(5.5.formatted()) of 8 h")
        XCTAssertEqual(roadmap.weekProgress, 5.5 / 8)
        XCTAssertEqual(roadmap.minimumWinText, "1 of 2")
        XCTAssertEqual(roadmap.prereqsText, "1 left")
        XCTAssertEqual(roadmap.fdeText, "1 of 2")

        XCTAssertEqual(roadmap.accent, Theme.quantum)
        var second = roadmap
        second.stations[1].status = "done"
        second.stations[2].status = "current"
        XCTAssertEqual(second.accent, Theme.ml)

        let extra = #"{"weekly_commitment": {"target_hours_per_week": 8, "hours_logged_this_week": 20}}"#
        XCTAssertEqual(try Roadmap.decode(Data(extra.utf8)).weekProgress, 1)
        let noGoal = try Roadmap.decode(Data(#"{"current_module": "A", "weekly_commitment": {"target_hours_per_week": 0}}"#.utf8))
        XCTAssertNil(noGoal.hoursText)
        XCTAssertNil(noGoal.minimumWinText)
        XCTAssertNil(noGoal.prereqsText)
        XCTAssertNil(noGoal.fdeText)
    }

    func testHoursFromAnEarlierWeekShowAsZero() throws {
        var calendar = Calendar.study
        calendar.timeZone = try XCTUnwrap(TimeZone(identifier: "Asia/Manila"))
        func day(_ text: String) throws -> Date { try Date(text + "+08:00", strategy: .iso8601) }
        let roadmap = try Roadmap.decode(Data(#"""
        {"weekly_commitment": {"target_hours_per_week": 8, "hours_logged_this_week": 6, "week_of": "2027-01-04",
                               "this_week_done": {"video": true}}}
        """#.utf8))

        let sunday = roadmap.shown(on: try day("2027-01-10T23:59:59"), calendar: calendar)
        XCTAssertEqual(sunday.hoursText, "6 of 8 h")
        XCTAssertEqual(sunday.minimumWinText, "1 of 1")
        let monday = roadmap.shown(on: try day("2027-01-11T00:00:00"), calendar: calendar)
        XCTAssertEqual(monday.hoursText, "0 of 8 h")
        XCTAssertEqual(monday.minimumWinText, "0 of 1")
        XCTAssertEqual(calendar.nextMonday(after: try day("2027-01-10T12:00:00")), try day("2027-01-11T00:00:00"))
        XCTAssertEqual(calendar.monday(of: try day("2027-01-02T12:00:00")), "2026-12-28")
    }

    func testHoursWithNoWeekStayAsTheyAre() throws {
        XCTAssertEqual(try Roadmap.decode(Self.inProgress).shown(on: .distantFuture).hoursLogged, 5.5)
        for unreadable in ["01/11/2027", "11-01-2027", " 2027-01-11", "2027-1-4", ""] {
            let json = #"{"weekly_commitment": {"target_hours_per_week": 8, "hours_logged_this_week": 5, "week_of": "\#(unreadable)"}}"#
            XCTAssertEqual(try Roadmap.decode(Data(json.utf8)).shown(on: .distantFuture).hoursLogged, 5, unreadable)
        }
    }

    func testWidgetTapOpensTheNextStepFirst() throws {
        func link(_ step: String) throws -> String? {
            let json = #"{"roadmap_url": "https://a.example/map", "next_step": {"label": "Go", "url": \#(step)}}"#
            return try Roadmap.decode(Data(json.utf8)).link?.absoluteString
        }
        XCTAssertEqual(try link(#""https://a.example/step""#), "https://a.example/step")
        for unusable in ["null", #""""#, #""step""#, #""file:///etc""#, #""https:""#, #""https://""#] {
            XCTAssertEqual(try link(unusable), "https://a.example/map", unusable)
        }
    }

    // MARK: Download and cache

    func testFirstRunWithNoNetworkShowsTheBundledCopy() async {
        let result = await store { _ in throw URLError(.notConnectedToInternet) }.load()
        XCTAssertEqual(result.source, .bundled)
        XCTAssertFalse(result.roadmap.stations.isEmpty)
    }

    func testGoodDownloadIsShownLaterWhenOffline() async {
        let json = Data(#"{"current_module": "From GitHub"}"#.utf8)
        let online = await store { _ in json }.load()
        XCTAssertEqual(online.source, .live)

        let offline = await store { _ in throw URLError(.notConnectedToInternet) }.load()
        XCTAssertEqual(offline.source, .saved)
        XCTAssertEqual(offline.roadmap.moduleName, "From GitHub")
    }

    func testBrokenDownloadDoesNotReplaceTheSavedCopy() async {
        _ = await store { _ in Data(#"{"current_module": "Good"}"#.utf8) }.load()
        let broken = await store { _ in Data(#"{"current_module": "#.utf8) }.load()
        XCTAssertEqual(broken.source, .saved)
        XCTAssertEqual(broken.roadmap.moduleName, "Good")
    }

    // MARK: Drawing

    /// Draws every layout at the smallest and largest real widget sizes, with full,
    /// nearly empty and very long data. The pictures are attached to the test report.
    @MainActor
    func testEveryLayoutDrawsWithFullEmptyAndLongData() throws {
        let long = String(repeating: "A very long name that keeps going ", count: 6)
        var later = try Roadmap.decode(seed)
        for index in 0..<3 { later.stations[index].status = "done" }
        later.stations[3].status = "current"
        later.currentModule = later.stations[3].name
        later.weeklyCommitment?.hoursLoggedThisWeek = 12.5
        later.reproductionPrereqs += later.reproductionPrereqs + later.reproductionPrereqs
        let samples: [(String, Roadmap)] = [
            ("later", later),
            ("seed", try Roadmap.decode(seed)),
            ("progress", try Roadmap.decode(Self.inProgress)),
            ("sparse", try Roadmap.decode(Data(#"{"current_module": "Only this"}"#.utf8))),
            ("long", try Roadmap.decode(Data(#"{"current_module": "\#(long)", "next_step": {"label": "\#(long)"}, "stations": [{"name": "\#(long)", "status": "current"}]}"#.utf8))),
        ]
        for (name, roadmap) in samples {
            try draw(SmallLayout(roadmap: roadmap), 141, 141, "small-min-\(name)")
            try draw(SmallLayout(roadmap: roadmap), 170, 170, "small-max-\(name)")
            try draw(MediumLayout(roadmap: roadmap), 292, 141, "medium-min-\(name)")
            try draw(MediumLayout(roadmap: roadmap), 364, 170, "medium-max-\(name)")
            try draw(LargeLayout(roadmap: roadmap), 292, 311, "large-min-\(name)")
            try draw(LargeLayout(roadmap: roadmap), 342, 342, "large-ipad-\(name)")
            try draw(LargeLayout(roadmap: roadmap), 364, 382, "large-max-\(name)")
            try draw(ExtraLargeLayout(roadmap: roadmap), 635, 306, "extralarge-min-\(name)")
            try draw(ExtraLargeLayout(roadmap: roadmap), 716, 342, "extralarge-ipad-\(name)")
            try draw(CircularLayout(roadmap: roadmap), 76, 76, "circular-\(name)", padding: 0)
            try draw(RectangularLayout(roadmap: roadmap), 160, 72, "rectangular-\(name)", padding: 0)
        }
    }

    private static let inProgress = Data(#"""
    {"stations": [{"name": "One", "phase": "Quantum", "status": "done"}, {"name": "Two", "phase": "Quantum", "status": "current"}, {"name": "Three", "phase": "Classical ML", "status": "upcoming"}],
     "weekly_commitment": {"target_hours_per_week": 8, "hours_logged_this_week": 5.5, "this_week_done": {"video": true, "paper": false}},
     "next_step": {"label": "Short step"},
     "fde_lane": [{"milestone": "M1", "status": "Done"}, {"milestone": "M2", "status": "In progress"}],
     "reproduction_prereqs": [{"item": "First", "done": true}, {"item": "Second", "done": false}]}
    """#.utf8)

    @MainActor
    private func draw(_ view: some View, _ width: CGFloat, _ height: CGFloat, _ name: String, padding: CGFloat = 16) throws {
        let card = view
            .padding(padding)
            .frame(width: width, height: height)
            .background(Theme.background)
            .clipShape(RoundedRectangle(cornerRadius: padding == 0 ? 0 : 22))
            .environment(\.colorScheme, .dark)
        let renderer = ImageRenderer(content: card)
        renderer.scale = 2
        let image = try XCTUnwrap(renderer.cgImage, name)
        XCTAssertEqual(image.width, Int(width * 2), name)
        if padding > 0 { XCTAssertTrue(marginsAreEmpty(image), "\(name) does not fit") }

        let attachment = XCTAttachment(image: platformImage(image))
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    /// Content that is too tall spills into the empty top and bottom margins.
    private func marginsAreEmpty(_ image: CGImage) -> Bool {
        let width = image.width, height = image.height
        var pixels = [UInt8](repeating: 0, count: width * height * 4)
        let context = CGContext(data: &pixels, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        context?.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        let margin = 24
        let rows = Array(4..<margin) + Array((height - margin)..<(height - 4))
        return rows.allSatisfy { row in
            (50..<(width - 50)).allSatisfy { pixels[(row * width + $0) * 4 + 1] < 60 }
        }
    }

    #if os(macOS)
    private func platformImage(_ image: CGImage) -> NSImage { NSImage(cgImage: image, size: .zero) }
    #else
    private func platformImage(_ image: CGImage) -> UIImage { UIImage(cgImage: image) }
    #endif
}
