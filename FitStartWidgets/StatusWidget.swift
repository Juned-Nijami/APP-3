import SwiftUI
import WidgetKit

struct StatusEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot?

    var today: Int { SharedStore.dayNumber(for: date) }
}

struct StatusProvider: TimelineProvider {
    func placeholder(in context: Context) -> StatusEntry {
        StatusEntry(date: Date(), snapshot: nil)
    }

    func getSnapshot(in context: Context, completion: @escaping (StatusEntry) -> Void) {
        completion(StatusEntry(date: Date(), snapshot: SharedStore.load()))
    }

    /// One entry now and one at each of the next six midnights, so "done" and "rest day" change on time
    /// even if the app is not opened. The app refreshes the widget whenever its data changes.
    func getTimeline(in context: Context, completion: @escaping (Timeline<StatusEntry>) -> Void) {
        let snapshot = SharedStore.load()
        let calendar = Calendar.current
        let now = Date()
        var entries = [StatusEntry(date: now, snapshot: snapshot)]
        let midnight = calendar.startOfDay(for: now)
        for offset in 1...6 {
            if let date = calendar.date(byAdding: .day, value: offset, to: midnight) {
                entries.append(StatusEntry(date: date, snapshot: snapshot))
            }
        }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}

/// Today's status, the week's progress and the streak.
struct StatusWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "StatusWidget", provider: StatusProvider()) { entry in
            StatusWidgetView(entry: entry)
                .containerBackground(for: .widget) {
                    LinearGradient(colors: [WidgetColors.top, WidgetColors.bottom], startPoint: .top, endPoint: .bottom)
                }
        }
        .configurationDisplayName("widget.name")
        .description("widget.description")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular])
    }
}

enum WidgetColors {
    static let top = Color(red: 0.227, green: 0.247, blue: 0.306)
    static let bottom = Color(red: 0.110, green: 0.122, blue: 0.161)
    static let blue = Color(red: 0.184, green: 0.482, blue: 0.965)
    static let green = Color(red: 0.133, green: 0.773, blue: 0.369)
    static let yellow = Color(red: 0.984, green: 0.749, blue: 0.141)
    static let pink = Color(red: 0.957, green: 0.247, blue: 0.431)
}

struct StatusWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: StatusEntry

    var body: some View {
        if let snapshot = entry.snapshot {
            switch family {
            case .accessoryCircular:
                Gauge(value: snapshot.weekFraction(on: entry.today)) {
                    Image(systemName: "figure.strengthtraining.functional")
                } currentValueLabel: {
                    Text(verbatim: "\(snapshot.weekDone(on: entry.today))/\(snapshot.plannedThisWeek)")
                }
                .gaugeStyle(.accessoryCircularCapacity)
            case .accessoryRectangular:
                VStack(alignment: .leading, spacing: 1) {
                    Text(verbatim: snapshot.title(on: entry.today))
                        .font(.headline)
                        .lineLimit(1)
                    Text(verbatim: snapshot.nextDetail)
                        .lineLimit(1)
                    Text(verbatim: "\(snapshot.labelStreak): \(snapshot.streak)")
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            case .systemMedium:
                HStack(spacing: 16) {
                    ring(snapshot)
                        .frame(width: 92, height: 92)
                    VStack(alignment: .leading, spacing: 4) {
                        headline(snapshot)
                        Spacer(minLength: 0)
                        HStack(spacing: 14) {
                            stat(snapshot.streak, snapshot.labelStreak, WidgetColors.pink)
                            stat(snapshot.minutesThisWeek, snapshot.labelMinutes, WidgetColors.yellow)
                        }
                    }
                    Spacer(minLength: 0)
                }
                .foregroundStyle(.white)
            default:
                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .top) {
                        ring(snapshot)
                            .frame(width: 58, height: 58)
                        Spacer(minLength: 0)
                        stat(snapshot.streak, snapshot.labelStreak, WidgetColors.pink)
                    }
                    Spacer(minLength: 0)
                    headline(snapshot)
                }
                .foregroundStyle(.white)
            }
        } else {
            VStack(spacing: 6) {
                Image(systemName: "figure.strengthtraining.functional")
                    .font(.title2)
                Text("widget.open")
                    .font(.footnote)
                    .multilineTextAlignment(.center)
            }
            .foregroundStyle(family == .systemSmall || family == .systemMedium ? Color.white : Color.primary)
        }
    }

    /// The week's workouts as a plain ring with the count in the middle.
    private func ring(_ snapshot: WidgetSnapshot) -> some View {
        ZStack {
            Circle()
                .stroke(WidgetColors.blue.opacity(0.25), lineWidth: 9)
            Circle()
                .trim(from: 0, to: max(0.001, snapshot.weekFraction(on: entry.today)))
                .stroke(WidgetColors.blue, style: StrokeStyle(lineWidth: 9, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Text(verbatim: "\(snapshot.weekDone(on: entry.today))/\(snapshot.plannedThisWeek)")
                .font(.system(.subheadline, design: .rounded).weight(.bold))
                .monospacedDigit()
                .minimumScaleFactor(0.6)
                .lineLimit(1)
                .padding(.horizontal, 12)
        }
        .padding(5)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "\(snapshot.labelWeek): \(snapshot.weekDone(on: entry.today))/\(snapshot.plannedThisWeek)"))
    }

    private func headline(_ snapshot: WidgetSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(verbatim: snapshot.title(on: entry.today))
                .font(.headline)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
            if snapshot.status(on: entry.today) != .idle {
                Text(verbatim: snapshot.nextDetail)
                    .font(.caption)
                    .opacity(0.8)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
        }
    }

    private func stat(_ value: Int, _ label: String, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(value, format: .number)
                .font(.system(.title3, design: .rounded).weight(.bold))
                .monospacedDigit()
                .foregroundStyle(color)
            Text(verbatim: label)
                .font(.caption2)
                .opacity(0.8)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .accessibilityElement(children: .combine)
    }
}
