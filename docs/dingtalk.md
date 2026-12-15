# 钉钉官方 Linux 客户端

Orion 直接安装 `pkgs.nur.repos.yakkhini.dingtalk`，版本与官方 amd64 DEB 的校验值由 `nur` 输入管理。更新时核对[官方下载页](https://www.dingtalk.com/download)与 NUR 的差异。NUR 的发布进度可能落后于厂商。

## 桌面兼容

继续复用 NUR 原有的桌面入口、Qt 包装、Fcitx 检测与输入法环境。主程序使用
`QT_QPA_PLATFORM=xcb`，在 Plasma Wayland 中走 XWayland；不强行改成原生 Wayland。
会议屏幕共享继续加载同一 unstable 包集构建的
[Wayland 共享桥接](https://github.com/lzl200110/dingtalk-wayland-screenshare)，
通过 libportal 和 PipeWire 请求画面。该桥接上游只报告了 Hyprland 测试结果，
所以构建通过不能替代本机 Plasma 下的会议验证。

本次不更换官方客户端、不改托盘实现、不登录账号或迁移聊天数据。中文输入、托盘、
通知、音视频与屏幕选择器仍需在部署后的真实会话中逐项确认。

## 仍然存在的 OpenSSL 问题

直接检查新官方 DEB，`libssl.so.1.1` 与 `libcrypto.so.1.1` 内仍有
`OpenSSL 1.1.1g 21 Apr 2020` 版本字符串。旧版也携带这两份库；问题来自官方
二进制负载，不是 FHS 环境额外引入的旧 Nix OpenSSL 包。

保留上游的 `knownVulnerabilities`。仅当警告列表与已审查的 OpenSSL 1.1 停止维护公告完全一致时，才把当前 flake 锁定的钉钉完整包名加入 `permittedInsecurePackages`。警告有变时需要重新核对。测试另行检查实际捆绑的库和程序依赖。

## 早期迁移验证

新客户端与共享桥接已实际构建通过。静态检查确认二进制包装仍设置 xcb、清除
`WAYLAND_DISPLAY` 并加载共享桥接；内部启动脚本保留 Fcitx 检测且通过 shell
语法检查。主库 `dingtalk_dll.so` 与 `doctor` 仍显式需要 OpenSSL 1.1 的 SONAME，
所以不能通过删除元数据警告来宣称问题已解决。`doctor` 没有 GTK/GDK 未解析符号，
继续移除其无实际用途的 GTK2 依赖。验证未启动厂商程序或访问账号数据。
