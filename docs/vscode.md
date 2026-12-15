# VS Code

## 作用

`home/editors.nix` 组合各编辑器模块。VS Code 主程序由 Home Manager 的 `programs.vscode` 安装。设置与快捷键在 `vscode.nix`，扩展来源和恢复命令在 `plugins.nix`，JetBrains 偏好在 `jetbrains.nix`。

2026-11-22 对照本机实际文件：原有 26 个 settings 顶层键全部已经迁入，两个快捷键与本机相同；本机 snippets 目录为空，也没有额外 VS Code profiles。迁移没有复制认证数据、扩展缓存或机器标识。

设置文件由 `programs.vscode.profiles.default.userSettings` 读取 `home/vscode/settings.json`，再合并 JDK 的 Nix 路径和 LaTeX 构建方案；快捷键由 `keybindings` 引用 `home/vscode/keybindings.json`。Ayu Light、Catppuccin Latte 图标、自动保存、Markdown 预览、终端字号、Git 行为与原来的快捷键保留。`verilog.ctags.path` 从本机 `/usr/bin/ctags` 改为 `ctags`，通过 Nix profile 找到 `universal-ctags`；`update.mode = "none"` 由 Nix 管理程序更新。

本机 `~/.vscode/argv.json` 的 `locale = "zh-cn"` 此前遗漏，现由 `programs.vscode.argvSettings.locale` 声明，中文语言包仍在扩展列表里。没有复制 `crash-reporter-id`。

2026-12-02 同步了本机新增的 clangd 扩展，并沿用 `"clangd.enable": false`。

## 开关和默认值

`programs.vscode.enable = true`。`programs.vscode.package = pkgs.vscode`。扩展列表没有单独开关。`mutableExtensionsDir` 保持模块默认：只声明 default profile 时为 true，Nix 链接已映射的扩展。

## Verilog 检查与格式化

本机配置使用 Icarus Verilog 检查，但旧的软件清单漏装了命令 `iverilog`，现在由 VS Code 模块安装 `pkgs.iverilog`。原来的默认格式化扩展 `ericsonj.verilogformat` 不在锁定 nixpkgs 的扩展集中，其外部 `verilog-format-git` 已由用户卸载，不重新装回。

Verilog 和 SystemVerilog 改由已有的 `mshr-h.veriloghdl` 扩展调用 `pkgs.verible` 的 `verible-verilog-format`，使用该扩展实际声明的 `verilog.formatting.verilogHDL.formatter`、`verilog.formatting.systemVerilog.formatter` 和 `verilog.formatting.veribleVerilogFormatter.path`。没有设置自动格式化保存，保留手动格式化的使用方式。

## 语言工具链

扩展与编译工具分别核对，不能把安装扩展当作已有编译器。VS Code 模块提供 GCC、前述 Icarus Verilog 和 Verible；Cargo、rustc、rustfmt 改由独立的 rustup 模块在激活时初始化 stable 工具链，见 [工具链管理](toolchains.md)。Java 使用系统已有的 JDK，并按 Oracle Java 扩展的真实选项 `jdk.jdkhome` 指向 `pkgs.jdk.home`。

LaTeX Workshop 使用`texliveSmall.withPackages` 在小型方案上增加 `latexmk`、`xetex`、`ctex`、`xecjk`、`biblatex`、`biber`、`fandol`。Fandol 为 `ctexart` 提供默认中文字体；没有安装 `scheme-full`，也不使用已弃用的 `texlive.combine`。默认构建方案是 `latexmk (XeLaTeX)`，另保留 `latexmk (pdfLaTeX)`，命令指向这份 TeX 包的绝对路径。项目自己的 `.latexmkrc` 仍由 latexmk 读取。

锁定 nixpkgs 的扩展打包已经把 Tinymist 的 `tinymist.serverPath` 和 Rust Analyzer 的 `rust-analyzer.server.path` 指向各自的 Nix 服务程序，无需再声明一份下载器。Python 解释器和 ESLint/npm 依赖保持项目选择，不把本机某个项目环境写成所有项目的默认解释器，也不全局安装 npm 项目依赖。

## 相关文件

- `home/modules/editors/vscode.nix`
- `home/vscode/settings.json`
- `home/vscode/keybindings.json`
- `home/modules/editors/neovim.nix` 与 `ranger.nix` 分别管理另外两个编辑器
- `modules/packages.nix` 不再列入 `vscode`

## 扩展恢复

[清单](../home/modules/editors/plugins.json) 分别记录启用和停用的扩展。此次核对的 45 个启用的 VS Code 扩展中，30 个由 nixpkgs 管理，另有 15 个交给官方商城。以后 flake 更新带来新包时，重算清单会自动优先选择 nixpkgs。13 条停用记录不参与安装，也不会强制修改已有用户数据库。

`orion-editor-plugins list` 显示当前分类。关闭目标 IDE 后按需选择一个命令。

| 程序 | 恢复命令 |
| --- | --- |
| VS Code | `orion-editor-plugins vscode` |
| Cursor | `orion-editor-plugins cursor` |
| IntelliJ IDEA | `orion-editor-plugins idea` |
| PyCharm | `orion-editor-plugins pycharm` |

VS Code 和 Cursor 只补装缺失项。JetBrains 使用 IDE 自带的 `installPlugins`。新配置会初始化中文、浅色主题、VS Code 键位和各自的字体偏好，已有文件保持原样。Antigravity Hub 自带 swarm，无需另装。
