import AppIntents
import Foundation
import ShixuCore

struct ToggleTaskCompletionIntent: AppIntent {
    static let title: LocalizedStringResource = "完成或重新打开任务"
    static let description = IntentDescription("在桌面小组件里切换任务状态，不需要打开主窗口。")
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
            try TaskIntentPerformer.toggleCompletion(taskID: taskID)
        }
        return .result()
    }
}
