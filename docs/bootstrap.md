# 引导

## 作用

`bootstrap/install.sh` 在已经装好的 NixOS 上、flake 还不能用的时候运行。它启用 `nix-command` 和 `flakes`，并将中科大、清华、官方和 `jimmywang0417` 的 Cachix 地址写进本次命令的 `NIX_CONFIG`，一并传给 `nixos-rebuild`。两个缓存公钥通过 `extra-trusted-public-keys` 追加。执行 `nixos-rebuild switch --flake <仓库>#orion` 后，系统模块会把同一组缓存地址和公钥写进 daemon 配置。

flake 输入继续使用锁定的 GitHub 修订。公开 NUR 已收录 `jimmywang0417`。缓存当前按 NUR 仓库自己的 stable 输入发布，Orion 使用 unstable，只有 store 路径一致的构建才能命中。 [NUR 软件包](https://nur.nix-community.org/repos/jimmywang0417/) · [公开缓存](https://app.cachix.org/cache/jimmywang0417)

首次求值 `nur.repos.jimmywang0417` 时，NUR 的 GitHub ZIP 下载在已测的 Nix 版本上会遇到 `docs/接口.md` 的文件名解码错误。同一版本的 tar.gz 通过了索引哈希核对。Orion 现有自有软件包通过独立的 `github:` flake 输入正常求值。 [NUR 下载实现](https://github.com/nix-community/NUR/blob/408aff0fe020da2df06d4195c5db82b950126dc2/lib/repoSource.nix#L31-L37)

## 开关和默认值

目标固定是 `orion`。不带参数时，只有 `/etc/hostname` 为 `Orion-Laptop` 才切换。其他主机名在写好 nix.conf 后停住，并打印本来要执行的命令。`--force` 让其他主机名也切换。

## 相关文件

- `bootstrap/install.sh`
- `flake.nix` 的 `nixosConfigurations.orion`
- `hosts/orion/hardware-configuration.nix`
- `modules/core/nix-settings.nix` 在切换成功后把 `experimental-features` 写进系统配置，并给出与 `flake.nix` 的 `nixConfig` 相同的 substituters
- `modules/core/nix-download.nix` 在 `orion.nix.chinaMirrors.enable` 打开时把这份 substituters 写进 `nix.settings`
- GRUB 主题来自 flake 输入 `nur-packages` 的 `grub-theme-dedsec`。主题包和每日更新在 nur-packages，nixos-config 只引用。说明在 `docs/boot.md`。

## 依赖

PATH 上要有 `nixos-rebuild`。脚本不分区，也不安装 NixOS。普通用户运行；sudo 只用于写入 `/etc/nix/nix.conf` 和 `nixos-rebuild`。

## 未办或不迁

不把 `/etc/nixos/hardware-configuration.nix` 拷进仓库。当前硬件文件是主机 `orion`（Orion-Laptop）的；再加一台机器是新的主机文件，不要写进 `hosts/orion`。
