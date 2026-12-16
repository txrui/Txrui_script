# Txrui_script v1.1.0

## 文件

- `txrui.sh`：完整脚本，保留 v1.0.4 原有主体功能并升级系统/镜像源模块。
- `CHANGELOG_v1.1.0.md`：改动说明。
- `txrui_v1.0.4_to_v1.1.0.patch`：相对原始 v1.0.4 的差异补丁。

## 部署

建议先备份现有脚本：

```bash
cp -a txrui.sh txrui.sh.bak.$(date +%Y%m%d_%H%M%S)
```

下载新版后检查语法：

```bash
bash -n txrui.sh
chmod +x txrui.sh
```

运行：

```bash
sudo bash txrui.sh
```

脚本要求 root 权限。不要在生产 VPS 上直接使用未经审阅的远程 `curl | bash` 管道执行；建议先下载、检查，再运行。

## APT 镜像源菜单

在 Debian/Ubuntu 的“通用镜像源管理工具”中：

- 3：官方源
- 4：阿里云
- 5：腾讯云
- 6：华为云
- 7：自动测速选择
- 8：清华大学
- 9：中科大
- 10：更新软件包列表

自动模式先探测仓库 `InRelease`，按响应时间排序，然后逐个应用并执行 `apt-get update`。每次尝试前会恢复本轮操作的原始 `/etc/apt` 快照；全部失败会回滚。

## Debian 11 的 404 问题

Debian 11 会使用归档仓库路径。升级系统前不要将 Debian 11 的软件源直接改成 Debian 12；跨版本升级应单独按 Debian 官方升级手册执行。

## 回滚

APT 源切换前会在 `/root/apt_backup_时间戳_进程号.tar.gz` 生成完整 `/etc/apt` 备份。若需人工恢复：

```bash
rm -rf /etc/apt
tar -xzf /root/apt_backup_时间戳_进程号.tar.gz -C /
apt-get update
```

请将示例文件名替换为实际备份文件名。RPM 仓库备份保存在 `/root/yum_repos_backup_时间戳.tar.gz`。
