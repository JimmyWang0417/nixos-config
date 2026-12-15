# Orion NixOS 配置

这份 flake 描述 Orion-Laptop（HP OMEN 16）的 NixOS 配置：Intel/NVIDIA PRIME offload、btrfs、与 Windows 共用的 ESP、Plasma Wayland，以及供 ToDesk 使用的 Xfce X11。当前开发主机仍运行 Manjaro；仓库验证不会安装或激活 NixOS，也不会修改磁盘、引导或正在使用的桌面。

## 软件来源

- 系统模块、全部 nixpkgs 软件、Home Manager、NUR 构建依赖和开发环境统一使用锁定的 `nixos-unstable`。
- stable 输入只提供已从 unstable 移除的 GTKmm 2 配方。该库仍用全局 unstable 工具链和依赖构建。
- 应用版本跟随 flake 输入。更新桌面软件时运行 `nix flake update nixpkgs-unstable home-manager nur nur-packages`，再执行下方验证。自定义发行包和补丁由 [nur-packages](https://github.com/JimmyWang0417/nur-packages) 维护。
- Lean/Rust 工具链按用户要求使用 [半声明式管理](docs/toolchains.md)：管理器来自 unstable，激活时下载并写入默认 stable，编译器版本由 elan/rustup 管理。
- `system.stateVersion` 与 `home.stateVersion` 保持 `26.05`；它们控制兼容行为，不是升级开关。

[迁移评估与软件版本](docs/unstable-migration.md)记录核对方法、逐项官方依据、改善和仍有差距的包。[配置覆盖清单](inventory/configuration-coverage.json)区分已经声明的偏好、桌面集成、系统组件和使用包默认设置的项目；安装包不等于账号已登录或个人状态全部声明化。

## 配置结构

[模块结构](docs/architecture.md)说明细粒度目录与扩展方式：

- `hosts/orion/`：主机名、PCI 地址、内核选择、挂载 UUID、功能组合。
- `modules/core/`、`hardware/`、`desktop/`、`network/`、`services/`：各系统功能。
- `modules/packages/`：纯软件清单、兼容策略、浏览器与游戏集成。
- `modules/programs/dsh/`：DSH 选项、协调逻辑及 13 组插件，与本机 36 个插件一致。
- `home/jimmy.nix`：用户身份和模块组合。
- `home/modules/apps/`、`editors/`、`shell/`、`desktop/`：各应用、编辑器和桌面配置。
- `home/fcitx5/`、`home/modules/private/`、`lib/`：输入法偏好与运行时私有数据初始化。

主机事实不放进通用包清单；应用配置、安装包和用户状态分别表达。各级入口显式导入文件，新模块也需要加入 Git 才能被 Git flake 看见。

## 桌面与中文输入

默认登录 Plasma Wayland（`plasma`），另提供 Xfce X11（`xfce`）。Plasma 6.8 已退役 X11；需要 ToDesk 控制这台机器时，应在登录界面选择 Xfce。SDDM 欢迎界面仍使用 X11，自动登录进入默认 Plasma 会话。

[Xfce 外观](docs/xfce.md)沿用现有 WhiteSur 浅色、绿色强调色、Tela 图标、WhiteSur 壁纸及上下双面板。主题、面板、壁纸、快捷键分别管理，不覆盖 Plasma 外观。

[中文输入法](docs/input-method.md)使用同一套 fcitx5：KWin 启动 Wayland 输入法，Xfce 使用独立 X11 环境和自启动。旧的全局 GTK/Qt/SDL 强制变量在 Wayland 清理，VS Code 使用上游包装器的原生 Wayland IME 参数。用户词库仅在缺失时从密文恢复，保留后续学习结果。

[用户目录](docs/user-directories.md) 保留 Desktop、Documents、Downloads 等英文路径和
Dolphin 的中文位置标签，系统界面仍用中文；不覆盖个人书签。

## 按需安装

[可选软件模块](modules/optional-apps/README.md) 保留了 Token Monitor 和 Botmux 的配置。两者默认停用。需要时在 [Orion 主机配置](hosts/orion/default.nix) 修改已有列表，例如 `orion.optionalApps = [ "token-monitor" ];`，然后按常规部署。恢复空列表即可停用。

## 编辑器与应用配置

[VS Code](docs/vscode.md)已有的主题、插件偏好和快捷键均已核对迁入，并补齐中文界面、HDL 格式化/编译、C/C++、Rust、中文 LaTeX 及 Java 路径。已启用的扩展优先交给 nixpkgs，其他插件用 `orion-editor-plugins list` 查看。Python 环境和 npm 依赖继续由项目选择。

[Neovim](docs/neovim.md) 保留 Coc、主题与键位，格式化、构建和运行按职责拆分；
系统终端 `EDITOR=nvim`，图形文本默认应用仍是 Kate。
[Ranger](docs/ranger.md) 保留三栏与图标，预览工具仅供自身使用，并限制自动预览的大小和耗时。
[Node/npm](docs/node-xdg.md) 的配置、缓存、全局软件和历史分别进入 XDG 目录，迁移保留现有内容与命令链接。

Konsole、Dolphin、Kate、btop、VLC、OBS、Discord、Heroic 的安全公开偏好各自成模块，只在目标文件缺失时初始化；不复制最近文件、播放历史、账号缓存或私有安装路径。Shell 保留原 Powerlevel10k 配置，`pon` 与 Nix 下载统一使用 Clash mixed 代理 `127.0.0.1:7897`。

[Paseo](docs/packages.md#paseo) 沿用本机的内置守护进程和代理偏好，已有配置、插件、配对信息和项目记录保持原样。运行 `orion-paseo-plugins list` 核对三个插件来源。确认信任后，在桌面版运行时执行 `orion-paseo-plugins install` 补齐缺少的插件。

浏览器扩展按本机启用状态分组。运行 `orion-browser-extensions firefox`、`orion-browser-extensions chrome` 或 `orion-browser-extensions edge` 查看对应浏览器的商店链接，逐项确认安装和权限。

### 桌面应用偏好

切换系统代前退出 CC Switch 和 ChatGPT，避免运行中的应用把旧值写回。

- CC Switch 在 `~/.cc-switch/settings.json` 中启用轻量模式、托盘图标、关闭最小化和静默自启，关闭原生托盘菜单及应用和工具的自动更新检查。首次配置还会初始化中文、应用可见性、Konsole 和技能同步偏好。
- ChatGPT 桌面菜单和 `chatgpt` 命令共用一个包装器。它逐行读取 `~/.config/chatgpt-flags.conf`，
  转发 `--force-prefers-reduced-motion`，并交给 nixpkgs 启动器在 Wayland 会话中添加
  `--ozone-platform=wayland` 和输入法参数。Xfce X11 仍可使用。GPU 加速、CPU 调度、
  Chromium 和独立的 `codex` 命令沿用原设置。

只有内容将发生变化时才在原目录保存权限为 `0600` 的隐藏备份，例如
`.settings.json.orion-*.bak` 或 `.chatgpt-flags.conf.orion-*.bak`。备份可能包含私有数据，请勿提交。
用 `sudo nixos-rebuild switch --flake .#orion` 部署，重新打开应用后生效。
需撤销时先退出应用并运行 `sudo nixos-rebuild switch --rollback`，再从备份取回要撤销的字段。
系统代回滚不会自动还原可写文件，直接覆盖整份备份会丢失备份后的其他修改。

[Claude Cage](docs/claude-cage.md) 使用官方稳定版虚拟机桌面，封装 GTK/WebKit、
QEMU/KVM 与固件路径。代理、客机准备和 Claude 登录由首次启动流程完成；
不自动导入宿主凭据，也不随系统构建下载客机镜像。

[DSH](docs/dsh.md)在本机 Manjaro 的 Web profile 中已安装 36 个插件。Orion 的 Home Manager 激活会为锁定的 DSH 版本协调声明的插件，账号与个人设置由用户目录管理。

## 私有配置

[密文说明](secrets/README.md)列出各归档。私钥留在本机，明文不进入 Git 或 Nix store。

- Home Manager 激活时会初始化 Clash、rclone、JetBrains、CC Switch 和 DSH 的私有配置。
- NetworkManager 系统连接和 WPS 授权文件由 root 运行时服务恢复到实际使用的位置。
- 输入法学习数据单独恢复。既有文件、符号链接和并发产生的新数据均保留。
- 恢复旧许可证不代表它一定适用于新版本；登录和授权仍由应用官方判断。
- anytls 私钥密文保留；包含私人目标的原隧道单元未部署，不会自动建立连接。

## 验证和使用

```sh
bash tests/eval.sh
nix build --impure --no-link --file tests/xfce-assets.nix
nix eval --impure --json --no-update-lock-file --file scripts/software-inventory.nix
```

检查覆盖来源与会话约束、中文输入、词库与归档安全、flake 和完整系统 derivation；资源检查实际构建并核对主题、光标、图标及壁纸。求值与资源检查不替代完整系统构建和真实硬件登录测试。

在目标 NixOS 上备好三组 age 私钥并确认硬件文件后，再执行 `nixos-rebuild`。 [密钥与恢复](secrets/README.md) · [引导](docs/bootstrap.md)

继续阅读：[GRUB](docs/boot.md)、[字体](docs/fonts.md)、[软件与 NUR](docs/packages.md)。`inventory/` 中原始 Manjaro 扫描资料作为迁移历史保留，判断当前状态应以模块、最新版本审计和配置覆盖清单为准。

[Nix 存储维护](docs/nix-storage.md)按实际文件系统容量生成空间阈值，保留每周 30 天历史代清理，并定期对 store 去重。

[开发与维护工具](docs/development-tools.md)包含 nh、项目环境与命令索引；
[提交检查与 CI](docs/development-workflow.md)提供统一格式和静态检查。
[用户数据备份](docs/candidates/backups.md)保留为候选方案，尚未启用。

[已实施的桌面精简](docs/desktop-maintenance.md)与
[进一步精简候选](docs/candidates/system-cleanup.md)分别记录当前行为和待确认的替换项。

[Ark](docs/ark.md)为旧中文 ZIP 提供局部编码回退，并明确配置归档后端；
Flatpak、Flathub 注册与 Discover 软件商店已关闭，保留固件更新服务。
