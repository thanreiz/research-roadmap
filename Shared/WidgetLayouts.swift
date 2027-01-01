import SwiftUI
import WidgetKit

struct SmallLayout: View {
    let roadmap: Roadmap

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Header(roadmap: roadmap)
            Spacer(minLength: 2)
            HStack(spacing: 9) {
                HoursRing(roadmap: roadmap, size: 44)
                if let module = roadmap.moduleName {
                    VStack(alignment: .leading, spacing: 0) {
                        SectionLabel("Now")
                        Text(module)
                            .font(.round(13, .semibold))
                            .foregroundStyle(Theme.quantum)
                            .lineLimit(2)
                            .minimumScaleFactor(0.8)
                            .fixedSize(horizontal: false, vertical: true)
                            .widgetAccentable()
                    }
                }
            }
            Spacer(minLength: 2)
            NextStepText(roadmap: roadmap, size: 11)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .foregroundStyle(.white)
    }
}

struct MediumLayout: View {
    let roadmap: Roadmap

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Header(roadmap: roadmap)
            Spacer(minLength: 2)
            CompactLine(roadmap: roadmap)
            Spacer(minLength: 2)
            HStack(spacing: 12) {
                NextStepText(roadmap: roadmap)
                HoursRing(roadmap: roadmap, size: 46)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .foregroundStyle(.white)
    }
}

struct LargeLayout: View {
    let roadmap: Roadmap

    var body: some View {
        // Smaller iPhones and iPads have less room, so the least urgent rows go first.
        ViewThatFits(in: .vertical) {
            content(showsTimeline: true, showsPapers: true)
            content(showsTimeline: false, showsPapers: true)
            content(showsTimeline: false, showsPapers: false)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .foregroundStyle(.white)
    }

    private func content(showsTimeline: Bool, showsPapers: Bool) -> some View {
        SpreadStack {
            Header(roadmap: roadmap, showsStreak: true)
            CompactLine(roadmap: roadmap)
            NextStepCard(roadmap: roadmap)
            if showsTimeline { TimelineRows(roadmap: roadmap) }
            MinimumWins(roadmap: roadmap)
            if showsPapers { PapersRow(roadmap: roadmap) }
            CredibilityRows(roadmap: roadmap, compact: true)
            FDEPills(roadmap: roadmap)
        }
    }
}

struct ExtraLargeLayout: View {
    let roadmap: Roadmap

    var body: some View {
        // iPad mini has less room, so it gets shorter text and fewer section titles.
        ViewThatFits(in: .vertical) {
            content(roomy: true)
            content(roomy: false)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .foregroundStyle(.white)
    }

    private func content(roomy: Bool) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Header(roadmap: roadmap, showsStreak: true)
            NamedLine(roadmap: roadmap)
            HStack(alignment: .top, spacing: 20) {
                SpreadStack {
                    NextStepCard(roadmap: roadmap, showsRing: false)
                    HStack(spacing: 12) {
                        HoursRing(roadmap: roadmap, size: 44)
                        MinimumWins(roadmap: roadmap, labelOnTop: true)
                    }
                    TimelineRows(roadmap: roadmap, lines: roomy ? 2 : 1)
                }
                SpreadStack {
                    if roadmap.hasPapers {
                        Titled(roomy ? "Papers" : nil) { PapersRow(roadmap: roadmap) }
                    }
                    if !roadmap.fdeLane.isEmpty {
                        Titled(roomy ? "FDE lane" : nil) { FDEPills(roadmap: roadmap, stacked: true) }
                    }
                    if !roadmap.reproductionPrereqs.isEmpty {
                        Titled("Before first reproduction: \(roadmap.prereqsLeft) left") { Checklist(roadmap: roadmap) }
                    }
                }
                if !roadmap.dualCredibility.isEmpty {
                    Titled("Dual credibility") { CredibilityRows(roadmap: roadmap, lines: roomy ? 2 : 1) }
                        .frame(maxWidth: .infinity, alignment: .topLeading)
                }
            }
        }
    }
}

private struct Titled<Content: View>: View {
    let title: String?
    let content: Content

    init(_ title: String?, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            if let title { SectionLabel(title) }
            content
        }
    }
}

struct CircularLayout: View {
    let roadmap: Roadmap

    var body: some View {
        GeometryReader { space in
            HoursRing(roadmap: roadmap, size: min(space.size.width, space.size.height))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .foregroundStyle(.white)
    }
}

struct RectangularLayout: View {
    let roadmap: Roadmap

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let module = roadmap.moduleName {
                Text(module).font(.round(12)).lineLimit(1).widgetAccentable()
            }
            if let label = roadmap.nextStep?.label {
                Text(label).font(.round(13, .semibold)).lineLimit(3).minimumScaleFactor(0.9)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .foregroundStyle(.white)
    }
}

// MARK: - Helpers

private struct NextStepCard: View {
    let roadmap: Roadmap
    var showsRing = true

    var body: some View {
        if roadmap.nextStep?.label != nil || (showsRing && roadmap.targetHours != nil) {
            HStack(spacing: 10) {
                NextStepText(roadmap: roadmap, lines: showsRing ? 3 : 4)
                if showsRing { HoursRing(roadmap: roadmap, size: 42) }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 12))
        }
    }
}

/// A column that spreads its sections over the full height, with equal gaps.
/// Sections that are missing from the JSON take no space.
private struct SpreadStack: Layout {
    private let gaps: ClosedRange<CGFloat> = 5...14

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let sizes = subviews.map { $0.sizeThatFits(.init(width: proposal.width, height: nil)) }
        let smallest = sizes.map(\.height).reduce(0, +) + gaps.lowerBound * CGFloat(max(subviews.count - 1, 0))
        return CGSize(width: proposal.width ?? sizes.map(\.width).max() ?? 0,
                      height: max(smallest, proposal.height ?? 0))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let size = ProposedViewSize(width: bounds.width, height: nil)
        let heights = subviews.map { $0.sizeThatFits(size).height }
        let free = bounds.height - heights.reduce(0, +)
        let gap = min(max(free / CGFloat(max(subviews.count - 1, 1)), gaps.lowerBound), gaps.upperBound)
        var y = bounds.minY
        for (subview, height) in zip(subviews, heights) {
            subview.place(at: CGPoint(x: bounds.minX, y: y), proposal: size)
            y += height + gap
        }
    }
}
