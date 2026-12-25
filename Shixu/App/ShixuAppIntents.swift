import AppIntents
import Foundation
import ShixuCore

struct AddTaskIntent: AppIntent {
    static let title: LocalizedStringResource = "新建任务"
    static let description = IntentDescription("不用打开云中札记，直接把一件事加到收集箱或指定清单。")
    static let openAppWhenRun = false

    @Parameter(title: "标题")
    var title: String

    @Parameter(title: "清单")
    var listName: String?

    init() {}

    init(title: String, listName: String? = nil) {
        self.title = title
        self.listName = listName
    }

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let receipt = try await MainActor.run {
            try TaskIntentPerformer.addTask(title: title, listName: listName)
        }
        return .result(dialog: "已把「\(receipt.title)」放进「\(receipt.listName)」。")
    }
}

struct OpenTodayIntent: AppIntent {
    static let title: LocalizedStringResource = "查看今日待办"
    static let description = IntentDescription("打开云中札记，来到今天的任务列表。")
    static let openAppWhenRun = true

    func perform() async throws -> some IntentResult {
        await MainActor.run {
            DeepLinkInbox.shared.deliver(.today)
        }
        return .result()
    }
}

struct ShixuShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: OpenTodayIntent(),
            phrases: [
                "在 \(.applicationName) 中查看今天",
                "打开 \(.applicationName) 的今日待办"
            ],
            shortTitle: "查看今日待办",
            systemImageName: "sun.max"
        )
    }
}
