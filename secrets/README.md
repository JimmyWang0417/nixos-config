每个 `secrets/*.sops` 是一个独立加密的 tar 归档。`.sops.yaml` 只记录公开接收者。SOPS 对每个归档要求三个密钥组各提供一份。私钥总数是归档数加三，每个归档一把专属钥，另有个人、主机和恢复钥。

## 私钥和开机

- 专属钥按文件名存放在 `~/.config/sops/age/orion/files/<名字>.age`。
- 个人钥在 `~/.config/sops/age/orion/personal.age`。
- 主机钥由 sops-nix 在首次激活且文件缺失时生成，保存在 `/var/lib/sops-nix/orion-host.age`，供后续开机使用。
- 恢复钥可以替代主机钥，仍要与个人钥及对应的专属钥一起使用。把恢复钥与个人钥和专属钥的备份分开保管。整盘重装前，确认两份备份均能读取。

启动阶段一次性解密到内存中的 `/run/secrets/<名字>`，权限为 0400，属主为 `jimmywang0417`。Home Manager 初始化缺失的应用凭据，应用启动时直接读取自己的配置。切换系统代次或重启时，sops-nix 会重新生成运行时明文。

| secret 名 | 运行时路径 | 内容种类 |
| --- | --- | --- |
| fcitx5-pinyin | /run/secrets/fcitx5-pinyin | 拼音 user.dict 与 user.history |
| clash-verge | /run/secrets/clash-verge | 订阅 profile、profiles.yaml、clash-verge.yaml、.encryption_key |
| anytls-ssh-key | /run/secrets/anytls-ssh-key | 一份 anytls 用的 ed25519 私钥 |
| rclone-webdav | /run/secrets/rclone-webdav | 整份 rclone.conf。里面只有一个名为 webdav 的 remote，没有拆开 |
| jetbrains-licenses | /run/secrets/jetbrains-licenses | JetBrains 的 *.key 和 plugin_*.license |
| wps-license | /run/secrets/wps-license | WPS license2.dat |
| botmux-bots | /run/secrets/botmux-bots | bots.json |
| nm-connections | /run/secrets/nm-connections | NetworkManager 系统连接 |
| cc-switch | /run/secrets/cc-switch | CC Switch 的 cc-switch.db |
| dsh-credentials | /run/secrets/dsh-credentials | DSH 的 DeepSeek API Key |
| token-monitor-credentials | /run/secrets/token-monitor-credentials | Token Monitor 的 DeepSeek API Key 槽位 |

不入库：alder、crm、udf-http-range-proxy、keepassxc-unlock、verilog-format、xjtu-course-genius、xjtutoolbox、botmux 程序本身、animeko、EasyConnect、华为云会议、Anaconda、Grok Bot、Typora、Win10 字体。v2rayN 的 guiConfigs 也没有打进密文。

## 运行时恢复

`modules/core/secrets.nix` 自动加载 `secrets/*.sops`。`home/modules/private/` 在用户服务重载前
恢复 Clash、rclone、JetBrains、botmux、CC Switch、DSH 和 Token Monitor。公开偏好初始化排在恢复之后。
`home/fcitx5/` 单独恢复学习词库。root 服务 `orion-private-configs` 在
NetworkManager 启动前恢复系统连接，并把 WPS 的 `license2.dat` 放到实际的
`/opt/kingsoft/.auth`。secret 使用 systemd 解密时，恢复逻辑会等待对应单元。

共享恢复程序位于 `lib/restore-private-archive.py`：先校验整个归档，拒绝越界路径、
链接和特殊文件，使用私有临时文件和原子的不覆盖发布。原有文件、权限、数据库
WAL 和 Clash 配套密钥状态均保留；缺少解密结果时报告并跳过。
这些脚本不会在求值或构建时读取私有文件。

JetBrains 归档保留原产品版本目录，并不保证旧授权适用于新 IDE；WPS 授权也应由
客户端确认。anytls 私钥归档仅保留，未声明包含私人目标的隧道单元。

## 新增归档或重装

在仓库根目录运行 `nix shell --inputs-from . nixpkgs-unstable#age nixpkgs-unstable#sops` 获取工具。生成策略时，把当前主机和恢复钥的公钥分别设为 `host_recipient`、`recovery_recipient`。公钥可用 `age-keygen -y <私钥文件>` 提取。

迁移到已加入现有密文规则的主机钥时，先把它以 `0600` 权限安装到目标的 `/var/lib/sops-nix/orion-host.age`，然后切换系统。整盘重装时，恢复个人钥和每个归档的专属钥。可在安装环境中为新系统生成主机钥并提前登记，也可等首次激活生成后提取它的公钥，再重新登记。登记完成前，新主机钥无法解开旧归档。

新增归档时给脚本加 `--new <名字>`，可以重复传入。它扫描现有归档，为新名称生成一把专属钥，并复用已有的钥。下方命令生成新的公开策略。

```bash
policy=$(mktemp .sops.yaml.XXXXXX)
python3 scripts/orion-sops-policy.py \
  --host-recipient "$host_recipient" --recovery-recipient "$recovery_recipient" \
  > "$policy" && mv -- "$policy" .sops.yaml
```

新归档用 `sops encrypt --input-type binary --output-type binary --filename-override "secrets/$name.sops"` 从标准输入接收 tar，把输出写到对应的 `.sops` 文件。检查密文后，把它和 `.sops.yaml` 一起提交。NixOS 会自动纳入这个归档。

重装登记时，用新的主机公钥生成策略，再带恢复钥更新每份密文。以下命令在 Bash 中运行。先把 `recovery_key` 设为恢复私钥的路径。

```bash
for archive in secrets/*.sops; do
  name=${archive##*/}
  name=${name%.sops}
  printf -v read_keys 'cat -- %q %q %q' \
    "$HOME/.config/sops/age/orion/personal.age" \
    "$HOME/.config/sops/age/orion/files/$name.age" "$recovery_key"
  SOPS_AGE_KEY_CMD="$read_keys" sops updatekeys --yes "$archive" || break
  SOPS_AGE_KEY_CMD="$read_keys" sops rotate --in-place "$archive" || break
done
```
