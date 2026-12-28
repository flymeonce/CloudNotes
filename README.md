# 云中札记

一个只为 macOS 而生的黑白主调本地待办应用：把今天要做的事放上一条时间线，重要的事准时提醒，小步骤拆成子任务，也可以在桌面小组件里直接完成。

SwiftUI · SwiftData · WidgetKit · App Intents · UserNotifications，全部原生，数据不离开这台 Mac。

![云中札记 · 今天](docs/screenshots/app-today.png)

> 源码工程目录、target 与 Bundle ID（`com.shixu.todo`）仍沿用内部技术代号 Shixu；用户可见的 App 名称、窗口、菜单、通知与小组件分类均为 **云中札记**。

## 能做什么

| | |
|---|---|
| **今天** | 一张 24 小时「时间线」标出今天所有定时任务与当前时间；有逾期、今天、今天已完成三个分组 |
| **时间视图** | 即将到来（按天分组）、全部任务（已逾期／今天／接下来／未安排）、已完成 |
| **清单** | 自定义清单名称与五种低饱和、可区分的清单色；支持新增、改名、换色、删除（任务自动移入收集箱） |
| **任务** | 标题、备注、清单、优先级（无／低／中／高）、到期日期与可选到期时间；勾选后标题显示删除线 |
| **子任务** | 任务下可继续拆分子任务，支持勾选、直接改名、打开为独立详情、删除；子任务完成后同样显示删除线；详情面板提供完成进度 |
| **时间提醒** | 到期提醒可设为到期时、提前 10 分钟、提前 1 小时，或任意日期时间；由本地通知送出 |
| **快速录入** | 当前视图的上下文快速添加；完整新建面板；⌘N；支持用 App Intents 从快捷指令新建 |
| **查找** | ⌘F 聚焦搜索；搜索范围覆盖标题、备注与任意层级的子任务 |
| **桌面小组件** | 小、中、大、超大四种尺寸；显示剩余数、完成进度与今日任务，超大尺寸采用顶部圆环进度 + 「今日待办／未安排事项」双栏布局；配色随系统浅／深外观自动切换，点按圆圈通过 App Intent 完成，点按标题回到对应任务，点按垃圾桶直接删除任务（无二次确认） |
| **体验** | 浅色／深色自适应、空状态、完成撤销语义、删除确认、键盘快捷键、内嵌任务详情面板 |

<table>
  <tr>
    <td width="50%"><img src="docs/screenshots/app-inspector.png" alt="任务详情与子任务"></td>
    <td width="50%"><img src="docs/screenshots/new-task.png" alt="新建任务"></td>
  </tr>
  <tr>
    <td><img src="docs/screenshots/widget-light.png" alt="浅色系统外观下的小组件"></td>
    <td><img src="docs/screenshots/widget-dark.png" alt="深色系统外观下的小组件"></td>
  </tr>
</table>

完成父任务后，被级联完成的全部子任务也会一起显示删除线；重新打开父任务时只恢复同一批被级联的子任务。截图见 [completed-strikethrough.png](docs/screenshots/completed-strikethrough.png)。

## 直接运行

仓库已带一份签好名的本地构建：

```text
dist/云中札记.app
dist/云中札记-1.0.7.zip
```

在当前电脑上双击即可打开。它用 ad-hoc 签名，不需要 Apple 开发者账号；在另一台 Mac 上首次打开时，按下面的 ZIP 安装步骤处理系统提示。

1. **首次打开**：`云中札记` 在本地生成一组示例任务，并立即展示“今天 / 即将到来 / 已完成”等视图。
2. **开启提醒**：点击侧边栏底部的「开启到期提醒」，按系统提示允许通知。只有点了这个按钮才会请求权限。
3. **添加小组件**：打开「通知中心 → 编辑小组件…」，或右键桌面空白处 →「编辑小组件…」，搜索 **云中札记**（小组件名为「云中札记 · 今天」），拖到桌面或点预览即可。首次启动应用后，扩展才能被小组件库发现。

### 在新电脑上用 ZIP 安装

`云中札记-1.0.7.zip` 里只有 `云中札记.app` 本体，不包含任务数据。

1. 双击 ZIP，解压得到 `云中札记.app`。
2. 把它拖进「应用程序」文件夹。不要在压缩包里或下载文件夹中长期运行。**只保留一份 App**：如果同目录已经有 `云中札记.app`，Finder 会生成 `云中札记 2.app`，两个副本的 Bundle ID 相同，会导致 WidgetKit 忽略或混淆小组件扩展。请只保留 `/Applications/云中札记.app`，其它副本移到废纸篓。
3. 首次双击启动。这个构建只有本地 ad-hoc 签名，没有 Developer ID，也没有经过 Apple 公证；新 Mac 的 Gatekeeper 可能提示「无法验证开发者」或阻止打开。
   - 先尝试右键点 `云中札记.app` →「打开」。
   - 若系统仍然阻止：打开「系统设置 → 隐私与安全性 → 安全性」，在底部点「仍要打开」，输入密码确认。
   - 若提示「已损坏」，在终端执行下面的命令再打开：

     ```bash
     xattr -dr com.apple.quarantine /Applications/云中札记.app
     ```

4. 首次启动会生成本机示例任务。**桌面小组件不会自动出现**，必须手动添加：右键桌面空白处 →「编辑小组件…」→ 搜索「云中札记」→ 添加「云中札记 · 今天」。如果改过安装位置或删过重复副本后小组件库还是空的，退出并重新打开通知中心（或重启系统）让系统重新扫描扩展。
5. ZIP 不含任务数据，也不通过 iCloud 同步。若要把旧电脑的任务带过去：先退出旧电脑上的云中札记，再把旧电脑的整个 `/Users/Shared/YunzhongZaji/` 文件夹复制到新电脑的同一路径，然后启动。
6. 关闭主窗口后 App 进程会退出，这是当前版本的预期行为。桌面小组件由系统 WidgetKit 独立刷新，不依赖 App 常驻后台；菜单栏里也不会留下后台图标。

> ZIP 是压缩归档，解压后手动拖入「应用程序」；DMG 是磁盘映像，挂载后拖入「应用程序」再推出。两者安装后的 App 相同，Gatekeeper 的安全检查也相同：下载的 App 仍需有效签名、公证，或由用户手动确认首次打开。

也可以从源码运行：

```bash
cd Shixu
open Shixu.xcodeproj
```

在 Xcode 中选择 `Shixu` scheme 与 `My Mac` 后运行。若不想打开 Xcode，可在终端执行一条命令完成生成工程、构建、ad-hoc 签名并输出 `dist/云中札记.app`：

```bash
./scripts/build_local.sh Release
```

需要 [XcodeGen](https://github.com/yonaskolb/XcodeGen)（`brew install xcodegen`）。`Shixu.xcodeproj` 已包含在仓库里；修改 `project.yml` 后运行 `xcodegen generate` 即可重新生成。

### 环境

- macOS 14 Sonoma 或更高（在 macOS 15.7.7 / Apple Silicon 上验证）
- Xcode 16 或更高（使用 Xcode 26.1 构建，Swift 5 语言模式）

## 桌面小组件

小组件与主应用是同一个 `ShixuCore` 数据模型的两个消费者：

- `ShixuWidget` 是真正的 WidgetKit App Extension，`ShixuWidgetBundle` 里注册了一个 `StaticConfiguration`。
- 四种 family 都有独立布局：小号剩余数 + 两行任务，中号分栏数据 + 三行任务，大号进度环 + 五行任务，超大号顶部圆环进度 + 今日待办／未安排事项双栏（各最多五行）。
- 每次生成 timeline 都用 `SharedStore` 打开同一个 SwiftData 数据库并生成值类型 `TaskSnapshot`；`TodayDigestBuilder` 把纯数据整理成“今天／接下来／空”三种状态，并额外收集未安排根任务供超宽版使用。
- 刷新时机：每 15 分钟、下一个到期时刻（若更近）或次日零点；主应用保存数据后还会调用 `WidgetCenter.reloadAllTimelines()`。
- 每个任务前的圆圈是一个 `Button(intent: ToggleTaskCompletionIntent(taskID:))`。该 intent 同时编进 App 与 Widget（metadata 两边都有），所以应用在运行时可以由应用进程执行；未运行时由扩展进程直接执行。
- 每个任务行右侧的垃圾桶是 `Button(intent: DeleteTaskIntent(taskID:))`，执行后立即删除任务及其子任务，不经过确认弹窗。
- 点按任务标题使用 `Link` 打开 `yunzhong://task/<UUID>`；点按空白处使用 `widgetURL` 回到今天或第一个任务。
- 小组件里完成任务后，`TaskIntentPerformer` 会取消对应待发通知、保存到共享数据库、发本地与分布式通知并刷新 timeline。主应用处于运行状态时会重新从磁盘读取对象，界面立即更新；否则下次激活时同步。
- 主场景使用单实例 `Window`：点按任务标题与空白区域的 `yunzhong://` 深链都会复用这唯一主窗口，不会每点一次就新增一个窗口。
- 已完成标题的删除线由独立的细线 overlay 绘制，避免 macOS WidgetKit 在未悬停时不绘制 `Text.strikethrough` 的渲染问题。
- 整个小组件色板跟随系统浅／深外观实时切换：深色为 `#050505` 纯色底，浅色为暖白纸色底；不是只给背景换色，文字、进度环与细线也会一起反色。

应用的构建产物是 `dist/云中札记.app`，小组件扩展位于 `Contents/PlugIns/云中札记Widget.appex`（代码模块名仍为 `ShixuCore` / `ShixuWidget`）。

### 在系统小组件库里的样子

系统小组件库里分类名为 **云中札记**，小组件标题为「云中札记 · 今天」。把小组件加入通知中心/桌面后，它读取到的是真实的本地数据，而不是预览占位数据。

> 如果这台 Mac 曾经装过旧版，通知中心可能缓存旧的分类名。退出并重新打开通知中心（或重启通知中心进程）后就会刷新为新名称。

### 超大尺寸（systemExtraLarge）

`systemExtraLarge` 从 macOS 14 起可用，与项目最低系统一致。超宽版把常用信息收进顶部横条，下面用双栏分开“今天要做的”和“还没安排的”：

- 顶部：左侧是剩余数与圆环进度（环心显示「已完成 / 总数」），右侧是日期；接下来模式圆环位置换成日出图标。
- 左栏「今日待办」：按到期时间列出未完成任务（含逾期，逾期用警示色标出「已逾期」），最多 5 项；有空间时在末尾按完成时刻从早到晚列出当天已完成任务，保留重新打开的能力。超出时提示「还有 n 项待办」。
- 右栏「未安排事项」：沿用应用的「未安排」定义，即 `dueDate == nil` 的未完成根任务，按优先级、创建时间排序，最多 5 项；超出时提示「还有 n 项未安排」。子任务和已完成任务不会进入这一栏。
- 接下来模式：左栏改为「即将到来」，日期用「明天／12月30日」加具体时刻或「全天」显示；右栏仍是未安排事项。
- 空状态：两栏各自显示留白说明；即使今天没有安排，右栏的未安排事项仍然可以查看和操作。

下图为 692×354 点的设计预览（离屏渲染）：

| 浅色 | 深色 |
|---|---|
| ![超大尺寸浅色预览](docs/screenshots/widget-extra-large-light.png) | ![超大尺寸深色预览](docs/screenshots/widget-extra-large-dark.png) |

### 关于 1:2 竖条小组件

macOS 的 WidgetKit 只开放了固定的系统 family：`systemSmall`、`systemMedium`、`systemLarge`、`systemExtraLarge`，没有自定义长宽比的接口，也不能提交一个“宽 1、高 2”的 system widget。因此 **1:2 竖条不能作为系统桌面小组件出现在小组件库里**。

目前提供小、中、大、超大的全部四种系统尺寸，不另做桌面浮窗替代（浮窗虽然可以做到 1:2，但它属于应用窗口，不出现在系统小组件库里）。

### 1.0.1 修复

- 小组件完成或重新打开任务后，所有已完成标题都会立即显示删除线，不再只有鼠标悬停的那一行正确。
- 主窗口改为单实例 `Window` 场景：从小组件标题、空白区域或连续多个 `yunzhong://` 深链进入 App 时，都只会复用唯一主窗口。

![完成后的小组件：三个已完成标题都带有删除线](docs/screenshots/widget-completed-strikethrough.png)

### 1.0.2 配色更新

- 深色外观下的底色改为 `#050505` 纯色，不再使用深棕渐变；浅色外观切到暖白纸色。使用 macOS 系统外观切换即可即时生效，无需重开 App。
- 任务前的圆圈改用所属清单的原色并提高线宽，小圆点从 4.5pt 放大到 5.5pt；未完成任务不再使用 38% 的淡色描边。
- 文字、进度环、分隔线与完成勾选使用同一套自适应色板，浅色／深色下都保持对比度。

| 浅色外观 | 深色外观 |
|---|---|
| ![浅色外观](docs/screenshots/widget-light.png) | ![深色外观](docs/screenshots/widget-dark.png) |

### 1.0.3 清单色辨识

- 五种清单色改为可区分的低饱和色：墨黑、石墨蓝、岩棕、暖砂、雾紫；时间线节点、侧边栏清单圆点、任务圆圈、任务清单小圆点和小组件同步使用。
- 固定深色的侧栏改用始终明亮的 `sidebarColor`，修复浅色系统外观下清单圆点落到深色底上难以辨认的问题。
- App 任务前的完成圆圈现在始终使用所属清单颜色，不再只在鼠标悬停时着色；侧栏清单点加大到 9pt，任务行里的小圆点加大到 7pt。

### 1.0.4 内存与刷新审查

- `SharedStore.makeContainer()` 现在在每个进程内复用一个磁盘 `ModelContainer`，不再在每次小组件时间线加载或 App Intent 执行时新建容器。
- 时间线加载用 `autoreleasepool` 包住短生命周期的 `ModelContext`；`RootView` 对 `revision` 相关的小组件刷新和提醒同步做 250ms 合并，对外部刷新通知做 300ms 合并，并在 await 后检查取消，避免被取消的旧任务继续请求 WidgetKit。
- 空闲时 App RSS 稳定（约 98MB），`leaks` 检查为 0；对 App 连续注入 200 次 store-change 通知的压力测试中 RSS 89.0→89.4MB，Widget 扩展 49.8→52.8MB（随后回落），没有持续线性增长；30 次强制时间线重建的 Widget 物理 footprint 为 16.3→17.0MB。强制刷新后 `leaks` 只报告少量 SwiftData 模型图 root cycle（约 20KB），未发现业务代码持有的持续增长对象。
- 审查覆盖：两个 30 秒计时刷新任务、`DistributedNotificationCenter` 监听任务、`TaskStore.noteEditing` 去抖任务和 `AppDelegate` 的延迟回调都跟随视图/主窗口生命周期或可取消；没有常驻 `Timer`、未注销 NotificationCenter 观察者或无限重试。

### 1.0.5 小组件直接删除

- 任务行右侧新增垃圾桶按钮，使用独立的 `DeleteTaskIntent`：点按即删，不打开确认弹窗。
- 删除父任务会按模型级联规则同时删除子任务，并取消它们的待发提醒；对已被其他页面删除的旧行再次点按为空操作。
- 底部操作提示更新为「圆圈完成 · 标题打开 · 垃圾桶删除」。

![小组件任务行上的删除按钮](docs/screenshots/widget-delete-button.png)

### 1.0.6 systemExtraLarge

- 新增 `systemExtraLarge` 超宽系统桌面小组件（macOS 14+）：顶部左侧为剩余数与圆环进度（环心显示已完成数／总数），右侧为日期；下方双栏展示「今日待办」与「未安排事项」，两栏各最多 5 项，超出时在栏内提示剩余数量。
- 「今日待办」按到期时间排列并保留逾期警示，有空位时在末尾按完成时刻从早到晚保留当天已完成任务，可直接重新打开；「未安排事项」来自 `TodayDigest.unscheduledTasks`，即 `dueDate == nil` 的未完成根任务，按优先级、创建时间排序。
- 「接下来」模式下左栏改为「即将到来」，日期用「明天／12月30日」加具体时刻或「全天」显示，顶部圆环位置换成日出图标；今天没有待办或没有未安排事项时，两栏各自显示留白说明。
- 小／中／大三种尺寸布局保持不变；`TodayDigest` 与小组件预览数据补充未安排事项，测试增至 20 个。
- 已在 macOS 15.7.7 上把桌面小组件切换为「超大」做真实 WidgetKit 渲染验证（临时任务验证后已撤回并恢复原共享数据库）；设计预览见上文「超大尺寸」。

### 1.0.7 新图标

- 应用图标改为只含一个“札”字的黑白字标：《札，收笔成云》。木字旁横画微拱，像展开的纸页；竖弯钩收笔回卷成一枚云头，也像卷起的纸角。
- 图标只保留文字，全图仅使用墨黑 `#111110` 与纸白 `#F7F5EF`，圆角方形遵循 macOS 图标网格。
- `scripts/generate_icon.py` 改为从 `docs/icon/yunzhong-zaji-icon.svg` 生成整套 AppIcon 与 1024px 母版；侧栏和设置页的 `ShixuLogoMark` 同步换成新字标。
- 设置页底部版本号改为读取 `CFBundleShortVersionString`，不再写死旧版本号。

## 架构

```text
┌──────────────────────────── 云中札记.app ────────────────────────────┐
│ SwiftUI 窗口                                                       │
│   AppRouter · ReminderCenter · TaskStore (@MainActor, @Observable) │
│                         │                                          │
│                SwiftData ModelContext                              │
│                         │                                          │
│                   SharedStore.storeURL()                           │
└─────────────────────────┼──────────────────────────────────────────┘
                          │
          /Users/Shared/YunzhongZaji/YunzhongData/Yunzhong.store
          (或 SwiftData 支持的 App Group 容器)
                          │
┌─────────────────────────┼──────────────────────────────────────────┐
│ WidgetKit Provider ─→ 新的 ModelContext → TaskSnapshot[] → TodayDigest│
│   ShixuWidget 视图（小／中／大）   Button(intent:) · Link(widgetURL)  │
│                         │                                          │
│ ToggleTaskCompletionIntent → TaskIntentPerformer                  │
│   · TaskMutations（级联完成／撤销）                                │
│   · NotificationScheduler.cancelPending(...)                       │
│   · WidgetCenter.reloadAllTimelines()                              │
│   · DistributedNotificationCenter → 主应用 reloadFromDisk()       │
└────────────────────────────────────────────────────────────────────┘
```

### 模块

| 路径 | 作用 |
|---|---|
| `ShixuCore/Models` | `TaskItem`（自引用子任务）、`TaskList`、`TaskSnapshot`、优先级与清单颜色 |
| `ShixuCore/Services` | `SharedStore`、`TaskStore`、`TaskQueries`、`TaskMutations`、`TaskDateText`、`TodayDigestBuilder`、`NotificationScheduler`、`TaskIntentPerformer`、`DeepLink` |
| `Shixu/App` | `ShixuApp`、`AppDelegate`、`ShixuAppIntents`、`AppRouter`、`ReminderCenter`、菜单命令 |
| `Shixu/Views` | 根布局、侧边栏、时间线、任务列表、任务行、详情面板、新建任务、清单编辑、设置与通用组件 |
| `ShixuWidget` | WidgetKit bundle、timeline provider、入口视图与四种尺寸的视图 |
| `SharedIntents` | 同时编入 App 与 Widget 的 `ToggleTaskCompletionIntent`、`DeleteTaskIntent` |
| `ShixuTests` | 20 个 XCTest：数据变更、级联语义、查询、分组、搜索、摘要、小组件完成态、未安排摘要、通知请求、深链、数据写入与重载 |
| `scripts/generate_icon.py` | 从 SVG 母版生成整套 macOS AppIcon（Pillow + CairoSVG） |
| `scripts/build_local.sh` | 生成工程 → 构建 → 逐层 ad-hoc 签名 → 复制到 `dist/` → 注册小组件扩展 |
| `scripts/package_release.py` | 将 `dist/云中札记.app` 打成只含应用本体的版本化 ZIP，保留权限与框架 symlink，并替换旧包 |

### SwiftData 与跨进程同步

SwiftData 的 `@Query` 不会观察另一个扩展进程写入的变化。这个项目因此把界面读取统一交给 `TaskStore`：

- 数据写入（勾选、改日期、新增子任务、删清单等）走 `TaskStore`，立刻 `save()` 并递增 `revision`；文本与日期编辑会 320ms 防抖后保存。
- 应用激活、应用内本地通知、分布式通知到达时，会 `flush()` 并从新的 `ModelContext` 整体 `reloadFromDisk()`。
- `revision` 变化触发 `ReminderCenter.sync` 与 `WidgetCenter.reloadAllTimelines()`，所以通知与小组件不需要手动刷新。
- 两套 SwiftData 上下文同时指向一个 store 的情况下，测试验证了另一个上下文写入后 `reloadFromDisk()` 能读到新标题。

### 完成与撤销

- 完成父任务会级联完成其全部未完成子任务，并写入同一个 `completedAt` 时间戳；任务行、详情标题、子任务行、时间线标签与小组件中的已完成标题都会显示删除线。
- 重新打开父任务时，只重新打开与父任务同一个时间戳的子任务；之前独立完成的子任务保持完成。
- 重新打开子任务或给已完成任务新增子任务，会重新打开它的父级。

这些语义都可直接在 `TaskMutations.swift` 中读到，并由 `TaskStoreTests` 覆盖。

### 本地通知

- 通知只使用一个来源：每个未完成任务 `reminderDate` 的 `UNCalendarNotificationTrigger`，identifier 固定为 `shixu.reminder.<uuid>`。
- `ReminderCenter` 只增删自己前缀的 pending requests，不会动其他通知。
- 完成任务、删除任务、改提醒时间、删除清单或清空任务，都会在保存后的 revision 同步里自动重排。
- 应用在前台时由 `AppDelegate` 返回 `[.banner, .list, .sound]`；点按通知经 `userInfo["taskID"]` 打开对应任务的详情面板。
- 通知权限只在用户打开提醒开关或点击「允许通知」时请求；拒绝后仍然可以保存提醒时间，界面会说明未送达。

> 本次自动化验证没有代替用户点击系统权限弹窗，因此「权限授予后的真实通知投递」未做端到端验证；`NotificationScheduler` 的请求内容、identifier、时间组件与过滤逻辑有单元测试覆盖。

### App Intents 与深链

- `ToggleTaskCompletionIntent(taskID:)` — 小组件圆圈按钮使用，同时暴露给快捷指令。
- `DeleteTaskIntent(taskID:)` — 小组件垃圾桶按钮使用，直接删除任务及其子任务，不弹确认。
- `AddTaskIntent(title:listName:)` — 可在快捷指令里新建任务到收集箱或某个同名清单，完成后会刷新小组件并通知正在运行的应用。
- `OpenTodayIntent` + `ShixuShortcuts` — 「在云中札记中查看今天」等 App Shortcut 短语。
- 支持的 URL：`yunzhong://today`、`upcoming`、`all`、`completed`、`list/<UUID>`、`task/<UUID>`、`new?title=…`。

> Siri 短语与 AddTaskIntent 的快捷指令 UI 没有在本次自动化验证中实际触发；intent metadata 由 Xcode 成功导出（App 与 Widget 双方）。

## 存储模式与权限

这个项目有两种明确的数据位置，由 Info.plist 的 `ShixuStorageMode` 控制。

### 1. 默认：本机共享文件夹（零配置，本地 ad-hoc 构建使用）

```text
/Users/Shared/YunzhongZaji/YunzhongData/Yunzhong.store
```

- 两个 target 都开启 App Sandbox，且只有一个很窄的临时例外：`com.apple.security.temporary-exception.files.absolute-path.read-write` → `/Users/Shared/YunzhongZaji/`。
- 目录由应用以 `0700` 权限创建，仅当前用户可读写；数据完全在本机、无网络请求、无账号。
- **为什么不用 App Group？** 在 macOS 15 Sequoia+ 上，没有 Apple 签名身份的 ad-hoc 构建使用 `group.*` App Group 时，主应用可以打开容器，但 Widget 扩展会在 `kTCCServiceSystemPolicyAppData` 的无声拒绝中打不开数据库（`Unknown failure to access file: 1`）。这是系统对“访问其他应用数据”的 TCC 限制，Widget 不允许展示该授权弹窗。Team ID 前缀的 App Group 形式也需要真实的签名 team。`sharedFolder` 模式让未配置开发者账号的 Mac 也能直接使用小组件。
- 这是开发/本地分发模式，**App Store 不接受**临时例外 entitlement。

### 2. 上架或 Developer ID 分发：App Group

准备一个真实 Apple 开发者 Team 或 Personal Team 后：

1. 在 `project.yml` 的两个 target（`Shixu`、`ShixuWidget`）上设置自己的 `DEVELOPMENT_TEAM`、Bundle ID，并启用 Automatic Signing；给两个 target 添加同一个注册过的 App Group（如 `group.com.yourdomain.shixu`）。
2. 把两个 target 的 entitlements 从临时例外换成：

   ```xml
   <key>com.apple.security.application-groups</key>
   <array><string>group.com.yourdomain.shixu</string></array>
   ```

3. 把 `Shixu/Info.plist` 与 `ShixuWidget/Info.plist` 的 `ShixuStorageMode` 都改为 `appGroup`，并把 `ShixuCore/Services/SharedStore.swift` 的 `appGroupID` 改成同一个值。
4. 用正常 Xcode 签名重新构建。若用 Personal Team，macOS 上要用 `<TEAM_ID>.<group-name>`（不带 `group.` 前缀）的未配置形式；App Store/Developer ID 则使用带 provisioning profile 授权的 `group.*` 形式。

切回 App Group 后不再需要 `/Users/Shared/YunzhongZaji` 的临时例外。`SharedStore.storageMode` 会让应用、App Intent 和小组件同时切换，不会一半读旧库一半读新库。

### 重置示例数据

先退出应用，然后：

```bash
rm -rf /Users/Shared/YunzhongZaji
defaults delete com.shixu.todo yunzhong.didSeedSamples.v1
```

下次启动会重新生成一组相对当前时间排好的示例任务。若使用 App Group 模式，请删除对应 group 容器内的 `YunzhongData`。

## 快捷键

| 快捷键 | 动作 |
|---|---|
| `⌘ N` | 新建任务（打开完整新建面板） |
| `⌘ F` | 聚焦搜索 |
| `⌘ I` | 显示／隐藏任务详情（没有选中任务时会打开当前列表第一项） |
| `esc` | 关闭任务详情、新建面板或清单编辑弹窗 |
| `Return` | 确认新建任务标题、快速添加或添加子任务 |

## 验证记录

构建环境：macOS 15.7.7（24G720），Xcode 26.1（17B55），Apple Silicon arm64。

- `xcodebuild ... build`：Release 构建成功，无警告。
- `xcodebuild ... test`：**20 个 XCTest，全部通过（0 failures）**。
  - 覆盖：子任务级联完成与撤销、重新打开、删除级联、删清单移入收集箱、示例首启与仅生成一次、两个上下文重载、防抖保存、到期／逾期规则、各智能视图分组与计数、搜索备注与嵌套子任务、清单分组、深链往返、TodayDigest 三种模式、小组件完成态、通知 request、小组件预览数据。
- 用 Computer Use 做了真实界面验证：
  - 启动、截图、打开任务详情、编辑字段、添加子任务（1/3 → 1/4）。
  - 黑白主题与改名后的界面验证：窗口、菜单、设置、通知文案、小组件库分类与标题都显示「云中札记」。
  - 勾选任务后，任务标题与其全部子任务均显示删除线；撤销后恢复为未完成样式，截图见 `docs/screenshots/completed-strikethrough.png`。
  - 完成父任务后 4 个子任务全部完成、计数与已完成分组更新；重新打开后只恢复被级联的子任务。
  - 在新建面板输入标题、关闭/打开到期和指定时间，创建后自动打开详情；删除有确认。
  - 搜索子任务关键词能找到父任务；切换即将到来、清单和设置窗口。
  - 在系统小组件库找到「云中札记」当时的三个预览；实际加入通知中心后读到了实时数据（4 项待完成）。
  - 在小组件里点按「续订团队使用的域名」的完成圈：小组件即时从 4 变 3，主应用的“今天/全部任务/已完成”计数与列表同步更新。
  - 修复回归（1.0.1）：在真实桌面小组件里完成和重新打开任务后，所有已完成标题都立刻带删除线，级联完成父任务也一致；点按任务标题会打开对应任务详情，且多次打开深链后主窗口仍然只有一个。
  - 配色回归（1.0.2）：在系统浅色／深色外观之间实时切换，小组件背景、文字、进度环和任务圆圈同步反色；深色底色取样为 `#050505`；放大的圆圈与小圆点对比度明显提高，完成交互仍正常。
  - 清单色回归（1.0.3）：侧栏、时间线节点、任务圆圈与任务清单小圆点改成可区分的蓝灰、暖棕、砂金、雾紫；浅色系统外观下侧栏圆点不再因深色底而失去对比度。
  - 内存审查（1.0.4）：空闲 60 秒 RSS 稳定；`leaks` 为 0；200 次外部 store-change 压力测试后 App/小组件内存无持续线性增长；已退出启动的 App 和小组件扩展进程。
  - 小组件删除回归（1.0.5）：在桌面小组件点按普通任务的垃圾桶，确认没有弹窗、任务立即消失并重排；再点按带 2 个子任务的父任务，父任务与子任务全部从数据库消失；测试后已从备份恢复原数据。
  - 超大尺寸（1.0.6）：顶部左侧为「剩余数 + 圆环进度」、右侧日期，下方为「今日待办／未安排事项」双栏。在 692×354 点离屏渲染中检查了浅色／深色、逾期、接下来、空状态、仅有未安排事项和两栏溢出；并在 macOS 15.7.7 上把桌面已有的云中札记小组件通过系统菜单切换为「超大」，确认真实 WidgetKit 渲染出圆环进度（2/6）、今日待办与未安排事项双栏及操作控件。验证用的临时任务已撤回，原共享数据库已恢复。
  - 打包（1.0.6）：`dist/云中札记-1.0.6.zip` 仅包含 `云中札记.app`，解压后通过 `codesign --verify --deep --strict`，版本号与构建号一致。
  - 图标与界面（1.0.7）：`scripts/generate_icon.py` 从 `docs/icon/yunzhong-zaji-icon.svg` 重新生成 10 张 AppIcon 与 1024px 母版；构建产物包含 `AppIcon.icns` 与 `Assets.car`。用 Computer Use 启动 `dist/云中札记.app`，确认侧栏与设置页显示新字标、系统“关于云中札记”面板显示新图标与版本 `1.0.7 (9)`；`NSWorkspace.icon(forFile:)` 取到的应用图标与母版一致，设置页底部显示 `云中札记 1.0.7`。
  - 构建与测试（1.0.7）：Release 构建成功，无警告；20 个 XCTest 全部通过（0 failures）。
  - 打包（1.0.7）：`dist/云中札记-1.0.7.zip` 仅包含 `云中札记.app`，UTF-8 文件名，保留 6 个框架 symlink，不含 `__MACOSX` 或 `.DS_Store`；解压后通过 `codesign --verify --deep --strict`，版本号与构建号一致。
  - 安装（1.0.7）：`/Applications/云中札记.app` 已由 1.0.6 覆盖为已签名的 1.0.7；刷新图标缓存后，安装版的侧栏、设置页、“关于云中札记”面板与 `NSWorkspace` 均显示新字标，版本为 `1.0.7 (9)`，`pluginkit` 中的小组件扩展也已更新为 1.0.7。
  - 验证后恢复测试前的任务数据；没有移除或重排桌面上已有的小组件。
- 未端到端验证：系统通知授权弹窗后的实际横幅投递；Siri/快捷指令运行；从小组件库把组件拖到桌面的拖放过程。

## 测试

```bash
cd Shixu
BUILD_TMP="$(mktemp -d)"
TMPDIR="$BUILD_TMP/" xcodebuild \
  -project Shixu.xcodeproj -scheme Shixu -configuration Debug \
  -derivedDataPath .derived -destination 'platform=macOS,arch=arm64' \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO \
  'OTHER_SWIFT_FLAGS=$(inherited) -disable-sandbox' test
rm -rf "$BUILD_TMP"
```

在普通 Xcode 里直接按 `⌘U` 也可以在**已配置好正常签名**的环境运行测试。测试不访问真实数据库，全部使用内存 `ModelContainer`；`-disable-sandbox` 仅用于编译器宏插件在自动化沙箱里嵌套运行的情况。

## 已知边界

- 纯本地、无 iCloud 同步、无账号、无网络代码。
- 未包含重复任务、附件、拖拽排序、通知里的内联“完成”操作。
- 默认本地分发方式使用 `/Users/Shared/YunzhongZaji` 的开发模式，正式上架前需要按上面的说明切换到 App Group。
- 小组件是只读快照 + 单个完成按钮 intent；不在小组件内直接编辑标题或日期。
- 1:2 竖条不能作为系统 WidgetKit 小组件实现（原因见上文）；可选替代是 1:2 的桌面浮窗，但不在系统小组件库内。

---

图标设计源文件为 `docs/icon/yunzhong-zaji-icon.svg`，由 `scripts/generate_icon.py` 生成 `Shixu/Assets.xcassets/AppIcon.appiconset` 与 `docs/app-icon-1024.png`；设计说明与多尺寸预览见 `docs/icon/yunzhong-zaji-icon-preview.png`。
