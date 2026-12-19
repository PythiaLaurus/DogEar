# DogEar

[English](README.md) | **简体中文**

[![Flutter](https://img.shields.io/badge/Flutter-Windows-blue.svg)](https://flutter.dev)
[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)

DogEar 是一款 Windows 桌面工具，用于将选定的应用窗口保持在最前。按下全局快捷键即可置顶或取消置顶鼠标指针下的窗口。已置顶的窗口右上角会显示一个小型折角标记，标记会跟随窗口移动，并且不会抢占焦点或阻挡鼠标操作。

## 界面截图

<p>
  <img src="./screenshots/function_001.png" width="127" alt="固定在 VS Code 窗口上的 DogEar 折角标记">
  <br>
  <sub>带有折角标记的已置顶窗口。</sub>
</p>

<table>
  <tr>
    <td align="center" valign="top">
      <a href="./screenshots/app_001.png"><img src="./screenshots/app_001.png" height="360" alt="DogEar 设置页面"></a>
      <br>
      <sub>设置：快捷键、折角颜色与大小、主题、语言、托盘和开机自启。</sub>
    </td>
    <td align="center" valign="top">
      <a href="./screenshots/app_002.png"><img src="./screenshots/app_002.png" height="360" alt="折角颜色选择"></a>
      <br>
      <sub>选择折角颜色，实时预览折角标记与应用强调色。</sub>
    </td>
  </tr>
  <tr>
    <td align="center" valign="top">
      <a href="./screenshots/app_003.png"><img src="./screenshots/app_003.png" height="360" alt="已固定页面"></a>
      <br>
      <sub>已固定窗口的详细信息，以及批量取消置顶或加入自动固定操作。</sub>
    </td>
    <td align="center" valign="top">
      <a href="./screenshots/app_004.png"><img src="./screenshots/app_004.png" height="360" alt="自动固定页面"></a>
      <br>
      <sub>管理在应用启动时及匹配窗口出现时自动置顶的应用。</sub>
    </td>
  </tr>
</table>

## 功能

- 使用可配置的全局快捷键置顶或取消置顶鼠标指针下的窗口。
- 为每个已置顶窗口显示原生折角标记；标记随窗口移动，并跟随目标窗口所在显示器的 DPI 缩放，同时不抢占焦点、不阻挡输入。
- 面板包含三个页面：
  - **设置**：管理快捷键、折角颜色与大小、主题、语言、托盘与开机自启选项。
  - **已固定**：显示每个已置顶窗口的标题、句柄、进程与可执行文件路径，可勾选窗口以取消置顶或加入启动时自动固定。
  - **自动固定**：管理会在应用启动时以及匹配窗口出现时自动置顶的应用，可从已安装应用中选择，也可指定可执行文件路径。
- 可通过滑块或直接输入数值将折角大小调节为 4 到 40；折角颜色支持实时预览，并同步驱动应用主题的强调色；支持浅色、深色与跟随系统主题。
- 界面支持英文、简体中文与跟随系统语言。
- 系统托盘集成、关闭到托盘、开机自启与单实例运行。

## 权限

Windows 的 UIPI 机制会阻止普通权限进程修改由高权限进程创建的窗口的置顶状态。若要置顶以管理员身份运行的窗口（例如任务管理器或管理员终端），请同样以管理员身份启动 DogEar。

## 安装

请从 [Releases](https://github.com/PythiaLaurus/DogEar/releases) 页面下载最新的 Windows x64 安装包。

### SmartScreen 提示

安装包未进行代码签名，因此 Windows SmartScreen 可能会显示“Windows 已保护你的电脑”提示。点击 **更多信息**，然后点击 **仍要运行** 即可继续。

也可以通过以下步骤从源码构建应用。

### 校验下载文件

每个版本都会提供安装包的 SHA-256 校验值。可在 PowerShell 中使用以下命令校验下载的安装包：

```powershell
Get-FileHash <path_to_installer> -Algorithm SHA256
```

## 快速开始

### 环境要求

- Windows 10 或 11
- Flutter SDK（Stable 渠道，Dart 3.11+）
- 安装了“使用 C++ 的桌面开发”工作负载的 Visual Studio 2022
- `just`（打包时还需要 Inno Setup）

### 构建与运行

项目命令位于根目录的 `Justfile` 中（运行 `just --list` 可查看全部命令）：

- `just build` - 清理并构建 Windows 发布版应用，同时打包 MSVC 运行时 DLL
- `just package` - 基于已有构建生成安装包与发布说明
- `just build-package` - 一步完成构建与打包
- `just publish` - 推送标签并发布 GitHub Release（需要 `git` 和 `gh`）
- `just echo-version` - 输出 `apps/dogear/pubspec.yaml` 中的版本号
- `just update-icons` - 将 `visuals/app_icon.svg` 与 `visuals/tray_icon.svg` 渲染为多尺寸 Windows ICO 文件并同步应用图标（需要 VectorCraft CLI 与 Pillow；见 `scripts/generate_icons.py`）

在 `apps/dogear` 中进行日常开发：

```bash
flutter pub get
dart run build_runner build
flutter run -d windows
```

架构与平台契约见 `specs/architecture.md`。
