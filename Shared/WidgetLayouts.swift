import SwiftUI
import WidgetKit

struct SmallLayout: View {
    let roadmap: Roadmap

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ViewThatFits(in: .horizontal) {
                ModuleTitle(roadmap: roadmap, size: 18, lines: 1).fixedSize()
                ModuleTitle(roadmap: roadmap, size: 15.5, lines: 1).fixedSize()
                ModuleTitle(roadmap: roadmap, size: 18)
            }
            .layoutPriority(1)
            NextStepText(roadmap: roadmap, size: 12, lines: 3).foregroundStyle(Theme.dim).padding(.top, 4)
            Spacer(minLength: 4)
            VStack(alignment: .leading, spacing: 6) {
                if let hours = roadmap.hoursText { Text(hours).font(.system(size: 12)).monospacedDigit() }
                HoursBar(roadmap: roadmap)
            }
            .layoutPriority(1)
        }
        .fillsWidget()
    }
}

struct MediumLayout: View {
    let roadmap: Roadmap

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            TitleRow(roadmap: roadmap, size: 24).layoutPriority(1)
            RoadmapBars(roadmap: roadmap).padding(.top, 8)
            Spacer(minLength: 4)
            NextStepText(roadmap: roadmap, size: 14, lines: 2)
            Spacer(minLength: 4)
            InfoRow("This week", roadmap.hoursText, size: 12).layoutPriority(1)
        }
        .fillsWidget()
    }
}

struct LargeLayout: View {
    let roadmap: Roadmap

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            TitleRow(roadmap: roadmap, size: 28, lines: 2).layoutPriority(1)
            RoadmapBars(roadmap: roadmap).padding(.top, 12)
            NextStepText(roadmap: roadmap, size: 17, lines: 4).padding(.top, 18)
            Spacer(minLength: 8)
            VStack(spacing: 4) {
                InfoRow("This week", roadmap.hoursText)
                InfoRow("Minimum win", roadmap.minimumWinText)
                InfoRow("Before reproduction", roadmap.prereqsText)
                InfoRow("FDE lane", roadmap.fdeText)
                InfoRow("Papers verified", roadmap.papers?.verifiedRead.map { "\($0)" })
            }
            .layoutPriority(1)
        }
        .fillsWidget()
    }
}

struct ExtraLargeLayout: View {
    let roadmap: Roadmap

    /// A long checklist would push the title out, so it shows only what is left, up to six items.
    private var prereqs: [ItemList.Item] {
        let items = roadmap.prereqItems
        return items.count > 6 ? Array(items.filter { !$0.done }.prefix(6)) : items
    }

    private var comingUp: [ItemList.Item] {
        roadmap.comingUp.prefix(3).map { .init(text: $0.text.withoutParentheses, done: $0.done) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            TitleRow(roadmap: roadmap, size: 30)
            RoadmapBars(roadmap: roadmap).padding(.top, 12)
            HStack(alignment: .top, spacing: 32) {
                VStack(alignment: .leading, spacing: 0) {
                    NextStepText(roadmap: roadmap, size: 16, lines: 5)
                    Spacer(minLength: 8)
                    WeekSection(roadmap: roadmap).layoutPriority(1)
                }
                .frame(maxWidth: .infinity)
                ItemList(title: "Before first reproduction", items: prereqs)
                ItemList(title: "Coming up", items: comingUp)
            }
            .padding(.top, 24)
        }
        .fillsWidget()
    }
}

// MARK: - Lock Screen

struct CircularLayout: View {
    let roadmap: Roadmap

    var body: some View {
        if let hours = roadmap.hoursText {
            ZStack {
                Circle().inset(by: 3).stroke(Theme.track, lineWidth: 5)
                Circle().inset(by: 3)
                    .trim(from: 0, to: roadmap.weekProgress)
                    .stroke(.white, style: StrokeStyle(lineWidth: 5, lineCap: roadmap.weekProgress > 0 ? .round : .butt))
                    .rotationEffect(.degrees(-90))
                    .widgetAccentable()
                Text(roadmap.hoursLogged.formatted())
                    .font(.system(size: 22, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .padding(12)
            }
            .foregroundStyle(.white)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(hours) this week")
        }
    }
}

struct RectangularLayout: View {
    let roadmap: Roadmap

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            ModuleTitle(roadmap: roadmap, size: 15, lines: 1).widgetAccentable()
            NextStepText(roadmap: roadmap, size: 13, lines: 2).opacity(0.85)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .foregroundStyle(.white)
    }
}

private extension View {
    func fillsWidget() -> some View {
        frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading).foregroundStyle(.white)
    }
}
