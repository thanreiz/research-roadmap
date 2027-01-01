import SwiftUI
import WidgetKit

enum Theme {
    static let quantum = Color(red: 0.38, green: 0.78, blue: 0.95)
    static let ml = Color(red: 0.95, green: 0.55, blue: 0.51)
    static let fde = Color(red: 0.95, green: 0.74, blue: 0.34)
    static let background = Color(red: 0.06, green: 0.08, blue: 0.11)
    static let card = Color.white.opacity(0.07)
    static let track = Color.white.opacity(0.25)
    static let dim = Color.white.opacity(0.65)
}

extension Font {
    static func round(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }
}

extension Roadmap.Station {
    var color: Color { isQuantum ? Theme.quantum : Theme.ml }
}

// MARK: - Header

struct Header: View {
    let roadmap: Roadmap
    var size: CGFloat = 12
    var showsStreak = false

    var body: some View {
        HStack {
            Text(roadmap.title).font(.round(size, .semibold)).minimumScaleFactor(0.8)
            Spacer(minLength: 4)
            if showsStreak, let weeks = roadmap.weeklyCommitment?.streakWeeks {
                Text("🔥 \(weeks)-week streak")
                    .font(.round(10.5, .semibold))
                    .padding(.horizontal, 7)
                    .padding(.vertical, 1)
                    .background(Theme.card, in: Capsule())
            }
        }
        .lineLimit(1)
    }
}

// MARK: - Hours ring

struct HoursRing: View {
    let roadmap: Roadmap
    let size: CGFloat

    var body: some View {
        if let target = roadmap.targetHours {
            let hours = roadmap.weeklyCommitment?.hoursLoggedThisWeek ?? 0
            let line = size * 0.1
            ZStack {
                Circle().inset(by: line / 2).stroke(Theme.track, lineWidth: line)
                Circle().inset(by: line / 2)
                    .trim(from: 0, to: min(max(hours / target, 0), 1))
                    .stroke(Theme.quantum, style: StrokeStyle(lineWidth: line, lineCap: hours > 0 ? .round : .butt))
                    .rotationEffect(.degrees(-90))
                    .widgetAccentable()
                VStack(spacing: 0) {
                    Text(hours.formatted()).font(.round(size * 0.31, .bold))
                    Text("of \(target.formatted()) h").font(.round(max(size * 0.15, 8.5), .medium)).foregroundStyle(Theme.dim)
                }
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .padding(line * 1.3)
            }
            .frame(width: size, height: size)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(hours.formatted()) of \(target.formatted()) hours this week")
        }
    }
}

// MARK: - Roadmap line

/// Filled = done, big and glowing = you are here, hollow = upcoming.
struct StationDot: View {
    let station: Roadmap.Station

    var body: some View {
        ZStack {
            if station.status.matches("current") {
                Circle().fill(.white).padding(4)
                Circle().strokeBorder(station.color, lineWidth: 4)
                    .shadow(color: station.color, radius: 5)
                    .widgetAccentable()
            } else if station.status.matches("done") {
                Circle().fill(station.color).frame(width: 12).widgetAccentable()
            } else {
                Circle().strokeBorder(station.color, lineWidth: 2).frame(width: 12)
            }
        }
        .frame(width: station.status.matches("current") ? 18 : 12, height: 18)
    }
}

/// Dots with one caption below, for narrow widgets.
struct CompactLine: View {
    let roadmap: Roadmap

    var body: some View {
        let stations = roadmap.stations
        VStack(alignment: .leading, spacing: 4) {
            if !stations.isEmpty {
                HStack(spacing: 0) {
                    ForEach(stations.indices, id: \.self) { index in
                        StationDot(station: stations[index])
                        if index < stations.count - 1 {
                            LinePiece(after: stations[index])
                        }
                    }
                }
            }
            if let name = roadmap.moduleName {
                HStack(spacing: 0) {
                    Text(name).fontWeight(.semibold)
                    Text(" · You are here").foregroundStyle(Theme.quantum).layoutPriority(1)
                    Spacer(minLength: 8)
                    if let index = roadmap.currentIndex {
                        Text("\(index + 1) of \(stations.count)").foregroundStyle(Theme.dim).layoutPriority(1)
                    }
                }
                .font(.round(11))
                .lineLimit(1)
            }
        }
    }
}

/// Dots with every station's name below, for the extra large widget.
struct NamedLine: View {
    let roadmap: Roadmap

    var body: some View {
        let stations = roadmap.stations
        HStack(alignment: .top, spacing: 0) {
            ForEach(stations.indices, id: \.self) { index in
                let isCurrent = stations[index].status.matches("current")
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 0) {
                        StationDot(station: stations[index])
                        if index < stations.count - 1 { LinePiece(after: stations[index]) }
                    }
                    Text(stations[index].name.withoutParentheses)
                        .font(.round(10.5, isCurrent ? .semibold : .regular))
                        .foregroundStyle(isCurrent ? .white : Theme.dim)
                        .lineLimit(isCurrent ? 2 : 3)
                        .minimumScaleFactor(0.85)
                        .padding(.trailing, 6)
                    if isCurrent {
                        Text("You are here").font(.round(10.5, .semibold)).foregroundStyle(Theme.quantum).lineLimit(1)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
}

private struct LinePiece: View {
    let after: Roadmap.Station

    var body: some View {
        Rectangle()
            .fill(after.status.matches("done") ? after.color : Theme.track)
            .frame(height: 2)
            .frame(maxWidth: .infinity)
    }
}

// MARK: - Text sections

struct SectionLabel: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text).font(.round(10, .medium)).foregroundStyle(Theme.dim).lineLimit(1)
    }
}

struct NextStepText: View {
    let roadmap: Roadmap
    var size: CGFloat = 12
    var lines: Int? = 3

    var body: some View {
        if let label = roadmap.nextStep?.label {
            VStack(alignment: .leading, spacing: 1) {
                SectionLabel("Next step")
                Text(label).font(.round(size, .semibold)).lineLimit(lines)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

struct TimelineRows: View {
    let roadmap: Roadmap
    var lines: Int? = 1

    var body: some View {
        if !roadmap.timeline.isEmpty {
            VStack(alignment: .leading, spacing: 2) {
                ForEach(roadmap.timeline.indices, id: \.self) { index in
                    let period = roadmap.timeline[index]
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        // "H1 2027 (Jan–Jun)" becomes "H1"
                        Text(period.period.prefix { $0 != " " }).fontWeight(.bold)
                        Text(period.focus ?? "").lineLimit(lines)
                    }
                    .foregroundStyle(period.status.matches("current") ? .white : Theme.dim)
                }
            }
            .font(.round(11))
        }
    }
}

struct CheckRow: View {
    let text: String
    let done: Bool

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: done ? "checkmark.square.fill" : "square")
                .font(.system(size: 13))
                .foregroundStyle(done ? .white : Theme.dim)
            Text(text).font(.round(11)).lineLimit(1).minimumScaleFactor(0.85)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(text), \(done ? "done" : "not done")")
    }
}

struct MinimumWins: View {
    let roadmap: Roadmap
    var labelOnTop = false

    var body: some View {
        if !roadmap.minimumWins.isEmpty {
            let layout = labelOnTop ? AnyLayout(VStackLayout(alignment: .leading, spacing: 3)) : AnyLayout(HStackLayout(spacing: 14))
            layout {
                SectionLabel("Minimum win")
                HStack(spacing: 14) {
                    ForEach(roadmap.minimumWins, id: \.name) { CheckRow(text: $0.name, done: $0.done) }
                }
            }
        }
    }
}

struct PapersRow: View {
    let roadmap: Roadmap

    var body: some View {
        if let papers = roadmap.papers {
            HStack(spacing: 10) {
                count(papers.verifiedRead, "verified")
                count(papers.unverified, "for fun")
                count(papers.lessonsSent, "lessons sent")
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)
        }
    }

    @ViewBuilder
    private func count(_ number: Int?, _ label: String) -> some View {
        if let number {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text("\(number)").font(.round(15, .bold))
                Text(label).font(.round(10.5)).foregroundStyle(Theme.dim)
            }
        }
    }
}

struct Checklist: View {
    let roadmap: Roadmap

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            ForEach(roadmap.reproductionPrereqs.indices, id: \.self) { index in
                let prereq = roadmap.reproductionPrereqs[index]
                CheckRow(text: prereq.item, done: prereq.done == true)
            }
        }
    }
}

// MARK: - Dual credibility

private struct Tags: View {
    let milestone: Roadmap.Milestone

    var body: some View {
        HStack(spacing: 4) {
            if milestone.academe != nil { tag("Academe") }
            if milestone.industry != nil { tag("Industry") }
        }
        .fixedSize()
    }

    private func tag(_ text: String) -> some View {
        Text(text)
            .font(.round(9))
            .padding(.horizontal, 4)
            .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(Theme.dim, lineWidth: 0.75))
    }
}

struct CredibilityRows: View {
    let roadmap: Roadmap
    /// One line each with the tags beside it, or full text with the tags below.
    var compact = false
    var lines: Int? = 2

    var body: some View {
        let milestones = compact ? Array(roadmap.sortedCredibility.prefix(2)) : roadmap.sortedCredibility
        if !milestones.isEmpty {
            VStack(alignment: .leading, spacing: compact ? 2 : 5) {
                ForEach(milestones.indices, id: \.self) { index in
                    let milestone = milestones[index]
                    let check = milestone.status.matches("done") ? "✓ " : ""
                    if compact {
                        HStack(spacing: 6) {
                            Text(check + milestone.milestone.withoutParentheses).lineLimit(1)
                            Spacer(minLength: 0)
                            Tags(milestone: milestone)
                        }
                    } else {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(check + milestone.milestone).lineLimit(lines)
                            Tags(milestone: milestone)
                        }
                    }
                }
            }
            .font(.round(11))
        }
    }
}

// MARK: - FDE lane

/// Full pill = Done, half pill = In progress, empty pill = not started.
struct FDEPills: View {
    let roadmap: Roadmap
    var stacked = false

    var body: some View {
        if !roadmap.fdeLane.isEmpty {
            let layout = stacked ? AnyLayout(VStackLayout(spacing: 4)) : AnyLayout(HStackLayout(spacing: 6))
            layout {
                ForEach(roadmap.fdeLane.indices, id: \.self) { index in
                    FDEPill(milestone: roadmap.fdeLane[index], lines: stacked ? 1 : 2)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
        }
    }
}

private struct FDEPill: View {
    let milestone: Roadmap.Milestone
    let lines: Int
    @Environment(\.widgetRenderingMode) private var renderingMode

    var body: some View {
        let done = milestone.status.matches("done")
        let filled = done ? 1.0 : milestone.status.matches("in progress") ? 0.5 : 0
        // Tinted widgets turn every color into one, so a solid fill would hide the text.
        let strength = done && renderingMode == .fullColor ? 1 : 0.38
        let shape = RoundedRectangle(cornerRadius: 10)

        Text((done ? "✓ " : "") + milestone.milestone)
            .font(.round(lines == 1 ? 10.5 : 9.5, .semibold))
            .foregroundStyle(done && renderingMode == .fullColor ? .black : filled > 0 ? .white : Theme.fde)
            .multilineTextAlignment(.center)
            .lineLimit(lines)
            .minimumScaleFactor(0.8)
            .padding(.horizontal, 5)
            .padding(.vertical, 3)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background {
                shape.fill(LinearGradient(stops: [
                    .init(color: Theme.fde.opacity(strength), location: 0),
                    .init(color: Theme.fde.opacity(strength), location: filled),
                    .init(color: .clear, location: filled),
                ], startPoint: .leading, endPoint: .trailing))
                .opacity(filled > 0 ? 1 : 0)
            }
            .overlay(shape.strokeBorder(Theme.fde, lineWidth: 1.5))
            .accessibilityLabel("\(milestone.milestone), \(milestone.status ?? "no status")")
    }
}
