import XCTest
@testable import ShixuCore

@MainActor
final class TaskStoreTests: XCTestCase {
    private let calendar = TestClock.calendar
    private let now = TestClock.now

    func testSubtaskLifecycleAndCascadeCompletion() throws {
        let (store, _, _) = try makeTestStore()
        let root = try XCTUnwrap(store.createRootTask(title: "发布版本", now: now))
        let first = try XCTUnwrap(store.createSubtask(in: root, title: "写发布说明", now: now))
        let second = try XCTUnwrap(store.createSubtask(in: root, title: "通知团队", now: now.addingTimeInterval(1)))

        XCTAssertEqual(root.subtaskCounts.total, 2)
        XCTAssertEqual(root.sortedSubtasks.map(\.title), ["写发布说明", "通知团队"])
        XCTAssertEqual(first.parent?.id, root.id)
        XCTAssertEqual(store.tasks.count, 3)

        // Work completed independently keeps its original timestamp.
        store.toggleCompletion(first, now: now.addingTimeInterval(10))
        XCTAssertTrue(first.isCompleted)
        XCTAssertEqual(first.completedAt, now.addingTimeInterval(10))

        // Completing the parent cascades to the remaining open subtask.
        store.toggleCompletion(root, now: now.addingTimeInterval(20))
        XCTAssertTrue(root.isCompleted)
        XCTAssertTrue(second.isCompleted)
        XCTAssertEqual(second.completedAt, now.addingTimeInterval(20))
        XCTAssertEqual(first.completedAt, now.addingTimeInterval(10))

        // Reopening the parent reopens the cascaded child but not the independent one.
        store.toggleCompletion(root, now: now.addingTimeInterval(30))
        XCTAssertFalse(root.isCompleted)
        XCTAssertFalse(second.isCompleted)
        XCTAssertTrue(first.isCompleted)
    }

    func testReopeningASubtaskReopensItsParentAndAddingWorkReopensParent() throws {
        let (store, _, _) = try makeTestStore()
        let root = try XCTUnwrap(store.createRootTask(title: "整理桌面", now: now))
        let child = try XCTUnwrap(store.createSubtask(in: root, title: "丢掉旧纸张", now: now))

        store.toggleCompletion(root, now: now.addingTimeInterval(60))
        XCTAssertTrue(root.isCompleted)
        XCTAssertTrue(child.isCompleted)

        store.toggleCompletion(child, now: now.addingTimeInterval(120))
        XCTAssertFalse(child.isCompleted)
        XCTAssertFalse(root.isCompleted)
        XCTAssertNil(root.completedAt)

        store.toggleCompletion(root, now: now.addingTimeInterval(180))
        XCTAssertTrue(root.isCompleted)
        let extra = try XCTUnwrap(store.createSubtask(in: root, title: "擦一擦显示器", now: now.addingTimeInterval(240)))
        XCTAssertFalse(root.isCompleted)
        XCTAssertFalse(extra.isCompleted)
        XCTAssertEqual(root.subtaskCounts.total, 2)
    }

    func testDeleteTaskCascadesToSubtasks() throws {
        let (store, _, _) = try makeTestStore()
        let root = try XCTUnwrap(store.createRootTask(title: "准备旅行", now: now))
        _ = store.createSubtask(in: root, title: "订车票", now: now)
        _ = store.createSubtask(in: root, title: "收拾行李", now: now)
        XCTAssertEqual(store.tasks.count, 3)

        store.delete(root)
        XCTAssertTrue(store.tasks.isEmpty)
        store.reloadFromDisk()
        XCTAssertTrue(store.tasks.isEmpty)
        XCTAssertTrue(store.rootTasks.isEmpty)
    }

    func testDeletingAListMovesItsTasksToInbox() throws {
        let (store, _, _) = try makeTestStore()
        let inbox = try XCTUnwrap(store.inbox)
        let project = try XCTUnwrap(store.createList(name: "项目", color: .sand, now: now))
        let task = try XCTUnwrap(store.createRootTask(title: "写项目周报", listID: project.id, now: now))
        let child = try XCTUnwrap(store.createSubtask(in: task, title: "汇总数据", now: now))
        XCTAssertEqual(task.list?.id, project.id)
        XCTAssertEqual(child.list?.id, project.id)

        store.deleteList(project)
        XCTAssertNil(store.list(id: project.id))
        XCTAssertEqual(task.list?.id, inbox.id)
        XCTAssertEqual(child.list?.id, inbox.id)
        XCTAssertEqual(store.lists.filter(\.isInbox).count, 1)
    }

    func testSeededFirstLaunchFollowsTodayRulesAndOnlySeedsOnce() throws {
        let suiteName = "com.shixu.todo.tests.seed.\(UUID().uuidString)"
        let suite = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        suite.removePersistentDomain(forName: suiteName)
        let (store, container, _) = try makeTestStore(seedSamples: true, defaults: suite)

        XCTAssertEqual(store.lists.map(\.name), ["收集箱", "工作", "生活", "想法"])
        XCTAssertEqual(store.tasks.count, 10)
        let counts = TaskQueries.counts(allTasks: store.tasks, lists: store.lists, now: now, calendar: calendar)
        XCTAssertEqual(counts.today, 4)
        XCTAssertEqual(counts.upcoming, 1)
        XCTAssertEqual(counts.all, 6)
        XCTAssertEqual(counts.completed, 1)
        let workID = try XCTUnwrap(store.lists.first(where: { $0.name == "工作" })?.id)
        XCTAssertEqual(counts.lists[workID], 2)

        let report = try XCTUnwrap(store.tasks.first(where: { $0.title.hasPrefix("整理本周进展") }))
        XCTAssertEqual(report.subtaskCounts.total, 3)
        XCTAssertEqual(report.subtaskCounts.completed, 1)
        XCTAssertEqual(report.priority, .high)
        XCTAssertNotNil(report.reminderDate)
        XCTAssertTrue(try XCTUnwrap(report.dueDate) > now)

        // A second store using the same container sees the seeded data, not duplicates.
        let second = TaskStore(
            container: container,
            defaults: suite,
            seedSamples: true,
            now: now,
            calendar: calendar
        )
        XCTAssertEqual(second.tasks.count, 10)
        XCTAssertEqual(second.lists.count, 4)
    }

    func testReloadFromDiskPicksUpWritesFromAnotherContext() throws {
        let (first, container, _) = try makeTestStore()
        let task = try XCTUnwrap(first.createRootTask(title: "来自另一个上下文的修改", listID: first.inbox?.id, now: now))
        first.flush()

        let second = TaskStore(container: container, seedSamples: false, now: now, calendar: calendar)
        let editable = try XCTUnwrap(second.task(id: task.id))
        editable.title = "被另一个上下文改过的标题"
        second.flush()

        XCTAssertEqual(first.task(id: task.id)?.title, "来自另一个上下文的修改")
        first.reloadFromDisk()
        XCTAssertEqual(first.task(id: task.id)?.title, "被另一个上下文改过的标题")
    }

    func testEditingDebounceEventuallySavesAndBumpsRevision() async throws {
        let (store, _, _) = try makeTestStore()
        let task = try XCTUnwrap(store.createRootTask(title: "原标题", now: now))
        let initialRevision = store.revision
        task.title = "新标题"
        store.noteEditing()
        XCTAssertEqual(store.task(id: task.id)?.title, "新标题")
        try await Task.sleep(nanoseconds: 550_000_000)
        XCTAssertGreaterThan(store.revision, initialRevision)
        store.reloadFromDisk()
        XCTAssertEqual(store.task(id: task.id)?.title, "新标题")
    }

    func testEmptyTitlesAreRejectedAndListEditsApply() throws {
        let (store, _, _) = try makeTestStore()
        XCTAssertNil(store.createRootTask(title: "   ", now: now))
        let list = try XCTUnwrap(store.createList(name: " 阅读 ", color: .stone, now: now))
        XCTAssertEqual(list.name, "阅读")
        store.updateList(list, name: "书单", color: .mist)
        XCTAssertEqual(list.name, "书单")
        XCTAssertEqual(list.color, .mist)
        XCTAssertNil(store.createList(name: "\n", color: .slate, now: now))
    }
}
