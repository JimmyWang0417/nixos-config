# 百度网盘官方桌面客户端

`packages/baidunetdisk/default.nix` 从 `nur.repos.freegoxing.baidunetdisk` 取得版本及已校验的官方 DEB，随 `nur` 输入更新。Plasma Wayland 通过 `with-ozone.nix` 传递窗口及输入法参数，Xfce X11 不添加这些参数。

社区包的 FHS 封装会另外导入旧版 nixpkgs。Orion 只取它的安装包，使用全局 unstable 库构建 FHS 环境。GTKmm 2 已从 unstable 移除，因此复用 flake 中 stable 输入的配方文本，通过全局 `pkgs.callPackage` 提供编译器、GTK2、glibmm、cairomm 和 pangomm。运行闭包不混入 stable 构建产物。

这层兼容不能直接删掉：官方 `.deb` 声明依赖 `libgtkmm-2.4-1v5`，其
`libbrowserengine.so` 的 ELF NEEDED 项确实包含 GTKmm、GDKmm 和 GTK2。
换用 GTKmm 3 的文件名不能解决 ABI 差异。它是该闭源应用所需的私有兼容层，
不代表百度已经更新这部分旧引擎；系统已有的 GTK2 弃用提示继续保留。

FHS 环境明确包含 GTK3 的托盘库与当前 fcitx5 GTK 输入模块。启动器继续使用
百度官方 desktop 文件也采用的 `--no-sandbox`，并原样转发参数。FHS 提供文件系统
兼容环境，不据此声称 Chromium 自身的沙箱已启用。

工厂的 `unwrapped`、`compatGtkmm`、`runtimeLibraries`、`officialDownloadApi`
和 `sourcePolicy` passthru 用于审计与只读检查。验证应包含全部官方 ELF 的库解析、
FHS 库目录、托盘与输入模块，以及运行时闭包是否再次引入旧包集合。构建和 ELF
检查不会登录账号、启动 GUI 或读写网盘数据；实际传输、托盘菜单与中文输入仍需
在安装后的 Plasma/Xfce 会话中验证。

早期迁移时已构建完整 FHS 包与 GTKmm（含其上游检查），并用固定的 Nix glibc loader
只读解析 18 个客户端运行 ELF、3 个 fcitx GTK 模块和 GTK3 托盘库，均通过。
386 个运行闭包路径中只出现当前 glibc 2.44、GCC 16 运行库，没有旧 nixpkgs
源码树。随官方包保留的 `node_gyp_bins/python3` 是 Python 3.6 构建工具残留，
不作为客户端入口运行，也没有为它引入旧 Python 运行环境。

源码依据：[GTKmm 官方项目](https://gtkmm.org/)、
[GNOME GTKmm 2.24 源码目录](https://download.gnome.org/sources/gtkmm/2.24/)、
[锁定 nixpkgs 中的 GTKmm2 移除记录](https://github.com/NixOS/nixpkgs/blob/2786a2a72088ecf32aea5b3ec52099e6a7cff78f/pkgs/top-level/aliases.nix#L1200)。
