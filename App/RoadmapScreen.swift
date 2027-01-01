import SwiftUI
import WidgetKit

struct RoadmapScreen: View {
    private let store = RoadmapStore()
    @State private var roadmap = Roadmap()
    @State private var source = RoadmapStore.Source.saved
    @State private var isLoading = false
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Header(roadmap: roadmap, size: 20, showsStreak: true).padding(.horizontal, 2)
                nextStep
                stations
                Card("2027", show: !roadmap.timeline.isEmpty) { TimelineRows(roadmap: roadmap, lines: nil) }
                Card("This week", show: !roadmap.minimumWins.isEmpty) { MinimumWins(roadmap: roadmap) }
                Card("Papers", show: roadmap.hasPapers) { PapersRow(roadmap: roadmap) }
                Card("Dual credibility", show: !roadmap.dualCredibility.isEmpty) {
                    CredibilityRows(roadmap: roadmap, lines: nil)
                }
                Card("FDE lane", show: !roadmap.fdeLane.isEmpty) { FDEPills(roadmap: roadmap, stacked: true) }
                Card("Before first reproduction: \(roadmap.prereqsLeft) left", show: !roadmap.reproductionPrereqs.isEmpty) {
                    Checklist(roadmap: roadmap)
                }
                refreshButton
            }
            .padding(16)
            .frame(maxWidth: 600)
            .frame(maxWidth: .infinity)
        }
        .foregroundStyle(.white)
        .background(Theme.background.ignoresSafeArea())
        .onAppear { (roadmap, source) = store.saved() }
        .onChange(of: scenePhase, initial: true) {
            if scenePhase == .active { Task { await refresh() } }
        }
        // Tapping a widget opens this app with the roadmap link, so pass it on to the browser.
        .onOpenURL { url in
            if ["http", "https"].contains(url.scheme?.lowercased()) { openURL(url) }
        }
    }

    private func refresh() async {
        guard !isLoading else { return }
        isLoading = true
        (roadmap, source) = await store.load()
        isLoading = false
        WidgetCenter.shared.reloadAllTimelines()
    }

    // MARK: Sections

    private var nextStep: some View {
        Card(show: roadmap.nextStep?.label != nil || roadmap.targetHours != nil) {
            HStack(spacing: 14) {
                HoursRing(roadmap: roadmap, size: 60)
                VStack(alignment: .leading, spacing: 6) {
                    NextStepText(roadmap: roadmap, size: 14, lines: nil)
                    if let url = roadmap.nextStep?.url.flatMap(URL.init(string:)) {
                        Link("Open", destination: url).font(.round(13, .semibold)).foregroundStyle(Theme.quantum)
                    }
                }
            }
        }
    }

    private var stations: some View {
        Card("Roadmap", show: !roadmap.stations.isEmpty) {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(roadmap.stations.indices, id: \.self) { index in
                    let station = roadmap.stations[index]
                    let isNewPhase = index == 0 || roadmap.stations[index - 1].phase != station.phase
                    let isLastOfPhase = index == roadmap.stations.count - 1 || roadmap.stations[index + 1].phase != station.phase
                    if isNewPhase, let phase = station.phase {
                        Text(phase).font(.round(11, .semibold)).foregroundStyle(station.color).padding(.bottom, 7)
                    }
                    HStack(alignment: .top, spacing: 10) {
                        VStack(spacing: 0) {
                            StationDot(station: station)
                            if !isLastOfPhase { Rectangle().fill(Theme.track).frame(width: 2) }
                        }
                        .frame(width: 18)
                        VStack(alignment: .leading, spacing: 0) {
                            Text(station.name)
                                .font(.round(14, station.status.matches("current") ? .semibold : .regular))
                            if station.status.matches("current") {
                                Text("You are here").font(.round(12, .semibold)).foregroundStyle(Theme.quantum)
                            }
                        }
                        .padding(.bottom, 9)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private var refreshButton: some View {
        VStack(spacing: 8) {
            Button {
                Task { await refresh() }
            } label: {
                Text(isLoading ? "Refreshing…" : "Refresh now")
                    .font(.round(15, .semibold))
                    .foregroundStyle(.black)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(.white, in: RoundedRectangle(cornerRadius: 14))
            }
            .buttonStyle(.plain)
            .disabled(isLoading)

            Text(statusText).font(.round(12)).foregroundStyle(Theme.dim)
        }
        .frame(maxWidth: .infinity)
    }

    private var statusText: String {
        let date = roadmap.updated.map { " from \($0)" } ?? ""
        if isLoading { return "Checking for changes…" }
        switch source {
        case .live: return "Showing the latest roadmap\(date)"
        case .saved: return "Could not update. Showing the saved copy\(date)"
        case .bundled: return "Could not update. Showing the built-in copy\(date)"
        }
    }
}

private struct Card<Content: View>: View {
    var title: String?
    let show: Bool
    let content: Content

    init(_ title: String? = nil, show: Bool, @ViewBuilder content: () -> Content) {
        self.title = title
        self.show = show
        self.content = content()
    }

    var body: some View {
        if show {
            VStack(alignment: .leading, spacing: 6) {
                if let title {
                    Text(title).font(.round(12, .medium)).foregroundStyle(Theme.dim)
                }
                content
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 16))
        }
    }
}
