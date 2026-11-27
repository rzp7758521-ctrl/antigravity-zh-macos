# 反重力一键汉化（macOS）

把已经验证过的 **Antigravity 2.34.0 Hub 中文界面**整理成一个可下载的安装包。首页、设置页和原生菜单已在 Apple Silicon Mac 上实际查看。安装包使用同一份汉化资源。

## 适用范围

| 项目 | 要求 |
| --- | --- |
| 系统 | macOS，Apple Silicon（M 系列） |
| 应用 | Google 官方 `/Applications/Antigravity.app`，Hub 主程序 |
| 版本及构建 | **2.34.0** |
| 原版文件 | 安装器必须通过版本、SHA-256 和 Google 签名检查 |
| 额外运行环境 | 不需要安装 Python、Node.js 或 Homebrew |

**2.35.2、其他版本和 Windows 不适用这个包。** 安装器遇到不匹配会停止。请使用与实际软件版本匹配的补丁；本项目不自动降级客户端。

## 下载与安装

1. 在此仓库的 **Releases** 下载 `Antigravity-ZH-macOS-arm64-2.34.0.zip`。请选择此附件，而不是 GitHub 自动生成的 Source code。
2. 解压，先保存工作并用 **Command+Q** 完全退出 Antigravity。
3. 双击 **`安装中文.command`**，阅读终端内说明，输入 **安装** 并按回车。
4. 安装完成后会打开 Antigravity。检查首页、设置和菜单是否显示中文。

想先检查是否适用，可双击 **`检查版本.command`**。它只检查，不修改应用。

如果 macOS 弹出来源确认、终端权限或管理员授权，请由你本人核对并处理。安装器不会自动更改系统权限，也不会索取 Google 密码。

## 安装会改什么

- 使用版本锁定的二进制差分生成同一份中文 `app.asar`，更新对应的完整性记录。
- 以本地 Ad-hoc 签名替代 Google 原始签名；本地签名不等于 Google 官方签名。
- 保留 Hardened Runtime 和各进程原有的 JIT 等运行权限。为运行本地签名的 Electron 框架，仅主程序及四个 Antigravity 辅助进程增加 `disable-library-validation` 例外。这会降低这些进程对动态库来源的检查。
- 在替换前备份完整的 Google 签名原版，先在临时副本完成补丁及签名校验，再替换应用。替换失败时尝试放回替换前的应用。

用户配置、登录数据、聊天和项目不打进下载包，安装器也不主动改写这些数据。官方更新可能覆盖汉化，需要使用对应新版补丁。

## 恢复英文原版

1. 保存工作并完全退出 Antigravity。
2. 双击 **`恢复英文.command`**，输入 **恢复** 并按回车。
3. 安装器会校验并恢复完整官方应用、Google 签名及原始运行权限。

备份及记录保存在：

```text
~/Library/Application Support/Antigravity Chinese/
```

恢复入口需要本安装器生成的完整备份。请保留该目录和下载包。应用已经更新、备份丢失或文件不匹配时，恢复会停止；此时可从 [Google 官方下载页](https://antigravity.google/download) 重新安装官方客户端。

## 常见情况

| 提示 | 处理方法 |
| --- | --- |
| 当前为 2.35.2 或其他版本 | 获取对应版本的补丁；此包不能直接使用 |
| 请先退出目标 Antigravity | 保存工作后 Command+Q 退出，再运行 |
| 文件校验失败／基线不匹配 | 停止安装，确认客户端及下载附件的版本 |
| Operation not permitted | macOS 可能拦截终端修改应用。由你本人检查「系统设置 → 隐私与安全性 → App 管理」；决定是否允许终端后再重试 |
| 当前用户无法写入应用目录 | 由管理员处理该应用的安装权限；安装器不会自动提权 |
| 已安装同一中文补丁 | 不重复覆盖；现有安装仍保留 |

## 来源与校验

汉化词典及注入引擎来自社区项目 [Antigravity-Chinese-Localization v2.34.0.1](https://github.com/antigravity-cn-community/Antigravity-Chinese-Localization/tree/a8d419f8e7c4917e7875cfd8e78226acaa66e920)。此下载包是独立整理的安装入口，不是 Google 官方发行版。

- 固定社区提交：`a8d419f8e7c4917e7875cfd8e78226acaa66e920`
- 官方原版 `app.asar` SHA-256：`8934adef0622c9271c92eea950a71848764a66f7b10023ccbd82e54b959adb0e`
- 中文 `app.asar` SHA-256：`14c30db6b03eb8c13c86f283c40e0fdc184b9615a128ec94fbd269174da9d4d9`
- 包内文件的 SHA-256：见 `SHA256SUMS.txt`。
- 验证范围：见 [VALIDATION.md](VALIDATION.md)。

下载包只包含安装器、差分补丁及说明，不包含完整的 Google 应用、个人配置或任何账号凭据。安装器完整源码位于 `bin/antigravity-zh.sh`。

## 重新构建

安装者不需要 Python。维护者可用 Python 3 和自己的、匹配哈希的官方原版及已准备的中文资源重新生成差分与 ZIP：

```sh
python3 tools/build_release.py \
  --original /path/to/Original-Antigravity.app \
  --candidate /path/to/app.zh-CN.asar \
  --manifest /path/to/source-manifest.json \
  --output /path/to/Antigravity-ZH-macOS-arm64-2.34.0.zip
```

构建器仅写入仓库内的 payload、校验表和指定 ZIP，不修改已安装的应用。
