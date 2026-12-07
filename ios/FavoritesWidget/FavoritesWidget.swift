import SwiftUI
import WidgetKit

/// Home-screen favorites. Reads the snapshot the Flutter app writes into the App Group.
/// Keep the relative-time wording in step with `waitAgo` in lib/data/wait_store.dart.
/// The extension does not talk to Firestore.

private let appGroupId = "group.com.lalilintithar.app"
private let snapshotKey = "favorites_snapshot"

private enum WidgetColors {
    static let background = Color.white
    static let green = Color(red: 47 / 255, green: 203 / 255, blue: 78 / 255)
    static let greenDark = Color(red: 30 / 255, green: 143 / 255, blue: 56 / 255)
    static let star = Color(red: 10 / 255, green: 58 / 255, blue: 134 / 255)
    static let name = Color(red: 74 / 255, green: 36 / 255, blue: 18 / 255)
    static let ink = Color(red: 22 / 255, green: 50 / 255, blue: 79 / 255)
    static let muted = Color(red: 107 / 255, green: 107 / 255, blue: 107 / 255)
}

private enum WidgetLinks {
    static var open: URL { url(host: "open", id: nil) }

    static func place(_ id: String) -> URL {
        url(host: "place", id: id)
    }

    private static func url(host: String, id: String?) -> URL {
        var components = URLComponents()
        components.scheme = "lalilintithar"
        components.host = host
        var items = [URLQueryItem(name: "homeWidget", value: "1")]
        if let id = id {
            items.append(URLQueryItem(name: "id", value: id))
        }
        components.queryItems = items
        return components.url ?? URL(string: "lalilintithar://open?homeWidget=1")!
    }
}

private struct WidgetPlace {
    let id: String
    let title: String
    let waitLabel: String
    let updatedAt: Date?

    func ago(now: Date) -> String {
        guard let updatedAt else { return "" }
        return waitAgo(from: updatedAt, to: now)
    }

    var waitText: String {
        waitLabel.isEmpty ? "لا يوجد تحديث" : waitLabel
    }

    func isStale(now: Date) -> Bool {
        guard let updatedAt, !waitLabel.isEmpty else { return false }
        return now.timeIntervalSince(updatedAt) > 2 * 60 * 60
    }
}

private struct WidgetSnapshot {
    let state: String
    let refreshedAt: Date?
    let places: [WidgetPlace]

    static let missing = WidgetSnapshot(state: "missing", refreshedAt: nil, places: [])

    static var preview: WidgetSnapshot {
        let now = Date()
        return WidgetSnapshot(
            state: "ready",
            refreshedAt: now,
            places: [
                WidgetPlace(id: "preview-1", title: "بارنز · الياسمين", waitLabel: "5-15 دقيقة", updatedAt: now.addingTimeInterval(-180)),
                WidgetPlace(id: "preview-2", title: "ستاربكس · الملقا", waitLabel: "0-5 دقائق", updatedAt: now.addingTimeInterval(-60)),
                WidgetPlace(id: "preview-3", title: "مغسلة السرعة · النرجس", waitLabel: "15-30 دقيقة", updatedAt: now.addingTimeInterval(-900)),
                WidgetPlace(id: "preview-4", title: "بنك الرياض · حطين", waitLabel: "+30 دقيقة", updatedAt: now.addingTimeInterval(-3 * 3600)),
            ]
        )
    }

    var message: String? {
        switch state {
        case "ready":
            return places.isEmpty ? "لا توجد أماكن مفضلة بعد" : nil
        case "empty":
            return "لا توجد أماكن مفضلة بعد"
        case "signedOut":
            return "سجّل الدخول لعرض مفضلاتك"
        default:
            return "افتح التطبيق لتحديث المفضلات"
        }
    }

    var footer: String? {
        guard let refreshedAt else { return nil }
        return lastUpdatedLabel(refreshedAt)
    }

    static func load() -> WidgetSnapshot {
        guard
            let defaults = UserDefaults(suiteName: appGroupId),
            let raw = defaults.string(forKey: snapshotKey),
            let data = raw.data(using: .utf8),
            let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else {
            return .missing
        }
        let state = json["state"] as? String ?? "missing"
        let refreshedAt = (json["refreshedAt"] as? NSNumber).map { Date(timeIntervalSince1970: $0.doubleValue / 1000) }
        let rows = json["places"] as? [[String: Any]] ?? []
        let places = rows.compactMap { row -> WidgetPlace? in
            let title = row["title"] as? String ?? ""
            if title.isEmpty { return nil }
            let updated = row["updatedAt"]
            let updatedAt: Date?
            if let number = updated as? NSNumber {
                updatedAt = Date(timeIntervalSince1970: number.doubleValue / 1000)
            } else {
                updatedAt = nil
            }
            return WidgetPlace(
                id: row["id"] as? String ?? "",
                title: title,
                waitLabel: row["waitLabel"] as? String ?? "",
                updatedAt: updatedAt
            )
        }
        return WidgetSnapshot(state: state, refreshedAt: refreshedAt, places: places)
    }
}

private struct FavoritesEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot
}

private struct FavoritesProvider: TimelineProvider {
    func placeholder(in context: Context) -> FavoritesEntry {
        FavoritesEntry(date: Date(), snapshot: .preview)
    }

    func getSnapshot(in context: Context, completion: @escaping (FavoritesEntry) -> Void) {
        let loaded = WidgetSnapshot.load()
        let snapshot = context.isPreview && loaded.state != "ready" ? WidgetSnapshot.preview : loaded
        completion(FavoritesEntry(date: Date(), snapshot: snapshot))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<FavoritesEntry>) -> Void) {
        let snapshot = WidgetSnapshot.load()
        let start = Date()
        let entries = (0..<24).map { step in
            FavoritesEntry(date: start.addingTimeInterval(Double(step) * 15 * 60), snapshot: snapshot)
        }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}

private struct PlaceRow: View {
    let place: WidgetPlace
    let now: Date

    var body: some View {
        let stale = place.isStale(now: now)
        VStack(alignment: .leading, spacing: 1) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(place.title)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(WidgetColors.name)
                    .lineLimit(1)
                Spacer(minLength: 4)
                Text(place.waitText)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(stale ? WidgetColors.muted : WidgetColors.greenDark)
                    .opacity(stale ? 0.65 : 1)
                    .lineLimit(1)
            }
            if !place.ago(now: now).isEmpty {
                Text(place.ago(now: now))
                    .font(.system(size: 11))
                    .foregroundStyle(WidgetColors.muted)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            if stale {
                Text("قد لا يكون محدثاً")
                    .font(.system(size: 10))
                    .foregroundStyle(WidgetColors.muted)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .opacity(stale ? 0.72 : 1)
    }
}

private struct FavoritesWidgetView: View {
    var entry: FavoritesEntry
    @Environment(\.widgetFamily) private var family

    private var limit: Int {
        switch family {
        case .systemSmall:
            return 1
        case .systemMedium:
            return 4
        default:
            return 5
        }
    }

    var body: some View {
        let shown = Array(entry.snapshot.places.prefix(limit))
        let extra = max(0, entry.snapshot.places.count - shown.count)
        VStack(alignment: .leading, spacing: 6) {
            Capsule()
                .fill(WidgetColors.green)
                .frame(height: 4)
            HStack(spacing: 6) {
                Text("لا للإنتظار")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(WidgetColors.green)
                    .lineLimit(1)
                Spacer(minLength: 4)
                Image(systemName: "star.fill")
                    .font(.system(size: 12))
                    .foregroundStyle(WidgetColors.star)
            }
            if let message = entry.snapshot.message {
                Spacer(minLength: 0)
                Text(message)
                    .font(.system(size: family == .systemSmall ? 14 : 16, weight: .semibold))
                    .foregroundStyle(WidgetColors.ink)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                Spacer(minLength: 0)
            } else {
                ForEach(Array(shown.enumerated()), id: \.offset) { _, place in
                    Link(destination: place.id.isEmpty ? WidgetLinks.open : WidgetLinks.place(place.id)) {
                        PlaceRow(place: place, now: entry.date)
                    }
                    .buttonStyle(.plain)
                }
                if extra > 0 {
                    Text(extra == 1 ? "ومكان آخر" : "و\(extra) غيرها")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(WidgetColors.star)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                Spacer(minLength: 0)
            }
            if let footer = entry.snapshot.footer {
                Text(footer)
                    .font(.system(size: 10))
                    .foregroundStyle(WidgetColors.muted)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(.horizontal, 12)
        .padding(.top, 8)
        .padding(.bottom, 10)
        .environment(\.layoutDirection, .rightToLeft)
        .favoritesBackground()
        .widgetURL(WidgetLinks.open)
    }
}

private extension View {
    @ViewBuilder
    func favoritesBackground() -> some View {
        if #available(iOS 17.0, *) {
            containerBackground(WidgetColors.background, for: .widget)
        } else {
            background(WidgetColors.background)
        }
    }
}

private func waitAgo(from updated: Date, to now: Date) -> String {
    let minutes = max(0, Int(now.timeIntervalSince(updated) / 60))
    if minutes < 1 { return "قبل أقل من دقيقة" }
    if minutes < 60 {
        return "قبل \(minutes) \(arabicUnit(minutes, one: "دقيقة", two: "دقيقتين", few: "دقائق", many: "دقيقة"))"
    }
    let hours = minutes / 60
    if hours < 24 {
        return "قبل \(hours) \(arabicUnit(hours, one: "ساعة", two: "ساعتين", few: "ساعات", many: "ساعة"))"
    }
    let days = hours / 24
    return "قبل \(days) \(arabicUnit(days, one: "يوم", two: "يومين", few: "أيام", many: "يوماً"))"
}

private func arabicUnit(_ count: Int, one: String, two: String, few: String, many: String) -> String {
    if count == 1 { return one }
    if count == 2 { return two }
    if count >= 3 && count <= 10 { return few }
    return many
}

private func lastUpdatedLabel(_ date: Date) -> String {
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.dateFormat = "h:mm a"
    let clock = formatter.string(from: date)
        .replacingOccurrences(of: "AM", with: "ص")
        .replacingOccurrences(of: "PM", with: "م")
    return "آخر تحديث \(clock)"
}

struct FavoritesWidget: Widget {
    let kind = "FavoritesWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: FavoritesProvider()) { entry in
            FavoritesWidgetView(entry: entry)
        }
        .configurationDisplayName("المفضلات")
        .description("أوقات انتظار أماكنك المفضلة")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

@main
struct FavoritesWidgetBundle: WidgetBundle {
    var body: some Widget {
        FavoritesWidget()
    }
}
