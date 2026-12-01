# 2.35.2 验证记录

目标：macOS Apple Silicon、Google Antigravity Hub 2.35.2。

## 2026-11-30 验证结果

测试使用工作目录内的独立副本。没有替换这台 Mac 的 `/Applications/Antigravity.app`，该应用仍为原先的 2.34.0，资源哈希保持不变。

| 检查 | 结果 |
| --- | --- |
| 官方历史版本 DMG | 镜像校验通过；应用及构建为 2.35.2，架构 arm64 |
| 官方原版代码签名 | 深度严格校验通过；Google TeamIdentifier 为 EQHXZ8M8AV |
| 构建的中文归档 | 全部 1167 个文件条目内部哈希校验通过；27 个变动文件均为 dist 下的 JavaScript，语法检查通过 |
| 汉化注入 | 238 条注入日志，无未命中或跳过记录 |
| macOS 自带 bspatch 还原差分 | 结果与准备的中文 app.asar SHA-256 完全一致 |
| ZIP 文件、校验表及可执行权限 | 通过；macOS ditto 解压后安装器可以执行 |
| 取消安装 | 正常退出；应用未修改，未创建安装备份 |
| 从 ZIP 解压后的隔离副本安装 | 通过；生成完整官方备份，中文资源哈希匹配，本地签名深度严格校验通过 |
| 重复安装 | 正确识别已安装的同一补丁，不重复覆盖 |
| 主程序及四个辅助进程 | 原有 entitlements 全部保留，动态库校验例外按预期设置；Hardened Runtime 保留 |
| 恢复英文官方版 | 通过；Google 签名有效，app.asar、Info.plist、主程序和资源签名文件与官方原版哈希一致 |
| 对 2.34.0 使用本包 | 安装前停止 |
| 损坏的补丁或被修改的客户端 | 安装前停止 |
| 社区 Ticket-58 保护测试 | AI 聊天正文、Markdown 和行内代码隔离测试通过 |
| 社区 Ticket-59 翻译测试 | 错误卡片与组合句的 20 项断言全部通过 |

原版 app.asar SHA-256：

```text
e057115571cf5085406d20f2427a5afac272b712ec84332c7157da0113d4b2d0
```

中文 app.asar SHA-256：

```text
0dec816198f92ec71238f564e8d5897b5932c400ba1e52dfcaf40d368ebf45fb
```

Google 官方 DMG SHA-256：

```text
33b2123f12dee526b2d2d6bd7fe622ff328e697f51ece8c606ccdffe1aadd038
```

官方 DMG 下载地址来自 Google 历史版本页的 2.35.2 / execution_id 4585983447007232 / darwin-arm 项。

## 未覆盖的场景

没有启动 2.35.2 登录现有账号进行首页或设置页的实际界面验收；尚未在另一台真实 Mac 上安装。首次下载后的 Gatekeeper 交互、不同系统权限状态、替换期间断电或被强制终止也没有覆盖。

此包只支持上述官方基线，不代表其他版本、其他架构或任何修改版客户端均可使用。
