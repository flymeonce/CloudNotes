import AppIntents
import Foundation
import ShixuCore

struct DeleteTaskIntent: AppIntent {
    static let title: LocalizedStringResource = "删除任务"
    static let description = IntentDescription("在桌面小组件里直接删除任务，不会再次确认。")
    static let openAppWhenRun = false

    @Parameter(title: "任务标识")
    var taskID: String

    init() {}

    init(taskID: String) {
        self.taskID = taskID
    }

    init(taskID: UUID) {
        self.taskID = taskID.uuidString
    }

    func perform() async throws -> some IntentResult {
        _ = try await MainActor.run {
            try TaskIntentPerformer.deleteTask(taskID: taskID)
        }
        return .result()
    }
}
