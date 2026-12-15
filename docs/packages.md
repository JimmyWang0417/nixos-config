# 软件包

## 作用

`modules/packages.nix` 是兼容入口，实际组合由 `modules/packages/default.nix` 加载。全局 `pkgs` 已统一来自 `nixpkgs-unstable` 输入锁定的 `nixos-unstable`，包括系统服务、桌面、驱动、字体、Home Manager 和开发工具。`orion.packages.unstable` 保留原有扩展接口，列表里的应用也使用同一个 `pkgs`；不再为个别应用重新 import 一套包。stable 输入仅提供 GTKmm 2 的配方文本，构建仍使用全局 unstable 依赖。完整版本核对和剩余上游差距见 [迁移评估](unstable-migration.md)，目录边界与增加应用的方法见 [配置结构](architecture.md)。

## 模块边界

软件清单是纯数据，放在 `modules/packages/catalog/`：`core.nix` 管基础命令，`development.nix` 管编辑器、编译器和语言工具，`desktop-apps.nix` 管桌面与 NUR 应用，`storage.nix` 管文件系统和数据库工具，`hardware.nix` 管硬件诊断，`media.nix` 管播放器与编解码，`desktop-tools.nix` 管桌面辅助工具。`catalog.nix` 按明确的组顺序组合这些列表，再追加公共接口 `orion.packages.unstable`。增加软件时修改所属清单，不把服务、用户配置或激活脚本混进列表。

应用行为独立于清单：`browsers.nix` 配置 Firefox 更新策略和 Chromium/Edge 的 Plasma native messaging；`gaming.nix` 启用原有 Steam 集成；`with-ozone.nix` 统一封装现有的 Wayland 参数。`options.nix` 保留原有 `orion.packages.unstable` 类型和默认值；`policy.nix` 集中现有 unfree、钉钉及 GTK2 兼容例外。它们沿用同一套全局 unstable 包，重组不改变软件来源或版本。

DSH 结构、扩展与激活行为见 [DSH 文档](dsh.md)。DSH 独立在 `modules/programs/dsh/`，`modules/dsh.nix` 保留兼容入口。`plugins/default.nix` 按明确顺序组合 core、context、workbench、interaction、models、behavior、connectors、chat、reading、bibliography、writing、learning、slides 共十三组；36 个插件与本机 Web profile 一致。`options.nix` 保留公共接口 `orion.packages.dshPlugins`，`runtime.nix` 负责断言和 Home Manager 激活，`reconcile-plugins.py` 单独负责现有依赖与清单的协调，不在 Nix 表达式内嵌 Python。

DSH 的声明包括插件安装及新 Web profile 默认关闭 QQ bot 的偏好。账号、provider 私有配置和令牌由 DSH 在运行时管理。

DSH 社区插件由 `dsh plugin --profile web add` 安装，名称来自[插件分组](../modules/programs/dsh/plugins/default.nix)。官方内置功能随应用更新。

## Typora

`modules/packages/catalog/desktop-apps.nix` 从 `inputs.nur-packages.packages.${pkgs.stdenv.hostPlatform.system}` 取得 `nurPkgs`，系统包列表显式加入 `nurPkgs.typora`，避免与 nixpkgs 官方的同名 `pkgs.typora` 混淆。自有输入修订由 `flake.lock` 锁定。

该包沿用 AUR `typora-free-with-plugin` 的免费测试版与插件组合。插件由 NUR 自动更新。对外命令是 `typora`，Markdown 的默认程序仍为 Kate。

插件的可写设置放在 `$HOME/.config/typora_plugin/settings.user.toml`，首次启动仅在缺失时创建，不把插件目录或 Nix store 改成可写。已有用户设置不覆盖；此版本插件固定使用 HOME 下的路径，不读取 `XDG_CONFIG_HOME`。详细安装、源码替换、配置迁移、插件更新与故障处理见 [nur-packages 的 Typora 文档](https://github.com/JimmyWang0417/nur-packages/blob/main/docs/typora.md)。

Typora 包、插件更新和包级构建检查由 nur-packages 的 GitHub Actions 维护；nixos-config 通过更新该输入修订接收更新，不另建一份 AUR 打包或插件更新脚本。

## Paseo

`paseo`、`paseo-desktop`、`cursor-cli` 和 `antigravity-cli` 跟随 `nixpkgs-unstable`。Home Manager 只在文件缺失时初始化 `~/.paseo/config.json` 和 `~/.config/Paseo/desktop-settings.json`。桌面版管理内置守护进程，退出应用时停止。沿用本机的回环监听、Paseo 中继、合并后自动归档、通知声音和 `cursor-agent acp` 设置。

[本机插件清单](../home/assets/apps/paseo-plugins.json) 记录 DeepSeek Harness、Token Tally 和飞书 Seance 的注册源。三者在本机均启用。运行 `orion-paseo-plugins list` 查看来源。插件拥有本机执行权限，确认信任后启动 Paseo 桌面版，执行 `orion-paseo-plugins install`。命令只对本机守护进程补装缺失项，保留已有来源和停用状态。飞书凭据、群聊标识、配对密钥、会话数据库、插件数据和安装目录留在本机。

## 编辑器和其他插件

[编辑器扩展](vscode.md) 优先从 nixpkgs 安装。运行 `orion-browser-extensions` 并传入 `firefox`、`chrome` 或 `edge` 可查看相应的官方扩展商店链接。浏览器负责确认权限和 KeePassXC 配对。OpenCode 首次配置只初始化命令行偏好和本机使用的 Antigravity 插件，不复制账号或服务端配置。

## 按需安装

Token Monitor 和 Botmux 都保留在[可选软件模块](../modules/optional-apps/README.md)，默认不安装。Token Monitor 只引用 NUR 打包的上游原版。

## 开关和默认值

`orion.packages.unstable` 的类型是包列表，默认包含 `deepseek-harness`（命令 `dsh`）、`claude-code`、`codex`、`android-studio` 和 `openlogi`。所有条目直接来自全局 unstable `pkgs`，沿用系统的 `allowUnfree`，与用户服务引用一致。版本由 `flake.lock` 决定。`orion.packages.dshPlugins` 的类型是字符串列表，默认 `[]`。Orion 使用上面的插件分组。

## 相关文件

- `flake.nix` 的输入 `nixpkgs-unstable` 跟踪 `nixos-unstable`，修订由 `flake.lock` 锁定
- `nur-packages` 提供 Typora、Qoder CN、Trae CN、CC Switch、DevEco 和主题包。WorkBuddy 来自 `nur.repos.MCSeekeri.workbuddy`。Orion 设置 `enableLinuxQuickPanelByDefault = false`，CC Switch 的托盘快捷面板默认关闭。
- `modules/packages.nix`：兼容入口
- `modules/packages/default.nix`、`catalog.nix`、`catalog/`：模块与软件组组合
- `modules/packages/options.nix`、`policy.nix`、`browsers.nix`、`gaming.nix`、`with-ozone.nix`：公共接口、兼容策略和应用行为
- `modules/programs/dsh/`、`modules/dsh.nix`：DSH 插件分组、兼容接口与运行时安装
- `home/modules/apps/cc-switch.nix` 在加密数据库恢复后初始化缺失的界面设置，包括中文、静默启动和可见应用。
- `hosts/orion/default.nix`

## 未办或不迁

不装 `billion-context`（压缩整段上下文）。不装 `dsh-codex-effort-slider`、`dsh-whale-widget`、`dsh-pet`、`dsh-plugin-wallpaper-engine`、`dsh-meme`、`dsh-dream-skin`（观赏、桌宠、壁纸或皮肤）。不装 `dsh-usage-stats` 和 `dsh-balance-monitor`（和 `dsh-cost-meter` 抢同一费用位）。不装 `dsh-mnemon`、`dsh-remember`、`dsh-session-memory`、`dsh-context-memory`（和已装记忆插件抢同一段召回）。不装 `dsh-memory`、`dsh-scratchpad`、`dsh-latex-guard`、`dsh-plugin-academic-writing`。不装 `dsh-image-gen`、`dsh-one-click-polish`、`dsh-prompt-enhancer`、`dsh-reference-checker`、`dsh-course-assistant`、`dsh-computer-use`、`dsh-windows-mcp`、`@copylee/dsh-academic`（没有 engines 或 dsh peer，盖不住 0.2.2-rc.3）。不装 `dsh-zotero`（要 0.2.2-rc.4）和 `dsh-zotero-local`（和 `dsh-plugin-zotero` 抢同一个库）。不装 `dsh-qq` 和没有 bundle 的 `dsh-qqbot`。不装发布版只标明 0.2.0-rc.2 的 `@tencent-connect/dsh-qqbot`，以及会和 QQ bot 抢通道的 `@michengai/dsh-im-connect`。不装 `github:Faide-cyber/dsh-workbuddy`、没有 bundle 的 npm `dsh-workbuddy`、`dsh-zcode`。不装 `dsh-mem0`（`dsh-memory-palace` 更好：本地 Markdown 能直接改，不用 Mem0 账号或 Qdrant，两份每轮召回会抢同一段上下文）。不装 `@aixineiar/dsh-side-chat`（和 `dsh-btw` 做同一件侧问，只是三种模式会裁掉工具，不另装）。不装 `@ahggg/dsh-side-chat`（`dsh-llm` peer 钉在 0.2.1-rc.2，盖不住 0.2.2-rc.3）。不装 Windows 专用的 `dsh-desktop-sidecar`、`dsh-computer-use-win`、`dsh-latex-studio`。NUR 上的 `nur.repos.ryan4yin.dsh` 是另一套 npm 封装，没有改用它。
