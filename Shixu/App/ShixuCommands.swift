import SwiftUI
import ShixuCore

struct ShixuCommands: Commands {
    var body: some Commands {
        CommandGroup(replacing: .newItem) {
            Button("新建任务") {
                NotificationCenter.default.post(name: .shixuNewTaskRequested, object: nil)
            }
            .keyboardShortcut("n", modifiers: .command)
        }

        CommandGroup(after: .textEditing) {
            Divider()
            Button("搜索任务") {
                NotificationCenter.default.post(name: .shixuFocusSearchRequested, object: nil)
            }
            .keyboardShortcut("f", modifiers: .command)

            Button("显示或隐藏任务详情") {
                NotificationCenter.default.post(name: .shixuToggleInspectorRequested, object: nil)
            }
            .keyboardShortcut("i", modifiers: .command)
        }
    }
}
