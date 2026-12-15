# 按需安装的软件

在 [Orion 主机配置](../../hosts/orion/default.nix) 修改已有的 `orion.optionalApps`，然后像平时一样部署。默认值为 `[ ]`。只需要写包名，可同时选择多个。

```nix
orion.optionalApps = [ "token-monitor" ];
```

| 名称 | 选中后安装和恢复的内容 |
| --- | --- |
| `token-monitor` | NUR 打包的上游原版、智能采集、刷新和数字动画偏好。关闭开机自启。仅在凭据缺失时使用已有加密归档。 |
| `botmux` | NUR 原版和用户级服务，随用户会话启动。沿用用户自己的 `~/.botmux/bots.json`，不恢复以前移除的机器人密钥。 |

移出列表并部署后，包、相关服务、偏好写入和专属凭据解密都会停用。已有用户文件、账号和历史记录保留。切换前先退出正在使用的应用。

Token Monitor 在本机启用了官方 **OpenAI API Credits**（`openai-api-credit`），关闭后台运行。重新安装时若本地没有该插件，可在“设置 → 插件 → 探索”选择官方来源并授权。插件信任记录和登录状态不跨机器复制。

新增应用时在 [catalog.nix](catalog.nix) 引用现有包和 Home Manager 模块。需要恢复加密归档时，在同一条目声明 `archives`，并验证选中和未选中两种配置。应用发布版本由 flake 输入管理。
