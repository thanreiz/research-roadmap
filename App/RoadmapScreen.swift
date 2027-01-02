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
            VStack(alignment: .leading, spacing: 34) {
                nextStep
                if roadmap.targetHours != nil || !roadmap.minimumWins.isEmpty {
                    WeekSection(roadmap: roadmap, size: 15)
                }
                if !roadmap.stations.isEmpty { stations }
                ItemList(title: "Before first reproduction", items: roadmap.prereqItems, size: 15, lines: nil)
                ItemList(title: "FDE lane", items: roadmap.fdeItems, size: 15, lines: nil)
                ItemList(title: "Coming up", items: roadmap.comingUp, size: 15, lines: nil)
                InfoRow("Papers verified", papersText, size: 15)
                refreshRow
            }
            .padding(24)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
        }
        .foregroundStyle(.white)
        .background(Theme.background.ignoresSafeArea())
        .onAppear { show(store.saved()) }
        .onChange(of: scenePhase, initial: true) {
            if scenePhase == .active { Task { await refresh() } }
        }
        // Resets the week at Monday midnight if the app is left open.
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: DispatchQueue.main)) { _ in
            roadmap = roadmap.shown(on: .now)
        }
        // Tapping a widget opens this app with the next step's link, so pass it on to the browser.
        .onOpenURL { url in
            if url.isWebPage { openURL(url) }
        }
    }

    private func refresh() async {
        guard !isLoading else { return }
        isLoading = true
        roadmap = roadmap.shown(on: .now)
        show(await store.load())
        isLoading = false
        WidgetCenter.shared.reloadAllTimelines()
    }

    private func show(_ result: (roadmap: Roadmap, source: RoadmapStore.Source)) {
        roadmap = result.roadmap.shown(on: .now)
        source = result.source
    }

    // MARK: Sections

    private var nextStep: some View {
        VStack(alignment: .leading, spacing: 8) {
            ModuleTitle(roadmap: roadmap, size: 32, lines: nil)
            NextStepText(roadmap: roadmap, size: 16)
            if let url = roadmap.nextStep?.url.flatMap(URL.init(string:)) {
                Link("Open", destination: url).font(.system(size: 15)).foregroundStyle(roadmap.accent)
            }
        }
    }

    private var stations: some View {
        VStack(alignment: .leading, spacing: 11) {
            ForEach(roadmap.stations.indices, id: \.self) { index in
                let station = roadmap.stations[index]
                let isCurrent = station.status.matches("current")
                let isDone = station.status.matches("done")
                HStack(spacing: 12) {
                    Circle()
                        .fill(isCurrent ? roadmap.accent : isDone ? .white : Theme.track)
                        .frame(width: 7, height: 7)
                    Text(station.name.withoutParentheses)
                        .font(.system(size: 15, weight: isCurrent ? .semibold : .regular))
                        .foregroundStyle(isCurrent ? .white : Theme.dim)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(station.name), \(isCurrent ? "you are here" : isDone ? "done" : "later")")
            }
        }
    }

    private var papersText: String? {
        guard let verified = roadmap.papers?.verifiedRead else { return nil }
        return roadmap.papers?.lessonsSent.map { "\(verified) of \($0)" } ?? "\(verified)"
    }

    private var refreshRow: some View {
        HStack {
            Button("Refresh now") { Task { await refresh() } }
                .buttonStyle(.plain)
                .foregroundStyle(roadmap.accent)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
                .disabled(isLoading)
            Spacer()
            Text(statusText).foregroundStyle(Theme.dim).multilineTextAlignment(.trailing)
        }
        .font(.system(size: 15))
    }

    private var statusText: String {
        if isLoading { return "Checking…" }
        let date = roadmap.updated ?? ""
        switch source {
        case .live: return date
        case .saved: return "Could not update\nSaved copy \(date)"
        case .bundled: return "Could not update\nBuilt-in copy \(date)"
        }
    }
}
