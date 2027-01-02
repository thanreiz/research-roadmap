import SwiftUI
import WidgetKit

@main
struct RoadmapWidgets: WidgetBundle {
    var body: some Widget { RoadmapWidget() }
}

struct RoadmapWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "RoadmapWidget", provider: RoadmapProvider()) { entry in
            RoadmapWidgetView(roadmap: entry.roadmap)
                .widgetURL(entry.roadmap.link)
                .containerBackground(Theme.background, for: .widget)
                .environment(\.colorScheme, .dark)
        }
        .configurationDisplayName("Research Roadmap")
        .description("Where you are, your next step and your study hours.")
        .supportedFamilies(Self.families)
    }

    private static var families: [WidgetFamily] {
        #if os(macOS)
        [.systemSmall, .systemMedium, .systemLarge]
        #else
        // iOS only offers Extra Large on iPad.
        [.systemSmall, .systemMedium, .systemLarge, .systemExtraLarge, .accessoryCircular, .accessoryRectangular]
        #endif
    }
}

struct RoadmapEntry: TimelineEntry {
    let date: Date
    let roadmap: Roadmap
}

struct RoadmapProvider: TimelineProvider {
    private let refreshInterval: TimeInterval = 3 * 60 * 60
    private let store = RoadmapStore()

    func placeholder(in context: Context) -> RoadmapEntry {
        RoadmapEntry(date: .now, roadmap: store.saved().roadmap.shown(on: .now))
    }

    func getSnapshot(in context: Context, completion: @escaping (RoadmapEntry) -> Void) {
        completion(placeholder(in: context))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<RoadmapEntry>) -> Void) {
        Task {
            let roadmap = await store.load().roadmap
            let now = Date.now
            // The second entry resets the week at Monday midnight, even without internet.
            let entries = [now, Calendar.study.nextMonday(after: now)].compactMap { $0 }.map {
                RoadmapEntry(date: $0, roadmap: roadmap.shown(on: $0))
            }
            completion(Timeline(entries: entries, policy: .after(now + refreshInterval)))
        }
    }
}

struct RoadmapWidgetView: View {
    let roadmap: Roadmap
    @Environment(\.widgetFamily) private var family

    var body: some View {
        switch family {
        case .systemMedium: MediumLayout(roadmap: roadmap)
        case .systemLarge: LargeLayout(roadmap: roadmap)
        case .systemExtraLarge: ExtraLargeLayout(roadmap: roadmap)
        #if os(iOS)
        case .accessoryCircular: CircularLayout(roadmap: roadmap)
        case .accessoryRectangular: RectangularLayout(roadmap: roadmap)
        #endif
        default: SmallLayout(roadmap: roadmap)
        }
    }
}
