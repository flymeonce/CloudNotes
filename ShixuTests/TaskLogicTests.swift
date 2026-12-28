import UserNotifications
import XCTest
@testable import ShixuCore

final class TaskLogicTests: XCTestCase {
    private let calendar = TestClock.calendar
    private let now = TestClock.now

    func testDueDateAndOverdueRules() {
        let yesterdayAllDay = TestClock.date(2026, 12, 24)
        let todayAllDay = TestClock.date(2026, 12, 25)
        let laterToday = TestClock.date(2026, 12, 25, 17, 30)
        let earlierToday = TestClock.date(2026, 12, 25, 11, 0)

        XCTAssertTrue(TaskDateText.isOverdue(dueDate: yesterdayAllDay, hasTime: false, now: now, calendar: calendar))
        XCTAssertFalse(TaskDateText.isOverdue(dueDate: todayAllDay, hasTime: false, now: now, calendar: calendar))
        XCTAssertFalse(TaskDateText.isOverdue(dueDate: laterToday, hasTime: true, now: now, calendar: calendar))
        XCTAssertTrue(TaskDateText.isOverdue(dueDate: earlierToday, hasTime: true, now: now, calendar: calendar))

        XCTAssertEqual(
            TaskDateText.dueLabel(for: laterToday, hasTime: true, relativeTo: now, calendar: calendar),
            "今天 17:30"
        )
        XCTAssertEqual(
            TaskDateText.dueLabel(for: yesterdayAllDay, hasTime: false, relativeTo: now, calendar: calendar),
            "昨天"
        )
        XCTAssertEqual(TaskDateText.clock(laterToday, calendar: calendar), "17:30")
        XCTAssertEqual(TaskDateText.headerDate(now, relativeTo: now, calendar: calendar), "12月25日 · 周五")
        XCTAssertEqual(TaskDateText.fullDate(now, calendar: calendar), "12月25日 · 星期五")
    }

    @MainActor
    func testTodayUpcomingAllCompletedCountsAndSections() throws {
        let (store, _, _) = try makeTestStore()
        let overdue = try XCTUnwrap(store.createRootTask(
            title: "续订域名",
            dueDate: TestClock.date(2026, 12, 24, 10, 0),
            dueHasTime: true,
            now: now
        ))
        let earlierToday = try XCTUnwrap(store.createRootTask(
            title: "上午的会议",
            dueDate: TestClock.date(2026, 12, 25, 11, 0),
            dueHasTime: true,
            now: now
        ))
        let allDay = try XCTUnwrap(store.createRootTask(
            title: "给妈妈打电话",
            dueDate: TestClock.date(2026, 12, 25),
            dueHasTime: false,
            now: now
        ))
        let laterToday = try XCTUnwrap(store.createRootTask(
            title: "整理周报",
            dueDate: TestClock.date(2026, 12, 25, 17, 30),
            dueHasTime: true,
            now: now
        ))
        _ = store.createSubtask(in: laterToday, title: "收集研发进展", now: now)
        _ = store.createRootTask(
            title: "预约牙检",
            dueDate: TestClock.date(2026, 12, 26),
            dueHasTime: false,
            now: now
        )
        _ = store.createRootTask(
            title: "周末散步",
            dueDate: TestClock.date(2026, 12, 28),
            dueHasTime: false,
            now: now
        )
        _ = store.createRootTask(title: "读一本书", now: now)
        let finished = try XCTUnwrap(store.createRootTask(
            title: "晨间散步",
            dueDate: TestClock.date(2026, 12, 25),
            dueHasTime: false,
            now: now
        ))
        store.toggleCompletion(finished, now: now)

        let counts = TaskQueries.counts(allTasks: store.tasks, lists: store.lists, now: now, calendar: calendar)
        XCTAssertEqual(counts.today, 4)
        XCTAssertEqual(counts.upcoming, 2)
        XCTAssertEqual(counts.all, 7)
        XCTAssertEqual(counts.completed, 1)

        let todaySections = TaskQueries.sections(
            scope: .smart(.today),
            allTasks: store.tasks,
            lists: store.lists,
            now: now,
            calendar: calendar
        )
        XCTAssertEqual(todaySections.map(\.tone), [.overdue, .today, .completed])
        XCTAssertEqual(todaySections[0].tasks.map(\.id), [overdue.id, earlierToday.id])
        XCTAssertEqual(todaySections[1].tasks.map(\.id), [allDay.id, laterToday.id])
        XCTAssertEqual(todaySections[2].tasks.map(\.id), [finished.id])
        XCTAssertFalse(todaySections[2].isInitiallyExpanded)

        let upcomingSections = TaskQueries.sections(
            scope: .smart(.upcoming),
            allTasks: store.tasks,
            lists: store.lists,
            now: now,
            calendar: calendar
        )
        XCTAssertEqual(upcomingSections.count, 2)
        XCTAssertEqual(upcomingSections.first?.title, "明天")
        XCTAssertEqual(upcomingSections.first?.tasks.first?.title, "预约牙检")

        let allSections = TaskQueries.sections(
            scope: .smart(.all),
            allTasks: store.tasks,
            lists: store.lists,
            now: now,
            calendar: calendar
        )
        XCTAssertEqual(allSections.map(\.tone), [.overdue, .today, .upcoming, .unscheduled])
        XCTAssertEqual(allSections.map { $0.tasks.count }, [2, 2, 2, 1])

        let completedSections = TaskQueries.sections(
            scope: .smart(.completed),
            allTasks: store.tasks,
            lists: store.lists,
            now: now,
            calendar: calendar
        )
        XCTAssertEqual(completedSections.flatMap(\.tasks).map(\.id), [finished.id])
        XCTAssertEqual(completedSections.first?.isInitiallyExpanded, true)
    }

    @MainActor
    func testSearchMatchesNotesAndNestedSubtasks() throws {
        let (store, _, _) = try makeTestStore()
        let root = try XCTUnwrap(store.createRootTask(title: "整理周报", notes: "记得提到预算页", now: now))
        let child = try XCTUnwrap(store.createSubtask(in: root, title: "收齐研发进展", now: now))
        _ = store.createSubtask(in: child, title: "发送排期邮件", now: now)
        _ = store.createRootTask(title: "预约牙检", notes: "", now: now)

        let bySubtask = TaskQueries.sections(
            scope: .smart(.today),
            allTasks: store.tasks,
            lists: store.lists,
            now: now,
            search: "排期"
        )
        XCTAssertEqual(bySubtask.flatMap(\.tasks).map(\.id), [root.id])
        XCTAssertEqual(bySubtask.first?.title, "搜索结果")

        let byNote = TaskQueries.sections(
            scope: .smart(.today),
            allTasks: store.tasks,
            lists: store.lists,
            now: now,
            search: "预算"
        )
        XCTAssertEqual(byNote.flatMap(\.tasks).map(\.id), [root.id])

        let noResults = TaskQueries.sections(
            scope: .smart(.today),
            allTasks: store.tasks,
            lists: store.lists,
            now: now,
            search: "完全不存在的关键词"
        )
        XCTAssertTrue(noResults.isEmpty)
    }

    @MainActor
    func testListSectionsAndCountsExcludeSubtasks() throws {
        let (store, _, _) = try makeTestStore()
        let work = try XCTUnwrap(store.createList(name: "工作", color: .slate, now: now))
        let root = try XCTUnwrap(store.createRootTask(title: "任务一", listID: work.id, now: now))
        _ = store.createSubtask(in: root, title: "子任务不计入清单计数", now: now)
        let done = try XCTUnwrap(store.createRootTask(title: "任务二", listID: work.id, now: now))
        store.toggleCompletion(done, now: now)

        let counts = TaskQueries.counts(allTasks: store.tasks, lists: store.lists, now: now, calendar: calendar)
        XCTAssertEqual(counts.lists[work.id], 1)
        XCTAssertEqual(counts.all, 1)
        XCTAssertEqual(counts.completed, 1)

        let sections = TaskQueries.sections(
            scope: .list(work.id),
            allTasks: store.tasks,
            lists: store.lists,
            now: now,
            calendar: calendar
        )
        XCTAssertEqual(sections.map(\.title), ["待完成", "已完成"])
        XCTAssertEqual(sections.flatMap(\.tasks).map(\.id), [root.id, done.id])
        XCTAssertFalse(sections[1].isInitiallyExpanded)
    }

    func testDeepLinksRoundTrip() {
        let id = UUID()
        let cases: [(ShixuRoute, URL)] = [
            (.today, ShixuDeepLink.url(for: .today)),
            (.upcoming, ShixuDeepLink.url(for: .upcoming)),
            (.all, ShixuDeepLink.url(for: .all)),
            (.completed, ShixuDeepLink.url(for: .completed)),
            (.list(id), ShixuDeepLink.url(for: .list(id))),
            (.task(id), ShixuDeepLink.url(for: .task(id))),
            (.newTask("读一本书"), ShixuDeepLink.url(for: .newTask("读一本书")))
        ]
        for (route, url) in cases {
            XCTAssertEqual(ShixuDeepLink.parse(url), route, "Failed for \(url)")
        }
        XCTAssertNil(ShixuDeepLink.parse(URL(string: "https://example.com/today")!))
        XCTAssertNil(ShixuDeepLink.parse(URL(string: "yunzhong://task/not-a-uuid")!))
    }

    func testTodayDigestNormalProgressAndFallbackModes() {
        let listID = UUID()
        func snapshot(
            _ title: String,
            due: Date? = nil,
            hasTime: Bool = true,
            completed: Bool = false,
            completedAt: Date? = nil
        ) -> TaskSnapshot {
            TaskSnapshot(
                title: title,
                dueDate: due,
                dueHasTime: hasTime,
                isCompleted: completed,
                completedAt: completedAt,
                createdAt: now,
                listID: listID,
                listName: "生活",
                listColorRaw: ListColor.stone.rawValue
            )
        }

        let overdue = snapshot("已逾期", due: TestClock.date(2026, 12, 24, 10, 0))
        let allDay = snapshot("全天事项", due: TestClock.date(2026, 12, 25), hasTime: false)
        let later = snapshot("下午的事", due: TestClock.date(2026, 12, 25, 17, 30))
        let done = snapshot("已完成", due: TestClock.date(2026, 12, 25, 9, 0), completed: true, completedAt: TestClock.date(2026, 12, 25, 9, 30))
        let child = TaskSnapshot(title: "子任务", dueDate: TestClock.date(2026, 12, 25), dueHasTime: true, parentID: overdue.id)
        let digest = TodayDigestBuilder.build(tasks: [later, done, allDay, child, overdue], now: now, calendar: calendar)

        XCTAssertEqual(digest.mode, .today)
        XCTAssertEqual(digest.activeTasks.map(\.id), [overdue.id, allDay.id, later.id])
        XCTAssertEqual(digest.completedToday.map(\.id), [done.id])
        XCTAssertEqual(digest.remainingCount, 3)
        XCTAssertEqual(digest.totalCount, 4)
        XCTAssertEqual(digest.completedCount, 1)
        XCTAssertEqual(digest.progress, 0.25, accuracy: 0.0001)
        XCTAssertEqual(digest.displayTasks.map(\.id), [overdue.id, allDay.id, later.id, done.id])
        XCTAssertEqual(digest.primaryRoute, .task(overdue.id))

        let finished = TodayDigestBuilder.build(tasks: [done], now: now, calendar: calendar)
        XCTAssertEqual(finished.mode, .today)
        XCTAssertEqual(finished.remainingCount, 0)
        XCTAssertEqual(finished.progress, 1)

        let upcoming = TodayDigestBuilder.build(
            tasks: [
                snapshot("明天的事", due: TestClock.date(2026, 12, 26), hasTime: false),
                snapshot("下周一的事", due: TestClock.date(2026, 12, 28), hasTime: false)
            ],
            now: now,
            calendar: calendar
        )
        XCTAssertEqual(upcoming.mode, .upcoming)
        XCTAssertEqual(upcoming.remainingCount, 2)
        XCTAssertEqual(upcoming.totalCount, 2)
        XCTAssertEqual(upcoming.completedCount, 0)
        XCTAssertEqual(upcoming.displayTasks.map(\.title), ["明天的事", "下周一的事"])

        let empty = TodayDigestBuilder.build(tasks: [], now: now, calendar: calendar)
        XCTAssertEqual(empty.mode, .empty)
        XCTAssertEqual(empty.remainingCount, 0)
        XCTAssertTrue(empty.displayTasks.isEmpty)
        XCTAssertEqual(empty.primaryRoute, .today)
    }

    func testDigestIgnoresCompletedDueTodayAndKeepsOldCompletedOut() {
        let oldCompleted = TaskSnapshot(
            title: "昨天完成",
            dueDate: TestClock.date(2026, 12, 24),
            isCompleted: true,
            completedAt: TestClock.date(2026, 12, 24, 20, 0)
        )
        let digest = TodayDigestBuilder.build(tasks: [oldCompleted], now: now, calendar: calendar)
        XCTAssertEqual(digest.mode, .empty)
        XCTAssertEqual(digest.completedCount, 0)
    }

    func testDigestCollectsUnscheduledRootTasksInPriorityOrder() {
        let low = TaskSnapshot(
            title: "低优先",
            priorityRaw: TaskPriority.low.rawValue,
            createdAt: TestClock.date(2026, 12, 25, 13, 0)
        )
        let highOld = TaskSnapshot(
            title: "高优先旧事项",
            priorityRaw: TaskPriority.high.rawValue,
            createdAt: TestClock.date(2026, 12, 25, 11, 0)
        )
        let highNew = TaskSnapshot(
            title: "高优先新事项",
            priorityRaw: TaskPriority.high.rawValue,
            createdAt: TestClock.date(2026, 12, 25, 12, 0)
        )
        let scheduled = TaskSnapshot(
            title: "今天已安排",
            dueDate: TestClock.date(2026, 12, 25, 17, 30),
            dueHasTime: true
        )
        let doneUndated = TaskSnapshot(
            title: "今天完成的无日期任务",
            isCompleted: true,
            completedAt: TestClock.date(2026, 12, 25, 10, 0)
        )
        let child = TaskSnapshot(title: "无日期子任务", parentID: low.id)

        let digest = TodayDigestBuilder.build(
            tasks: [low, highOld, highNew, scheduled, doneUndated, child],
            now: now,
            calendar: calendar
        )
        XCTAssertEqual(digest.unscheduledTasks.map(\.id), [highNew.id, highOld.id, low.id])
        XCTAssertEqual(digest.activeTasks.map(\.id), [scheduled.id])
        XCTAssertEqual(digest.completedToday.map(\.id), [doneUndated.id])
        XCTAssertEqual(digest.remainingCount, 1)
        XCTAssertEqual(digest.totalCount, 2)

        let onlyUnscheduled = TodayDigestBuilder.build(
            tasks: [low, highNew],
            now: now,
            calendar: calendar
        )
        XCTAssertEqual(onlyUnscheduled.mode, .empty)
        XCTAssertEqual(onlyUnscheduled.remainingCount, 0)
        XCTAssertTrue(onlyUnscheduled.displayTasks.isEmpty)
        XCTAssertEqual(onlyUnscheduled.unscheduledTasks.map(\.id), [highNew.id, low.id])
    }

    @MainActor
    func testWidgetDigestKeepsCompletionFlagsConsistentAfterEachToggle() throws {
        let (store, _, _) = try makeTestStore()
        let first = try XCTUnwrap(store.createRootTask(
            title: "先完成这项",
            dueDate: TestClock.date(2026, 12, 25, 15, 0),
            dueHasTime: true,
            now: now
        ))
        let second = try XCTUnwrap(store.createRootTask(
            title: "仍然待完成",
            dueDate: TestClock.date(2026, 12, 25, 16, 0),
            dueHasTime: true,
            now: now
        ))
        let previouslyCompleted = try XCTUnwrap(store.createRootTask(
            title: "之前已完成",
            dueDate: TestClock.date(2026, 12, 25, 9, 0),
            dueHasTime: true,
            now: now
        ))
        store.toggleCompletion(previouslyCompleted, now: now.addingTimeInterval(-600))

        func buildDigest() -> TodayDigest {
            TodayDigestBuilder.build(
                tasks: store.tasks.map { TaskSnapshot(task: $0) },
                now: now,
                calendar: calendar
            )
        }

        let before = buildDigest()
        XCTAssertEqual(before.displayTasks.map(\.title), [first.title, second.title, previouslyCompleted.title])
        XCTAssertEqual(before.displayTasks.map(\.isCompleted), [false, false, true])

        store.toggleCompletion(first, now: now)

        // The intent's digest must keep every other row's completion flag untouched.
        // The widget renders its strike rule from exactly these snapshots.
        let after = buildDigest()
        XCTAssertEqual(after.activeTasks.map(\.title), [second.title])
        XCTAssertEqual(after.completedToday.map(\.title), [first.title, previouslyCompleted.title])
        XCTAssertEqual(after.displayTasks.map(\.isCompleted), [false, true, true])
        XCTAssertEqual(after.remainingCount, 1)
        XCTAssertEqual(after.completedCount, 2)
        XCTAssertEqual(after.totalCount, 3)
    }

    func testWidgetNextRefreshStopsAtNextDueTime() {
        let dueSoon = now.addingTimeInterval(5 * 60)
        let digest = TodayDigestBuilder.build(
            tasks: [TaskSnapshot(title: "很快到期", dueDate: dueSoon, dueHasTime: true)],
            now: now,
            calendar: calendar
        )
        XCTAssertEqual(TodayDigestBuilder.nextRefreshDate(for: digest, now: now, calendar: calendar), dueSoon)

        let empty = TodayDigestBuilder.build(tasks: [], now: now, calendar: calendar)
        XCTAssertEqual(
            TodayDigestBuilder.nextRefreshDate(for: empty, now: now, calendar: calendar),
            now.addingTimeInterval(15 * 60)
        )
    }

    @MainActor
    func testReminderDescriptorsAndRequests() throws {
        let (store, _, _) = try makeTestStore()
        let due = TestClock.date(2026, 12, 25, 17, 30)
        let reminder = TestClock.date(2026, 12, 25, 17, 0)
        let task = try XCTUnwrap(store.createRootTask(
            title: "整理本周进展",
            dueDate: due,
            dueHasTime: true,
            reminderDate: reminder,
            now: now
        ))
        _ = try XCTUnwrap(store.createRootTask(
            title: "没有提醒",
            dueDate: due,
            dueHasTime: true,
            now: now
        ))
        let done = try XCTUnwrap(store.createRootTask(
            title: "已经完成",
            reminderDate: reminder,
            now: now
        ))
        store.toggleCompletion(done, now: now)

        let descriptors = NotificationScheduler.descriptors(from: store.tasks, now: now)
        XCTAssertEqual(descriptors.map(\.taskID), [task.id])
        let descriptor = try XCTUnwrap(descriptors.first)
        let request = try XCTUnwrap(NotificationScheduler.buildRequest(for: descriptor, now: now, calendar: calendar))
        XCTAssertEqual(request.identifier, "shixu.reminder.\(task.id.uuidString.lowercased())")
        XCTAssertEqual(request.content.title, "整理本周进展")
        XCTAssertTrue(request.content.body.contains("17:30"))
        XCTAssertEqual(request.content.userInfo["taskID"] as? String, task.id.uuidString)
        let trigger = try XCTUnwrap(request.trigger as? UNCalendarNotificationTrigger)
        XCTAssertFalse(trigger.repeats)
        XCTAssertEqual(trigger.dateComponents.hour, 17)
        XCTAssertEqual(trigger.dateComponents.minute, 0)

        let past = ReminderDescriptor(taskID: UUID(), title: "过去", fireDate: now.addingTimeInterval(-1), dueDate: nil, dueHasTime: false)
        XCTAssertNil(NotificationScheduler.buildRequest(for: past, now: now, calendar: calendar))
        XCTAssertFalse(NotificationScheduler.isUsable(.denied))
        XCTAssertTrue(NotificationScheduler.isUsable(.authorized))
    }

    func testPreviewDataIsPopulatedAndConsistent() {
        let preview = WidgetPreviewData.digest(now: now, calendar: calendar)
        XCTAssertEqual(preview.mode, .today)
        XCTAssertGreaterThan(preview.totalCount, 0)
        XCTAssertGreaterThanOrEqual(preview.completedCount, 1)
        XCTAssertFalse(preview.displayTasks.isEmpty)
        XCTAssertFalse(preview.unscheduledTasks.isEmpty)
    }
}
