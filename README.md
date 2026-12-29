# 云中札记

云中札记是一款专为 macOS 设计的本地待办与时间管理应用。它把今天要做的事放上一条 24 小时时间线，让重要的任务准时提醒；清单、子任务、优先级与桌面小组件，帮你从容安排每一天。

所有数据只保存在这台 Mac 上：无需账号、不联网、不收集任何信息。

## 应用介绍

- **今天的时间线**：用一条 24 小时时间线标出今天的定时任务和当前时间，分开呈现逾期、今天与已完成事项。
- **清单与子任务**：用五种低饱和颜色区分清单；把复杂任务拆成可勾选、可独立编辑的子任务。
- **到期提醒**：为任务设置到期日期、时间和提前提醒，由系统本地通知准时送达。
- **快速录入与搜索**：在当前视图直接添加任务，或用 `⌘ N` 打开完整新建面板、用 `⌘ F` 搜索标题、备注和子任务。
- **外观**：设置中可在「跟随系统」「浅色」「深色」之间切换；左侧操作列使用随主题变化的 macOS 原生磨砂材质。
- **桌面小组件**：支持小、中、大、超大四种尺寸，可直接在桌面勾选完成或删除任务。
- **完全本地**：使用 SwiftUI、SwiftData、WidgetKit 与 App Intents 原生构建，任务数据不会离开你的 Mac。

## 图片展示

### 今天与时间线

| 浅色外观 | 深色外观 |
| --- | --- |
| ![浅色外观下的今天视图](docs/screenshots/app-today.png) | ![深色外观下的今天视图](docs/screenshots/app-today-dark.png) |

### 任务详情与设置

![任务详情：备注、清单、到期时间、提醒、优先级与子任务](docs/screenshots/app-inspector.png)

<img src="docs/screenshots/settings.png" alt="设置页：外观、到期提醒、桌面小组件、本地数据与键盘快捷键" width="560">

### 桌面小组件

| 浅色外观 | 深色外观 |
| --- | --- |
| ![浅色外观下的小组件](docs/screenshots/widget-light.png) | ![深色外观下的小组件](docs/screenshots/widget-dark.png) |

| 超大尺寸 · 浅色 | 超大尺寸 · 深色 |
| --- | --- |
| ![超大尺寸小组件的浅色外观](docs/screenshots/widget-extra-large-light.png) | ![超大尺寸小组件的深色外观](docs/screenshots/widget-extra-large-dark.png) |

## 安装

最新安装包：[dist/云中札记-1.0.8.zip](dist/云中札记-1.0.8.zip)。压缩包内只有 `云中札记.app`，不包含任务数据。

1. 双击 ZIP 解压，得到 `云中札记.app`。
2. 将应用拖入「应用程序」文件夹。若已安装旧版本，选择「替换」；请只保留一份 `云中札记.app`，避免多个副本同时存在导致小组件无法正确加载。
3. 打开云中札记。首次启动会在本机生成一组示例任务；在侧栏底部点击「开启到期提醒」，即可按系统提示允许本地通知。
4. 右键桌面空白处 →「编辑小组件…」→ 搜索「云中札记」→ 添加「云中札记 · 今天」，可选小、中、大或超大尺寸。

升级或覆盖安装不会删除已有任务。任务数据保存在 `/Users/Shared/YunzhongZaji/`；关闭主窗口后应用退出，桌面小组件仍由系统独立刷新。

> 安装包使用本地 ad-hoc 签名，未经过 Apple 公证。首次打开若提示无法验证开发者，请右键点击应用并选择「打开」；若仍被阻止，可前往「系统设置 → 隐私与安全性」点击「仍要打开」。若提示应用已损坏，可在终端执行：
>
> ```bash
> xattr -dr com.apple.quarantine /Applications/云中札记.app
> ```

## 环境

- **运行环境**：macOS 14.0 Sonoma 或更高版本，Apple Silicon（arm64）。无需网络连接或额外运行依赖。
- **桌面小组件**：由 macOS WidgetKit 提供，首次启动应用后可在桌面或通知中心添加。
- **数据存储**：全部保存在本机 `/Users/Shared/YunzhongZaji/`，不使用账号、云同步或第三方服务。
- **源码构建**：Xcode 26（Swift 5 语言模式）、[XcodeGen](https://github.com/yonaskolb/XcodeGen) 与 Python 3。执行以下命令即可生成工程、构建、签名并打包：

  ```bash
  ./scripts/build_local.sh Release
  python3 scripts/package_release.py
  ```
