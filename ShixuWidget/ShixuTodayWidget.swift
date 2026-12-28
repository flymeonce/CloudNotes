import SwiftData
import ShixuCore
import SwiftUI
import WidgetKit

struct ShixuEntry: TimelineEntry, Sendable {
    let date: Date
    let digest: TodayDigest
    let isPlaceholder: Bool

    static func placeholder(date: Date = .now) -> ShixuEntry {
        ShixuEntry(
            date: date,
            digest: WidgetPreviewData.digest(now: date),
            isPlaceholder: true
        )
    }
}

@MainActor
enum ShixuEntryLoader {
    static func load(now: Date = .now) -> ShixuEntry {
        // Each timeline rebuild gets its own short-lived context. Drain that
        // work in an autorelease pool so SwiftData/CoreData temporaries from a
        // previous entry are released before WidgetKit asks for the next one.
        let digest: TodayDigest = autoreleasepool {
            do {
                let container = try SharedStore.makeContainer()
                let context = ModelContext(container)
                let tasks = try context.fetch(FetchDescriptor<TaskItem>())
                let snapshots = tasks.map(TaskSnapshot.init(task:))
                return TodayDigestBuilder.build(tasks: snapshots, now: now)
            } catch {
                return TodayDigestBuilder.build(tasks: [], now: now)
            }
        }
        return ShixuEntry(date: now, digest: digest, isPlaceholder: false)
    }
}

struct ShixuProvider: TimelineProvider {
    func placeholder(in context: Context) -> ShixuEntry {
        .placeholder()
    }

    func getSnapshot(in context: Context, completion: @escaping (ShixuEntry) -> Void) {
        if context.isPreview {
            completion(.placeholder())
            return
        }
        Task { @MainActor in
            completion(ShixuEntryLoader.load())
        }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<ShixuEntry>) -> Void) {
        Task { @MainActor in
            let now = Date.now
            let entry = ShixuEntryLoader.load(now: now)
            let next = TodayDigestBuilder.nextRefreshDate(for: entry.digest, now: now)
            completion(Timeline(entries: [entry], policy: .after(next)))
        }
    }
}

struct ShixuTodayWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: ShixuIdentifiers.widgetKind, provider: ShixuProvider()) { entry in
            ShixuWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("云中札记 · 今天")
        .description("看看今天要完成的事，轻点圆圈即可完成，点按垃圾桶即可删除。")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .systemExtraLarge])
        .contentMarginsDisabled()
    }
}
