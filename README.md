# server-init

个人 Linux 环境配置备份。目前的一键脚本只负责 **Vim 与 tmux**；不会自动安装或启用 Mihomo，也不会覆盖 `.zshrc`、`.gitconfig`。

## 一键配置 Vim + tmux

在 Debian / Ubuntu（包括 WSL Ubuntu 与 Raspberry Pi OS）中：

```bash
git clone git@github.com:Nujoul1/server-init.git
cd server-init
bash setup.sh
```

脚本会：
1. 仅在缺少 Vim 或 tmux 时通过 `apt-get` 安装（需要 sudo 权限）。
2. 将 `dotfiles/.vimrc` 和 `dotfiles/.tmux.conf` 安装到当前用户的 `~/`。
3. 如果已有配置且内容不同，先备份为 `.vimrc.bak.<时间戳>.<进程号>` 或 `.tmux.conf.bak.<时间戳>.<进程号>`。
4. 配置相同则跳过，因此可以重复运行。

不建议用 `sudo bash setup.sh`：正常运行脚本即可，脚本只在安装系统软件时使用 sudo。

## tmux 兼容性

已移除 `allow-passthrough` 设置；它在 Ubuntu 22.04 常见的 tmux 3.2a 上不支持，并非普通分屏、鼠标或 Vim 操作所必需。

## 其他目录

- `dotfiles/.zshrc`：包含专门针对 Mihomo 的 Shell 辅助函数，**不由脚本安装**。
- `dotfiles/.gitconfig`：个人 Git 配置，**不由脚本安装**。
- `mihomo_backup/`：Mihomo 文件备份，**不由脚本使用**。
