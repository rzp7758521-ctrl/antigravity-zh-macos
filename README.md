# 反重力 Antigravity 2.35.2 中文汉化包（macOS M 系列）

此包为 **Google Antigravity App / Hub 2.35.2** 制作中文界面补丁，带版本检查、完整原版备份及恢复入口。

## 先选对版本

| 当前反重力版本 | 下载入口 |
| --- | --- |
| **2.35.2，M 系列 Mac** | [2.35.2 发布页](https://github.com/rzp7758521-ctrl/antigravity-zh-macos/releases/tag/v2.35.2) |
| 2.34.0，M 系列 Mac | [2.34.0 发布页](https://github.com/rzp7758521-ctrl/antigravity-zh-macos/releases/tag/v2.34.0) |

本 ZIP 只安装到 **2.35.2**。其他版本、Intel Mac、Windows 及独立 Antigravity IDE 不适用。安装器会核对应用版本、构建号、官方原版哈希及 Google 签名，遇到不匹配即停止。

## 下载与使用

1. 在 2.35.2 发布页的附件中下载 **`Antigravity-ZH-macOS-arm64-2.35.2.zip`**，然后解压。
2. 保存工作，按 **Command+Q** 完全退出反重力。
3. 双击 **`安装中文.command`**，阅读改动说明，输入 **安装** 并按回车。
4. 安装完成后会打开反重力，检查首页、设置页和原生菜单。

请下载上述 ZIP 附件；GitHub 自动生成的 Source code 是源码快照。要先检查是否适用，可以双击 **`检查版本.command`**，它只读取版本和校验信息。

| 要求 | 说明 |
| --- | --- |
| 电脑 | Apple Silicon，M 系列 Mac |
| 系统 | macOS 13 或更新版本 |
| 应用路径 | `/Applications/Antigravity.app` |
| 应用及构建版本 | **2.35.2**，匹配本包所用官方原版 |
| 额外运行环境 | 无需安装 Python、Node.js、Homebrew |

如果系统要求确认来源、终端权限或管理员授权，请由你本人核对并处理。安装器不自动改变系统权限，也不索取 Google 密码。

## 实际改动

- 从官方原版通过版本锁定的差分补丁生成中文 `app.asar`，校验输出哈希，并更新应用完整性记录。
- 用本地 Ad-hoc 签名替代 Google 原签名。本地签名不等于 Google 官方签名。
- 保留 Hardened Runtime 和原有 JIT 等运行权限；仅为主程序与四个 Antigravity 辅助进程增加 `disable-library-validation` 例外，以运行本地签名的 Electron 框架。这会降低这些进程对动态库来源的检查。
- 替换前备份完整官方应用，在临时副本完成补丁与签名校验，再替换。替换失败时尝试放回替换前的应用。

下载包只含差分补丁、安装器源码与说明。个人账号、聊天、配置和项目不包含在包内，安装器也不主动改写这些数据。官方客户端更新可能覆盖汉化，应使用与更新后版本对应的补丁。

## 恢复英文原版

1. 保存工作，并完全退出反重力。
2. 双击 **`恢复英文.command`**，输入 **恢复** 并按回车。
3. 安装器核对备份后，恢复完整官方应用、Google 签名和原始运行权限。

备份及记录保存在：

```text
~/Library/Application Support/Antigravity Chinese/
```

请保留备份目录和此下载包。恢复需要本安装器建立的完整原版备份，且当前版本匹配；应用已更新、备份丢失或文件被其他方式修改时会停止。必要时可从 [Google 官方下载页](https://antigravity.google/download) 重新安装官方原版。

## 常见提示

| 提示 | 处理方法 |
| --- | --- |
| 版本不匹配 | 检查“关于”里的实际版本，获取对应补丁 |
| 文件校验失败／基线不匹配 | 停止安装，确认下载包和原版客户端来源 |
| 请先退出目标 Antigravity | 保存工作，Command+Q 退出后再运行 |
| Operation not permitted | 由你本人检查「系统设置 → 隐私与安全性 → App 管理」中终端的权限，再决定是否重试 |
| 当前用户无法写入应用目录 | 由管理员处理该应用的安装权限；安装器不自动提权 |
| 已安装同一中文补丁 | 无需重复安装 |

## 来源与验证

汉化引擎和词典来自社区 [Antigravity-Chinese-Localization v2.35.2](https://github.com/antigravity-cn-community/Antigravity-Chinese-Localization/tree/34805a806e8aa368037d0428a735616e21947d13)。固定提交为 `34805a806e8aa368037d0428a735616e21947d13`。此包由独立安装器重新构建，不是 Google 官方发行版。

原版基线从 [Google 官方历史版本页](https://antigravity.google/releases) 的 2.35.2 Apple Silicon 下载项获取，并检查 Google 签名。

具体校验值见 `payload/manifest.plist` 和 `SHA256SUMS.txt`；验证范围与未覆盖场景见 [VALIDATION.md](VALIDATION.md)。完整安装器源码位于 `bin/antigravity-zh.sh`。

## 维护者重新构建

安装者不需要 Python。维护者可使用 Python 3、自己的匹配官方原版和预先准备的中文资源重新生成差分及 ZIP：

```sh
python3 tools/build_release.py \
  --original /path/to/Original-Antigravity.app \
  --candidate /path/to/app.zh-CN.asar \
  --manifest /path/to/source-manifest.json \
  --output /path/to/Antigravity-ZH-macOS-arm64-2.35.2.zip
```

构建工具只写入仓库的 payload、校验表和指定 ZIP，不修改已安装的应用。
