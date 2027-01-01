import SwiftUI
import WidgetKit

enum Theme {
    static let quantum = Color(red: 0.38, green: 0.78, blue: 0.95)
    static let ml = Color(red: 0.95, green: 0.55, blue: 0.51)
    static let background = Color(red: 0.08, green: 0.08, blue: 0.09)
    static let dim = Color.white.opacity(0.62)
    static let track = Color.white.opacity(0.2)
}

extension Roadmap {
    /// The only color on screen: blue on the quantum track, coral on the others.
    var accent: Color {
        guard let currentIndex else { return Theme.quantum }
        return stations[currentIndex].isQuantum ? Theme.quantum : Theme.ml
    }
}

// MARK: - Where you are

/// The current module, with "1 of 8" beside it.
struct TitleRow: View {
    let roadmap: Roadmap
    let size: CGFloat
    var lines = 1

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            ModuleTitle(roadmap: roadmap, size: size, lines: lines)
            Spacer(minLength: 0)
            if let index = roadmap.currentIndex {
                Text("\(index + 1) of \(roadmap.stations.count)")
                    .font(.system(size: 13)).monospacedDigit().foregroundStyle(Theme.dim).fixedSize()
            }
        }
    }
}

struct ModuleTitle: View {
    let roadmap: Roadmap
    let size: CGFloat
    var lines: Int? = 2

    var body: some View {
        Text(roadmap.moduleName?.withoutParentheses ?? "Research Roadmap")
            .font(.system(size: size, weight: .semibold))
            .lineLimit(lines)
            .minimumScaleFactor(0.6)
    }
}

/// One bar per module: white = done, color = now, gray = later.
struct RoadmapBars: View {
    let roadmap: Roadmap
    @Environment(\.widgetRenderingMode) private var renderingMode

    var body: some View {
        if !roadmap.stations.isEmpty {
            HStack(spacing: 4) {
                ForEach(roadmap.stations.indices, id: \.self) { index in
                    let status = roadmap.stations[index].status
                    let isCurrent = status.matches("current")
                    Capsule()
                        .fill(isCurrent ? roadmap.accent : status.matches("done") ? doneColor : Theme.track)
                        .widgetAccentable(isCurrent)
                }
            }
            .frame(height: 4)
            .accessibilityHidden(true)
        }
    }

    /// Tinted widgets lose their colors, so finished bars get dimmer than the current one.
    private var doneColor: Color { renderingMode == .fullColor ? .white : .white.opacity(0.5) }
}

// MARK: - What to do next

struct NextStepText: View {
    let roadmap: Roadmap
    let size: CGFloat
    var lines: Int?

    var body: some View {
        if let label = roadmap.nextStep?.label {
            Text(label).font(.system(size: size)).lineLimit(lines)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityLabel("Next step: \(label)")
        }
    }
}

// MARK: - How the week is going

struct HoursBar: View {
    let roadmap: Roadmap

    var body: some View {
        if roadmap.targetHours != nil {
            GeometryReader { space in
                Capsule().fill(Theme.track)
                Capsule().fill(roadmap.accent)
                    .frame(width: space.size.width * roadmap.weekProgress)
                    .widgetAccentable()
            }
            .frame(height: 4)
            .accessibilityHidden(true)
        }
    }
}

/// A gray label with its value on the right. Nothing is drawn without a value.
struct InfoRow: View {
    let label: String
    let value: String?
    var size: CGFloat = 13

    init(_ label: String, _ value: String?, size: CGFloat = 13) {
        self.label = label
        self.value = value
        self.size = size
    }

    var body: some View {
        if let value {
            HStack(spacing: 12) {
                Text(label).foregroundStyle(Theme.dim)
                Spacer(minLength: 0)
                Text(value).monospacedDigit()
            }
            .font(.system(size: size))
            .lineLimit(1)
            .accessibilityElement(children: .combine)
        }
    }
}

/// Hours, their bar, and which minimum wins are done.
struct WeekSection: View {
    let roadmap: Roadmap
    var size: CGFloat = 13

    var body: some View {
        VStack(spacing: 9) {
            InfoRow("This week", roadmap.hoursText, size: size)
            HoursBar(roadmap: roadmap)
            if !roadmap.minimumWins.isEmpty {
                HStack(spacing: 10) {
                    Text("Minimum win").foregroundStyle(Theme.dim)
                    Spacer(minLength: 0)
                    ForEach(roadmap.minimumWins, id: \.name) { win in
                        Text((win.done ? "✓ " : "") + win.name)
                            .foregroundStyle(win.done ? .white : Theme.dim)
                            .accessibilityLabel("\(win.name), \(win.done ? "done" : "not done")")
                    }
                }
                .font(.system(size: size))
                .lineLimit(1)
            }
        }
    }
}

// MARK: - Lists

/// A gray heading over plain lines. Finished items turn gray with a check mark.
struct ItemList: View {
    struct Item {
        let text: String
        let done: Bool
    }

    let title: String
    let items: [Item]
    var size: CGFloat = 13
    var lines: Int? = 2

    var body: some View {
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: size * 0.5) {
                Text(title).foregroundStyle(Theme.dim).lineLimit(1)
                ForEach(items.indices, id: \.self) { index in
                    let item = items[index]
                    Text((item.done ? "✓ " : "") + item.text)
                        .foregroundStyle(item.done ? Theme.dim : .white)
                        .lineLimit(lines)
                        .accessibilityLabel("\(item.text), \(item.done ? "done" : "not done")")
                }
            }
            .font(.system(size: size))
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

extension Roadmap {
    var prereqItems: [ItemList.Item] {
        reproductionPrereqs.map { .init(text: $0.item, done: $0.done == true) }
    }
    var fdeItems: [ItemList.Item] {
        fdeLane.map { .init(text: $0.milestone, done: $0.status.matches("done")) }
    }
    var comingUp: [ItemList.Item] {
        sortedCredibility.map { .init(text: $0.milestone, done: $0.status.matches("done")) }
    }
}
