# 田小瑞一键脚本

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](./LICENSE)
[![Shell: Bash](https://img.shields.io/badge/Shell-Bash-4EAA25?logo=gnu-bash&logoColor=white)](./txrui.sh)
[![Platform: Linux](https://img.shields.io/badge/Platform-Linux-blue?logo=linux&logoColor=white)](./txrui.sh)

一个面向 Linux 服务器的交互式运维工具箱，集成了系统初始化、软件源切换、面板安装、系统安全、网络测试、磁盘管理等常用功能。脚本采用中文彩色菜单，适合在 Debian / Ubuntu / CentOS / RHEL / Fedora / openSUSE / Arch 等系统上使用。

## 功能菜单

| 序号 | 模块 | 说明 |
| --- | --- | --- |
| 1 | 虚拟内存管理 | 查看当前 Swap、添加 1G/2G/4G/8G 或自定义虚拟内存、删除虚拟内存、开机自动挂载、Swappiness 设定 |
| 2 | 镜像源管理 | 备份/恢复源配置，切换官方源、阿里云、腾讯云、华为云、清华大学、中科大源，支持自动测速并自动选择最快源，更新软件包列表 |
| 3 | 系统清理 | 清理 APT 缓存、系统日志、临时文件、用户缓存、Docker 未使用资源、Emby / Jellyfin / Plex 缓存等（执行前需确认） |
| 4 | 系统管理 | 防火墙管理、修改系统时区、修改主机名、修改 Host、切换系统语言 |
| 5 | 基础工具 | 自动识别系统并安装基础工具包（apt / yum） |
| 6 | 用户管理 | 查看普通用户、创建用户、修改密码、锁定/解锁用户、删除用户及主目录 |
| 7 | 安装面板 | 3x-ui、h-ui、s-ui、CasaOS、DPanel、哪吒面板、MCSManager、宝塔面板 |
| 8 | 安装应用 | qBittorrent-nox（默认版 / 自选版本）、安装 Rclone、NFS 客户端 |
| 9 | 服务器信息 | 展示 CPU、内存、磁盘、交换空间、运行时间、系统负载、网络接口、公网 IPv4/IPv6、DNS 等信息 |
| 10 | 系统与安全工具 | SSH 密钥管理、DNS 配置、NTP 时间同步、SSH 端口修改、Python 管理、Docker 管理、SSL 证书助手、ICMP 响应控制、网络诊断、数据库管理、Fail2Ban 管理 |
| 11 | 网络优化与测试 | GitHub 加速、TCPX BBR 优化、BBR 优化脚本、三网回程延迟、三网回程线路、三网测速、IP 质量检测、流媒体测试 |
| 12 | 磁盘管理共享与文件工具 | 目录占用分析、SMB 共享管理、硬盘管理（分区/挂载/扩容/卸载）、端口转发 |
| 13 | DD 重装系统 | 调用 reinstall 脚本重装系统，支持默认密码 `txrui` 或自定义 root 密码 |

此外，群晖与 PVE 相关工具已独立为 [`synology_pve_tools.sh`](./synology_pve_tools.sh)，包含群晖状态、硬盘温度、目录权限、root 密码、RAID 数据块调整、超级权限，以及 PVE 一键命令和 PVE 磁盘目录。

## 快速使用

### 方式一：在线一键运行

> 上传到 GitHub 后，请将仓库地址替换为你自己的仓库地址。

```bash
curl -fsSL https://raw.githubusercontent.com/txrui/script/refs/heads/main/txrui.sh | sudo bash
```

或：

```bash
wget -qO txrui.sh https://raw.githubusercontent.com/txrui/script/refs/heads/main/txrui.sh
sudo bash txrui.sh
```

### 方式二：下载后本地运行

```bash
git clone https://github.com/txrui/script.git
cd script
chmod +x txrui.sh
sudo ./txrui.sh
```

### 群晖与 PVE 工具

```bash
wget -qO synology_pve_tools.sh https://raw.githubusercontent.com/txrui/script/refs/heads/main/synology_pve_tools.sh
chmod +x synology_pve_tools.sh
sudo ./synology_pve_tools.sh
```

## 使用要求

- 建议使用 `root` 用户或通过 `sudo` 运行脚本
- 需要具备基本命令：`curl`、`wget`、`awk`、`sed` 等
- 部分功能需要访问互联网下载脚本或软件包
- 支持 apt、dnf/yum、zypper、pacman 等包管理器（不同系统可用的功能略有差异）

## 安全说明

- 安装面板、网络测试、BBR 优化、DD 重装系统等功能会下载并执行第三方远程脚本，执行前脚本会显示来源并要求二次确认
- **DD 重装系统会清空当前系统及全部数据，操作前请务必备份重要数据**
- 磁盘管理、删除虚拟内存、用户管理等高危操作请谨慎执行
- 切换镜像源前脚本会自动备份源配置，如出现问题可通过「恢复配置备份」还原

## 文件说明

| 文件 | 说明 |
| --- | --- |
| `txrui.sh` | 主脚本 |
| `synology_pve_tools.sh` | 群晖与 PVE 专用工具脚本 |
| `README.md` | 项目说明 |
| `LICENSE` | MIT 开源许可证 |

## 免责声明

本脚本仅用于服务器运维与学习交流，使用前请确认各项操作符合你的环境与需求。因误操作、第三方脚本或系统环境差异造成的任何数据丢失或损失，需由使用者自行承担。

## License

本项目基于 [MIT License](./LICENSE) 开源，你可以自由使用、修改和分发，但请保留原始版权声明。

Copyright (c) 2026 txrui
