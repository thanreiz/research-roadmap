import SwiftUI

@main
struct ResearchRoadmapApp: App {
    var body: some Scene {
        #if os(macOS)
        // One window only, so tapping a widget never opens a second one.
        Window("Research Roadmap", id: "roadmap") { screen }
            .defaultSize(width: 440, height: 820)
        #else
        WindowGroup { screen }
        #endif
    }

    private var screen: some View {
        RoadmapScreen().preferredColorScheme(.dark)
    }
}
