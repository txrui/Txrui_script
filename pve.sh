#!/bin/bash
#==============================================
# PVE优化脚本 - 2027
#==============================================
#
# 一键运行命令:
# curl -fsSL https://raw.githubusercontent.com/txrui/Txrui_script/refs/heads/main/pve.sh -o pve.sh && chmod +x pve.sh && ./pve.sh
#
# 或手动下载:
# wget -O pve.sh https://raw.githubusercontent.com/txrui/Txrui_script/refs/heads/main/pve.sh
# chmod +x pve.sh && sudo ./pve.sh

# pause
pause(){
    read -n 1 -p " 按任意键继续... " input
    if [[ -n ${input} ]]; then
        echo -e "\b\n"
    fi
}

# 字体颜色设置
TIME() {
[[ -z "$1" ]] && {
	echo -ne " "
} || {
	 case $1 in
	r) export Color="\e[31;1m";;
	g) export Color="\e[32;1m";;
	b) export Color="\e[34;1m";;
	y) export Color="\e[33;1m";;
	z) export Color="\e[35;1m";;
	l) export Color="\e[36;1m";;
	  esac
	[[ $# -lt 2 ]] && echo -e "\e[36m\e[0m ${1}" || {
		echo -e "\e[36m\e[0m ${Color}${2}\e[0m"
	 }
	  }
}


#--------------PVE更换软件源----------------
APT_BACKUP_DIR="/etc/apt/backup/pve-script"
apt_backup_file(){
	local source="$1" backup="$APT_BACKUP_DIR$1"
	[ -e "$source" ] || { install -d -m 700 "$(dirname "$backup")"; : > "$backup.pve-script-absent"; return 0; }
	if [ ! -e "$backup" ] && [ ! -e "$backup.pve-script-absent" ]; then install -d -m 700 "$(dirname "$backup")" && cp -a "$source" "$backup"; fi
}
apt_disable_file(){
	local file="$1"
	[ -f "$file" ] || return 0
	apt_backup_file "$file" || return 1
	mv "$file" "$file.pve-script-disabled"
}
apt_write_atomic(){
	local target="$1" temp
	temp=$(mktemp "${target}.pve-script.XXXXXX") || return 1
	cat > "$temp" || { rm -f "$temp"; return 1; }
	[ -e "$target" ] && { chmod --reference="$target" "$temp" 2>/dev/null || true; chown --reference="$target" "$temp" 2>/dev/null || true; }
	mv -f "$temp" "$target"
}
apt_restore_managed(){
	local backup="$APT_BACKUP_DIR" path target
	[ -d "$backup" ] || { TIME y "没有脚本管理的 APT 备份。"; return 1; }
	while IFS= read -r -d '' path; do
		target="${path#"$backup"}"
		install -d "$(dirname "$target")"
		if [[ "$path" == *.pve-script-absent ]]; then rm -f "${target%.pve-script-absent}"; continue; fi
		cp -a "$path" "$target" || return 1
	done < <(find "$backup" -type f -print0)
	TIME g "已恢复脚本管理的 APT 配置备份。"
}
apt_update_with_report(){
	local output status log
	log=$(mktemp) || return 1
	apt-get update 2>&1 | tee "$log"; status=${PIPESTATUS[0]}
	output=$(< "$log"); rm -f "$log"
	if printf '%s\n' "$output" | grep -qE '401[[:space:]]+Unauthorized' && printf '%s\n' "$output" | grep -q 'enterprise.proxmox.com'; then
		TIME y "检测到 Proxmox 企业源未授权（401）。企业源索引不可用；其他源是否更新成功请查看上方结果。可通过菜单关闭企业源。"
	fi
	return "$status"
}

# apt国内源
aptsources() {
	sver=`cat /etc/debian_version |awk -F"." '{print $1}'`
	case "$sver" in
 	13 )
  		sver="trixie"
 	;;
 	12 )
  		sver="bookworm"
 	;;
	11 )
		sver="bullseye"
	;;
	10 )
		sver="buster"
	;;
	9 )
		sver="stretch"
	;;
	8 )
		sver="jessie"
	;;
	7 )
		sver="wheezy"
	;;
	6 )
		sver="squeeze"
	;;
	* )
		sver=""
	;;
	esac
	if [ ! $sver ];then
		TIME r "您的版本不支持！"
		exit 1
	fi

	[[ -d /etc/apt/backup ]] || mkdir -p /etc/apt/backup
	apt_backup_file /etc/apt/sources.list
	apt_backup_file /etc/apt/sources.list.d/debian.sources
	for source_file in /etc/apt/sources.list.d/*.list /etc/apt/sources.list.d/*.sources; do
		[ -f "$source_file" ] || continue
		if grep -qE '^[[:space:]]*URIs:.*(debian|ustc|tuna)' "$source_file" 2>/dev/null || grep -qE 'mirrors\.(ustc|tuna)' "$source_file" 2>/dev/null; then apt_backup_file "$source_file"; fi
	done

	if [ -f /etc/apt/sources.list.d/debian.sources ]; then
		mv /etc/apt/sources.list.d/debian.sources /etc/apt/sources.list.d/debian.sources.pve-script-disabled || return 1
	fi
	echo " 请选择您需要的apt国内源"
	echo " 1. 中科大镜像站"
	## echo " 2. 清华大学镜像站"
	input="请输入选择[默认1]"
	while :; do
	read -t 30 -p " ${input}： " aptsource || echo
	aptsource=${aptsource:-1}
	case $aptsource in
	1)
	apt_write_atomic /etc/apt/sources.list <<-EOF
		deb https://mirrors.ustc.edu.cn/debian/ ${sver} main contrib non-free non-free-firmware
		deb https://mirrors.ustc.edu.cn/debian/ ${sver}-updates main contrib non-free non-free-firmware
		deb https://mirrors.ustc.edu.cn/debian/ ${sver}-backports main contrib non-free non-free-firmware
		deb https://mirrors.ustc.edu.cn/debian-security/ ${sver}-security main contrib non-free non-free-firmware
	EOF
	break
	;;
	2)
	apt_write_atomic /etc/apt/sources.list <<-EOF
		deb https://mirrors.tuna.tsinghua.edu.cn/debian/ ${sver} main contrib non-free non-free-firmware
		deb https://mirrors.tuna.tsinghua.edu.cn/debian/ ${sver}-updates main contrib non-free non-free-firmware
		deb https://mirrors.tuna.tsinghua.edu.cn/debian/ ${sver}-backports main contrib non-free non-free-firmware
		deb https://mirrors.tuna.tsinghua.edu.cn/debian-security ${sver}-security main contrib non-free non-free-firmware
	EOF
	break
	;;
	*)
	TIME r "请输入正确编码！"
	;;
	esac
	done
	TIME g "apt源，更换完成!"
}
# CT模板国内源
ctsources() {
	apt_backup_file /usr/share/perl5/PVE/APLInfo.pm
	apt_backup_file /var/lib/pve-manager/apl-info/download.proxmox.com
	echo " 请选择您需要的CT模板国内源"
	echo " 1. 中科大镜像站"
	## echo " 2. 清华大学镜像站"
	input="请输入选择[默认1]"
	while :; do
	read -t 30 -p " ${input}： " ctsource || echo
	ctsource=${ctsource:-1}
	case $ctsource in
	1)
	sed -i 's|http://download.proxmox.com|https://mirrors.ustc.edu.cn/proxmox|g' /usr/share/perl5/PVE/APLInfo.pm
	sed -i 's|https://mirrors.tuna.tsinghua.edu.cn/proxmox|https://mirrors.ustc.edu.cn/proxmox|g' /usr/share/perl5/PVE/APLInfo.pm
    pveam update
	break
	;;
	2)
	sed -i 's|http://download.proxmox.com|https://mirrors.tuna.tsinghua.edu.cn/proxmox|g' /usr/share/perl5/PVE/APLInfo.pm
	sed -i 's|https://mirrors.ustc.edu.cn/proxmox|https://mirrors.tuna.tsinghua.edu.cn/proxmox|g' /usr/share/perl5/PVE/APLInfo.pm
    pveam update
	break
	;;
	*)
	TIME r "请输入正确编码！"
	;;
	esac
	done
	TIME g "CT模板源，更换完成!"
}
# 更换使用帮助源
pvehelp(){
	[[ ! -d /etc/apt/sources.list.d ]] && mkdir -p /etc/apt/sources.list.d
	apt_backup_file /etc/apt/sources.list.d/ceph.sources
	apt_backup_file /etc/apt/sources.list.d/ceph.list
	apt_backup_file /etc/apt/sources.list.d/pve-no-subscription.list
	apt_backup_file /etc/apt/sources.list.d/pve-enterprise.sources
	apt_backup_file /etc/apt/sources.list.d/pve-enterprise.list

	cat > /etc/apt/sources.list.d/pve-no-subscription.list <<-EOF
deb https://mirrors.ustc.edu.cn/proxmox/debian ${sver} pve-no-subscription
EOF
	TIME g "使用帮助源，更换完成!"
}
# 关闭企业源
pveenterprise(){
	local file
	for file in /etc/apt/sources.list.d/pve-enterprise.sources /etc/apt/sources.list.d/pve-enterprise.list; do
		[ -f "$file" ] || continue
		apt_backup_file "$file" || return 1
		case "$file" in
		*.sources) sed -i '/^[[:space:]]*Enabled:/d; $a Enabled: no' "$file" ;;
		*.list) sed -i '/^[[:space:]]*deb/s/^/# pve-script disabled: /' "$file" ;;
		esac
	done
	TIME g "标准企业源已禁用（原文件保存在统一备份中）。其他自定义文件可通过401提示定位。"
}
# 移除无效订阅
novalidsub(){
	# 移除 Proxmox VE 无有效订阅提示 (6.4-5、6、8、9 、13；7.0-9、10、11已测试通过)
	cp -rf /usr/share/javascript/proxmox-widget-toolkit/proxmoxlib.js /usr/share/javascript/proxmox-widget-toolkit/proxmoxlib.js.bak
	sed -Ezi.bak "s/(Ext.Msg.show\(\{\s+title: gettext\('No valid sub)/void\(\{ \/\/\1/g" /usr/share/javascript/proxmox-widget-toolkit/proxmoxlib.js
	# sed -i 's#if (res === null || res === undefined || !res || res#if (false) {#g' /usr/share/javascript/proxmox-widget-toolkit/proxmoxlib.js
	# sed -i '/data.status.toLowerCase/d' /usr/share/javascript/proxmox-widget-toolkit/proxmoxlib.js
	TIME g "已移除订阅提示!"
}
pvegpg(){
	[[ -e /etc/apt/trusted.gpg.d/proxmox-release-${sver}.gpg ]] && mv /etc/apt/trusted.gpg.d/proxmox-release-${sver}.gpg /etc/apt/backup/proxmox-release-${sver}.gpg.bak
	wget -q --timeout=5 --tries=1 --show-progres https://mirrors.ustc.edu.cn/proxmox/debian/proxmox-release-${sver}.gpg -O /etc/apt/trusted.gpg.d/proxmox-release-${sver}.gpg
	if [[ $? -ne 0 ]];then
		TIME r "尝试重新下载..."
		wget -q --timeout=5 --tries=1 --show-progres https://raw.githubusercontent.com/xiangfeidexiaohuo/pve-diy/master/gpg/proxmox-release-${sver}.gpg -O /etc/apt/trusted.gpg.d/proxmox-release-${sver}.gpg
			if [[ $? -ne 0 ]];then
				TIME r "下载秘钥失败，请检查网络再尝试!"
				sleep 2
				exit 1
		else
			TIME g "密匙下载完成!"
			fi
	else
		TIME g "密匙下载完成!"	
	fi
}
pve_optimization(){
	echo
	clear
	TIME y "提示：PVE原配置文件放入/etc/apt/backup文件夹"
	[[ ! -d /etc/apt/backup ]] && mkdir -p /etc/apt/backup
	echo
	TIME y "※※※※※ 更换apt源... ※※※※※"
	aptsources
	echo
	TIME y "※※※※※ 更换CT模板源... ※※※※※"
	ctsources
	echo
	TIME y "※※※※※ 更换使用帮助源... ※※※※※"
	pvehelp
	echo
	TIME y "※※※※※ 关闭企业源... ※※※※※"
	pveenterprise
	echo
	TIME y "※※※※※ 移除 Proxmox VE 无有效订阅提示... ※※※※※"
	novalidsub
	echo
	TIME y "※※※※※ 下载 Proxmox VE 源的密匙... ※※※※※"
	pvegpg
	echo
	TIME y "※※※※※ 重新加载服务配置文件、重启web控制台... ※※※※※"
	systemctl daemon-reload && systemctl restart pveproxy.service && TIME g "服务重启完成!"
	sleep 3
	echo
	TIME y "※※※※※ 更新源、更新常用软件和升级... ※※※※※"
	# apt-get update && apt-get install -y net-tools curl git
	# apt-get dist-upgrade -y
	TIME g "更新源命令：apt-get update -y"
	TIME g "更新软件包命令：apt-get upgrade -y"
	TIME g "更新PVE命令：apt-get dist-upgrade -y"
	echo
	TIME g "修改完毕！"
}
#--------------PVE更换软件源----------------



#---------PVE8/9添加ceph-squid源-----------
pve9_ceph(){
	sver=`cat /etc/debian_version |awk -F"." '{print $1}'`
	case "$sver" in
 	13 )
  		sver="trixie"
 	;;
 	12 )
  		sver="bookworm"
 	;;
	* )
		sver=""
	;;
	esac
	if [ ! $sver ];then
		TIME r "版本不支持！"
		exit 1
	fi

	TIME g "ceph-squid目前仅支持PVE8和9！"
	[[ ! -d /etc/apt/backup ]] && mkdir -p /etc/apt/backup
	[[ ! -d /etc/apt/sources.list.d ]] && mkdir -p /etc/apt/sources.list.d

	apt_disable_file /etc/apt/sources.list.d/ceph.sources
	apt_disable_file /etc/apt/sources.list.d/ceph.list
	apt_backup_file /usr/share/perl5/PVE/CLI/pveceph.pm
	sed -i 's|http://download.proxmox.com|https://mirrors.ustc.edu.cn/proxmox|g' /usr/share/perl5/PVE/CLI/pveceph.pm

	cat > /etc/apt/sources.list.d/ceph.list <<-EOF
deb https://mirrors.ustc.edu.cn/proxmox/debian/ceph-squid ${sver} no-subscription
EOF
	TIME g "添加ceph-squid源完成!"
}
#---------PVE8/9添加ceph-squid源-----------


#---------PVE7/8添加ceph-quincy源-----------
pve8_ceph(){
	sver=`cat /etc/debian_version |awk -F"." '{print $1}'`
	case "$sver" in
 	12 )
  		sver="bookworm"
 	;;
 	11 )
  		sver="bullseye"
 	;;
	* )
		sver=""
	;;
	esac
	if [ ! $sver ];then
		TIME r "版本不支持！"
		exit 1
	fi

	TIME g "ceph-quincy目前仅支持PVE7和8！"
	[[ ! -d /etc/apt/backup ]] && mkdir -p /etc/apt/backup
	[[ ! -d /etc/apt/sources.list.d ]] && mkdir -p /etc/apt/sources.list.d

	apt_disable_file /etc/apt/sources.list.d/ceph.sources
	apt_disable_file /etc/apt/sources.list.d/ceph.list
	apt_backup_file /usr/share/perl5/PVE/CLI/pveceph.pm
	sed -i 's|http://download.proxmox.com|https://mirrors.ustc.edu.cn/proxmox|g' /usr/share/perl5/PVE/CLI/pveceph.pm

	cat > /etc/apt/sources.list.d/ceph.list <<-EOF
deb https://mirrors.ustc.edu.cn/proxmox/debian/ceph-quincy ${sver} main
EOF
	TIME g "添加ceph-quincy源完成!"
}
#---------PVE7/8添加ceph-quincy源-----------


#---------PVE一键卸载ceph-----------
remove_ceph(){
TIME g "会卸载ceph，并删除所有ceph相关文件！"

systemctl stop ceph-mon.target && systemctl stop ceph-mgr.target && systemctl stop ceph-mds.target && systemctl stop ceph-osd.target
rm -rf /etc/systemd/system/ceph*

killall -9 ceph-mon ceph-mgr ceph-mds ceph-osd
rm -rf /var/lib/ceph/mon/* && rm -rf /var/lib/ceph/mgr/* && rm -rf /var/lib/ceph/mds/* && rm -rf /var/lib/ceph/osd/*

pveceph purge

apt purge -y ceph-mon ceph-osd ceph-mgr ceph-mds
apt purge -y ceph-base ceph-mgr-modules-core

rm -rf /etc/ceph && rm -rf /etc/pve/ceph.conf  && rm -rf /etc/pve/priv/ceph.* && rm -rf /var/log/ceph && rm -rf /etc/pve/ceph && rm -rf /var/lib/ceph

[[ -e /etc/apt/sources.list.d/ceph.sources ]] && mv /etc/apt/sources.list.d/ceph.sources /etc/apt/backup/ceph.sources.bak

TIME g "已成功卸载ceph."
}
#---------PVE一键卸载ceph-----------


#--------------开启硬件直通----------------
VFIO_MODULES_FILE="/etc/modules-load.d/pve-script-vfio.conf"
VFIO_MODPROBE_FILE="/etc/modprobe.d/pve-script-vfio.conf"
VFIO_GRUB_MARKER="/etc/default/grub.d/99-pve-script-vfio.cfg"
vfio_cpu_param(){
	if grep -q 'GenuineIntel' /proc/cpuinfo; then echo "intel_iommu=on"; else echo "amd_iommu=on"; fi
}
enable_pass(){
	local iommu grub_cfg
	TIME y "启用硬件直通配置"
	if [ "$EUID" -ne 0 ]; then TIME r "请使用 root 执行。"; return 1; fi
	if ! dmesg 2>/dev/null | grep -Eqi 'DMAR|IOMMU'; then TIME y "未检测到 IOMMU 信息；请确认 BIOS 已开启 VT-d/AMD-Vi。"; fi
	iommu=$(vfio_cpu_param); grub_cfg="$VFIO_GRUB_MARKER"
	if [ -e "$grub_cfg" ] || [ -e "$VFIO_MODULES_FILE" ] || [ -e "$VFIO_MODPROBE_FILE" ]; then TIME y "已存在脚本管理的 VFIO 配置，未重复创建。"; return 0; fi
	install -d -m 755 "$(dirname "$grub_cfg")" /etc/modules-load.d /etc/modprobe.d
	cat > "$grub_cfg" <<EOF
# Managed by pve.sh
GRUB_CMDLINE_LINUX_DEFAULT="\${GRUB_CMDLINE_LINUX_DEFAULT} $iommu"
EOF
	cat > "$VFIO_MODULES_FILE" <<'EOF'
# Managed by pve.sh
vfio
vfio_iommu_type1
vfio_pci
EOF
	cat > "$VFIO_MODPROBE_FILE" <<'EOF'
# Managed by pve.sh; no device IDs are configured by default.
EOF
	if ! update-grub; then rm -f "$grub_cfg" "$VFIO_MODULES_FILE" "$VFIO_MODPROBE_FILE"; TIME r "update-grub 失败，已清理本次脚本配置。"; return 1; fi
	update-initramfs -u -k all || TIME y "initramfs 更新失败，请检查后再重启。"
	TIME g "脚本专属 IOMMU/VFIO 配置已启用；不会改动用户通用配置。重启后生效。"
}
disable_pass(){
	if [ "$EUID" -ne 0 ]; then TIME r "请使用 root 执行。"; return 1; fi
	TIME y "仅移除 pve.sh 管理的硬件直通配置。"
	local file
	for file in "$VFIO_GRUB_MARKER" "$VFIO_MODULES_FILE" "$VFIO_MODPROBE_FILE"; do
		[ ! -e "$file" ] || grep -q '^# Managed by pve.sh' "$file" || { TIME r "文件没有脚本归属标记，拒绝删除：$file"; return 1; }
	done
	rm -f "$VFIO_GRUB_MARKER" "$VFIO_MODULES_FILE" "$VFIO_MODPROBE_FILE"
	if ! update-grub; then TIME r "update-grub 失败，请检查 GRUB 配置。"; return 1; fi
	update-initramfs -u -k all || TIME y "initramfs 更新失败。"
	TIME g "脚本专属配置已移除，其他配置保持不变；重启后生效。"
}

# 硬件直通菜单
hw_passth(){
	while :; do
		clear
		cat <<-EOF
`TIME y "	      配置硬件直通"`
┌──────────────────────────────────────────┐
    1. 开启硬件直通
    2. 关闭硬件直通
├──────────────────────────────────────────┤
    0. 返回
└──────────────────────────────────────────┘
EOF
		echo -ne " 请选择: [ ]\b\b"
		read -t 60 hwmenuid
		hwmenuid=${hwmenuid:-0}
		case "${hwmenuid}" in
		1)
			enable_pass
			pause
			hw_passth
			break
		;;
		2)
			disable_pass
			pause
			continue
		;;
		0)
			menu
			break
		;;
		*)
		;;
		esac
	done
}
#--------------开启硬件直通----------------

#--------------CPU主频调整----------------
CPU_FREQ_CONFIG="/etc/default/pve-script-cpufreq"
CPU_FREQ_SERVICE="pve-script-cpufreq.service"
install_runtime(){
	local source
	source=$(readlink -f "${BASH_SOURCE[0]}") || return 1
	install -d -m 700 /usr/local/lib/pve-script
	if [ "$source" != /usr/local/lib/pve-script/runtime.sh ]; then install -m 700 "$source" /usr/local/lib/pve-script/runtime.sh || return 1; fi
}
cpu_apply_range(){
	local low="$1" high="$2" policy hw_low hw_high i j
	[[ "$low" =~ ^[0-9]{1,10}$ && "$high" =~ ^[0-9]{1,10}$ ]] || return 1
	((low > 0 && low <= high)) || return 1
	local -a policies=() lows=() highs=()
	for policy in /sys/devices/system/cpu/cpufreq/policy*; do
		[ -d "$policy" ] || continue
		hw_low=$(< "$policy/cpuinfo_min_freq"); hw_high=$(< "$policy/cpuinfo_max_freq")
		((low >= hw_low && high <= hw_high)) || { TIME r "范围不适用于 $policy。"; return 1; }
		policies+=("$policy"); lows+=("$(< "$policy/scaling_min_freq")"); highs+=("$(< "$policy/scaling_max_freq")")
	done
	((${#policies[@]})) || return 1
	for i in "${!policies[@]}"; do
		policy=${policies[$i]}
		# 先扩展允许范围，再收缩，避免新最低值超过旧最高值。
		if ! { echo "$(< "$policy/cpuinfo_max_freq")" > "$policy/scaling_max_freq" && echo "$low" > "$policy/scaling_min_freq" && echo "$high" > "$policy/scaling_max_freq"; }; then
			for j in "${!policies[@]}"; do
				policy=${policies[$j]}
				echo "$(< "$policy/cpuinfo_max_freq")" > "$policy/scaling_max_freq"
				echo "${lows[$j]}" > "$policy/scaling_min_freq"
				echo "${highs[$j]}" > "$policy/scaling_max_freq"
			done
			return 1
		fi
	done
}
cpu_freq_apply_config(){
	local low high
	read -r low high < "$CPU_FREQ_CONFIG" || return 1
	cpu_apply_range "$low" "$high"
}
cpu_freq_persistence(){
	local enabled="$1" low="${2:-}" high="${3:-}"
	if [ "$enabled" = "1" ]; then
		install_runtime || return 1
		printf '%s %s\n' "$low" "$high" > "$CPU_FREQ_CONFIG" || return 1
		chmod 600 "$CPU_FREQ_CONFIG"
		cat > "/etc/systemd/system/$CPU_FREQ_SERVICE" <<'EOF'
# Managed by pve.sh
[Unit]
Description=Apply PVE script CPU frequency limits
After=systemd-modules-load.service
[Service]
Type=oneshot
ExecStart=/bin/bash /usr/local/lib/pve-script/runtime.sh --apply-cpufreq
RemainAfterExit=yes
[Install]
WantedBy=multi-user.target
EOF
		systemctl daemon-reload && systemctl enable "$CPU_FREQ_SERVICE" && systemctl restart "$CPU_FREQ_SERVICE"
	else
		systemctl disable --now "$CPU_FREQ_SERVICE" >/dev/null 2>&1 || true
		rm -f "/etc/systemd/system/$CPU_FREQ_SERVICE" "$CPU_FREQ_CONFIG"
		systemctl daemon-reload
	fi
}

cpufreq_adjust(){
	local min_freq max_freq current_min current_max driver freq_id freq_value freq_khz freq_label sysfs configured_min configured_max cur_freq governor boot_info saved_min saved_max
	sysfs=/sys/devices/system/cpu/cpu0/cpufreq
	driver=$(cat "$sysfs/scaling_driver" 2>/dev/null || echo unavailable)
	if [ "$driver" = unavailable ] || [ ! -r "$sysfs/scaling_min_freq" ] || [ ! -r "$sysfs/scaling_max_freq" ]; then
		TIME y "未检测到标准 cpufreq 接口（驱动：$driver）。可继续查看，但无法设置主频。"
		pause
		return 1
	fi
	case "$driver" in
	intel_pstate|intel_cpufreq|amd*pstate*) TIME y "$driver：设置是频率限制，实际频率受固件、温度与功耗影响。" ;;
	acpi-cpufreq) TIME y "acpi-cpufreq：实际频率可能按离散档位取整。" ;;
	esac
	min_freq=$(cat "$sysfs/cpuinfo_min_freq" 2>/dev/null)
	max_freq=$(cat "$sysfs/cpuinfo_max_freq" 2>/dev/null)
	[[ "$min_freq" =~ ^[0-9]+$ && "$max_freq" =~ ^[0-9]+$ ]] || { TIME r "无法读取硬件频率边界。"; pause; return 1; }
	configured_min=$(cat "$sysfs/scaling_min_freq")
	configured_max=$(cat "$sysfs/scaling_max_freq")
	while :; do
		configured_min=$(cat "$sysfs/scaling_min_freq" 2>/dev/null || echo "$configured_min")
		configured_max=$(cat "$sysfs/scaling_max_freq" 2>/dev/null || echo "$configured_max")
		cur_freq=$(cat "$sysfs/scaling_cur_freq" 2>/dev/null || echo '')
		governor=$(cat "$sysfs/scaling_governor" 2>/dev/null || echo '未知')
		if [ -f "$CPU_FREQ_CONFIG" ] && read -r saved_min saved_max < "$CPU_FREQ_CONFIG" && [[ "$saved_min" =~ ^[0-9]+$ && "$saved_max" =~ ^[0-9]+$ ]]; then
			boot_info="已保存：$(awk -v f="$saved_min" 'BEGIN {printf "%.0f MHz",f/1000}') - $(awk -v f="$saved_max" 'BEGIN {printf "%.0f MHz",f/1000}')"
			if systemctl is-enabled --quiet "$CPU_FREQ_SERVICE" 2>/dev/null; then boot_info+="（服务已启用）"; else boot_info+="（服务未启用）"; fi
			if [ "$saved_min" != "$configured_min" ] || [ "$saved_max" != "$configured_max" ]; then boot_info+="，与当前限制不同"; fi
		elif [ -f "$CPU_FREQ_CONFIG" ]; then
			boot_info="配置文件异常（$CPU_FREQ_CONFIG）"
		else
			boot_info="未保存"
		fi
		clear
		cat <<-EOF
`TIME y "        调整CPU主频"`
┌──────────────────────────────────────────┐
  驱动：$driver
  电源模式：$governor
  硬件范围：$(awk -v f="$min_freq" 'BEGIN {printf "%.2f GHz",f/1000000}') - $(awk -v f="$max_freq" 'BEGIN {printf "%.2f GHz",f/1000000}')
  当前限制：$(awk -v f="$configured_min" 'BEGIN {printf "%.0f MHz",f/1000}') - $(awk -v f="$configured_max" 'BEGIN {printf "%.0f MHz",f/1000}')$([ "$configured_min" = "$min_freq" ] && [ "$configured_max" = "$max_freq" ] && printf '（硬件默认范围）')
  实时频率：$([[ "$cur_freq" =~ ^[0-9]+$ ]] && awk -v f="$cur_freq" 'BEGIN {printf "%.0f MHz",f/1000}' || echo '未知')
  开机配置：$boot_info
  1. 设置最低频率  2. 设置最高频率  3. 设置频率范围
  4. 恢复硬件默认范围  5. 保存当前范围为开机配置
  6. 取消开机配置  0. 返回
└──────────────────────────────────────────┘
EOF
		read -r -p "请选择 [0-6]：" freq_id
		case "$freq_id" in
		1|2|3)
			case "$freq_id" in 1) freq_label="最低频率" ;; 2) freq_label="最高频率" ;; 3) freq_label="最低和最高频率" ;; esac
			read -r -p "输入${freq_label}（MHz 或 GHz）：" freq_value
			if [[ ! "$freq_value" =~ ^[0-9]+([.][0-9]+)?([mMgG][hH][zZ])?$ ]]; then TIME r "频率格式无效。"; pause; continue; fi
			freq_khz=$(awk -v v="$freq_value" 'BEGIN {n=v; if(tolower(v)~/ghz$/)n*=1000000;else if(tolower(v)~/mhz$/)n*=1000;else if(n<10000)n*=1000;printf "%.0f",n}')
			local new_min="$configured_min" new_max="$configured_max"
			case "$freq_id" in 1) new_min="$freq_khz" ;; 2) new_max="$freq_khz" ;; 3) new_min="$freq_khz"; new_max="$freq_khz" ;; esac
			if (( new_min < min_freq || new_max > max_freq || new_min > new_max )); then TIME r "频率范围无效；需满足硬件边界且最低频率不高于最高频率。"; pause; continue; fi
			if ! cpu_apply_range "$new_min" "$new_max"; then TIME r "写入失败，已尝试回滚所有policy。"; pause; continue; fi
			configured_min=$(cat "$sysfs/scaling_min_freq"); configured_max=$(cat "$sysfs/scaling_max_freq")
			TIME g "已应用：$(awk -v f="$configured_min" 'BEGIN {printf "%.0f MHz",f/1000}') - $(awk -v f="$configured_max" 'BEGIN {printf "%.0f MHz",f/1000}')。可选5项设为开机持久生效。"; pause
		;;
		4) if cpu_apply_range "$min_freq" "$max_freq"; then configured_min="$min_freq"; configured_max="$max_freq"; cpu_freq_persistence 0; TIME g "已恢复硬件范围并取消持久化。"; else TIME r "恢复失败。"; fi; pause ;;
		5) cpu_freq_persistence 1 "$configured_min" "$configured_max" && TIME g "当前限制已保存，硬件边界未改变。"; pause ;;
		6) if [ -f "$CPU_FREQ_CONFIG" ] || systemctl is-enabled --quiet "$CPU_FREQ_SERVICE" 2>/dev/null; then cpu_freq_persistence 0; TIME g "已取消CPU频率开机持久化。"; else TIME y "当前未配置开机持久化，无需取消。"; fi; pause ;;
		0) break ;; *) TIME r "选项无效。"; pause ;;
		esac
	done
}
#--------------CPU主频调整----------------

#--------------多控制器/多通道风扇调速----------------
FAN_CONFIG_DIR="/etc/default/pve-script-fans"
FAN_SERVICE="pve-script-fans.service"
fan_scan(){
	FAN_CHANNELS=()
	for dir in /sys/class/hwmon/hwmon*; do
		[ -d "$dir" ] || continue
		local name
		name=$(cat "$dir/name" 2>/dev/null || basename "$dir")
		for pwm in "$dir"/pwm[0-9]*; do
			[ -f "$pwm" ] || continue
			local channel number enable fan label
			channel=$(basename "$pwm"); [[ "$channel" =~ ^pwm[0-9]+$ ]] || continue
			number=${channel#pwm}; enable="$dir/${channel}_enable"; fan="$dir/fan${number}_input"
			[ -w "$pwm" ] && [ -w "$enable" ] || continue
			label=$(cat "$dir/fan${number}_label" 2>/dev/null || echo "FAN${number}")
			FAN_CHANNELS+=("$dir|$name|$channel|$enable|$fan|$label")
		done
	done
}
fan_channel_apply(){
	local hwmon="$1" channel="$2" enable="$3" value="$4" mode="${5:-manual}" original controller
	controller=$(cat "$hwmon/name" 2>/dev/null)
	# 不同驱动的自动模式编号不同；只对已知语义的驱动写入。
	case "$controller" in nct67*|nct61*) original=5 ;; it87*) original=2 ;; *) TIME r "未知控制器 $controller：仅展示，不写PWM。"; return 1 ;; esac
	if [ "$mode" = auto ]; then echo "$original" > "$enable"; return $?; fi
	if ! [[ "$value" =~ ^[0-9]{1,3}$ ]] || ((10#$value > 255)); then TIME r "PWM 必须在 0 到 255 之间。"; return 1; fi
	value=$((10#$value))
	original=$(cat "$enable") || return 1
	if ! { echo 1 > "$enable" && echo "$value" > "$hwmon/$channel"; }; then echo "$original" > "$enable"; return 1; fi
}
fan_identity(){
	readlink -f "$1/device" 2>/dev/null || readlink -f "$1"
}
fan_id(){
	printf '%s\n' "$(fan_identity "$1")/$2" | sha256sum | cut -c1-20
}
fan_apply_saved(){
	local config identity channel value dir found=0 status=0
	for config in "$FAN_CONFIG_DIR"/*.conf; do
		[ -f "$config" ] || continue
		{ read -r identity; read -r channel; read -r value; } < "$config"
		[[ "$channel" =~ ^pwm[0-9]+$ && "$value" =~ ^[0-9]{1,3}$ ]] && ((10#$value<=255)) || return 1
		found=0
		for dir in /sys/class/hwmon/hwmon*; do
			[ "$(fan_identity "$dir")" = "$identity" ] || continue
			fan_channel_apply "$dir" "$channel" "$dir/${channel}_enable" "$value" || status=1
			found=1; break
		done
		((found)) || status=1
	done
	return "$status"
}
fan_persist_channel(){
	local id="$1" mode="$2" value="$3"
	install -d -m 700 "$FAN_CONFIG_DIR"
	if [ "$mode" = auto ]; then rm -f "$FAN_CONFIG_DIR/$id.conf"; else
		install_runtime || return 1
		printf '%s\n%s\n%s\n' "$(fan_identity "$hwmon")" "$pwm" "$value" > "$FAN_CONFIG_DIR/$id.conf"
		chmod 600 "$FAN_CONFIG_DIR/$id.conf"
	fi
	if compgen -G "$FAN_CONFIG_DIR/*.conf" >/dev/null; then
		cat > "/etc/systemd/system/$FAN_SERVICE" <<'EOF'
# Managed by pve.sh
[Unit]
Description=Apply per-channel PVE script fan settings
After=systemd-modules-load.service
[Service]
Type=oneshot
ExecStart=/bin/bash /usr/local/lib/pve-script/runtime.sh --apply-fans
RemainAfterExit=yes
[Install]
WantedBy=multi-user.target
EOF
		systemctl daemon-reload && systemctl enable "$FAN_SERVICE" && systemctl restart "$FAN_SERVICE"
	else
		systemctl disable --now "$FAN_SERVICE" >/dev/null 2>&1 || true
		rm -f "/etc/systemd/system/$FAN_SERVICE"
		systemctl daemon-reload
	fi
}
fan_menu(){
	local choice index entry hwmon name pwm enable fan label value persistent id
	while :; do
		fan_scan
		clear
		echo "======================================"; echo "       多通道风扇控制（逐通道）"; echo "======================================"
		if [ ${#FAN_CHANNELS[@]} -eq 0 ]; then TIME y "没有发现可写的 pwmN/pwmN_enable 通道。"; pause; return; fi
		for index in "${!FAN_CHANNELS[@]}"; do
			IFS='|' read -r hwmon name pwm enable fan label <<< "${FAN_CHANNELS[$index]}"
			printf ' %d. %-12s %-10s PWM=%s RPM=%s 模式=%s\n' "$((index+1))" "$name" "$label" "$(cat "$hwmon/$pwm" 2>/dev/null || echo '?')" "$(cat "$fan" 2>/dev/null || echo '?')" "$(cat "$enable" 2>/dev/null || echo '?')"
		done
		echo " 0. 返回"
		read -r -p "选择要控制的通道：" choice
		[ "$choice" = 0 ] && return
		if [[ ! "$choice" =~ ^[0-9]+$ ]] || ((choice<1 || choice>${#FAN_CHANNELS[@]})); then TIME r "通道编号无效。"; pause; continue; fi
		entry=${FAN_CHANNELS[$((choice-1))]}; IFS='|' read -r hwmon name pwm enable fan label <<< "$entry"
		id=$(fan_id "$hwmon" "$pwm")
		persistent=0; [ -f "$FAN_CONFIG_DIR/$id.conf" ] && persistent=1
		printf '\n%s / %s：当前PWM=%s，转速=%s RPM，永久配置=%s\n' "$name" "$label" "$(cat "$hwmon/$pwm")" "$(cat "$fan" 2>/dev/null || echo 未知)" "$persistent"
		echo " 1. 临时 PWM 255  2. 临时 PWM 191  3. 临时 PWM 160  4. 临时 PWM 128"
		echo " 5. 临时 PWM 107  6. 临时 PWM 90  7. 临时 PWM 80  8. 临时自定义"
		echo " 9. 永久自定义 PWM  10. 取消永久设置并恢复自动  0. 返回通道列表"
		read -r -p "请选择：" choice
		read -r -p "警告：低PWM可能导致停转和过热。确认操作此通道 [y/N]：" value
		[[ "$value" == [yY] ]] || continue
		case "$choice" in
		1) fan_channel_apply "$hwmon" "$pwm" "$enable" 255 && TIME g "临时PWM已设置。" ;;
		2) fan_channel_apply "$hwmon" "$pwm" "$enable" 191 && TIME g "临时PWM已设置。" ;;
		3) fan_channel_apply "$hwmon" "$pwm" "$enable" 160 && TIME g "临时PWM已设置。" ;;
		4) fan_channel_apply "$hwmon" "$pwm" "$enable" 128 && TIME g "临时PWM已设置。" ;;
		5) fan_channel_apply "$hwmon" "$pwm" "$enable" 107 && TIME g "临时PWM已设置。" ;;
		6) fan_channel_apply "$hwmon" "$pwm" "$enable" 90 && TIME g "临时PWM已设置。" ;;
		7) fan_channel_apply "$hwmon" "$pwm" "$enable" 80 && TIME g "临时PWM已设置。" ;;
		8|9)
			read -r -p "输入PWM值（0-255）：" value
			if fan_channel_apply "$hwmon" "$pwm" "$enable" "$value"; then
				if [ "$choice" = 9 ]; then fan_persist_channel "$id" manual "$value" && TIME g "永久调速已设置。"; else TIME g "临时调速已设置。"; fi
			fi
		;;
		10) fan_persist_channel "$id" auto 0 && fan_channel_apply "$hwmon" "$pwm" "$enable" 0 auto && TIME g "已恢复自动并清除该通道永久设置。" ;;
		0) continue ;;
		*) TIME r "选项无效。" ;;
		esac
		TIME g "当前转速：$(cat "$fan" 2>/dev/null || echo 未知) RPM"; pause
	done
}
#--------------多控制器/多通道风扇调速----------------

#--------------设置CPU电源模式----------------

# 设置CPU电源模式
cpupower(){
	governors=`cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_available_governors`
	while :; do
		clear
		cat <<-EOF
`TIME y "	      设置CPU电源模式"`
┌──────────────────────────────────────────┐

    1. 设置CPU模式 conservative(保守)
    2. 设置CPU模式 ondemand(按需)
    3. 设置CPU模式 powersave(节能)
    4. 设置CPU模式 performance(性能)
    5. 设置CPU模式 schedutil(负载)

    6. 恢复系统默认电源设置

├──────────────────────────────────────────┤
    0. 返回
└──────────────────────────────────────────┘
EOF
		echo
		echo "部分CPU默认是pstate驱动，仅有 performance 和 powersave 模式；更智能，响应更快！"
		echo
		echo "你的CPU支持 ${governors} 等模式"
		echo
		echo
		echo
		echo -ne " 请选择: [ ]\b\b"
		read -t 60 cpupowerid
		cpupowerid=${cpupowerid:-2}
		case "${cpupowerid}" in
		1)
			GOVERNOR="conservative"
		;;
		2)
			GOVERNOR="ondemand"
		;;	
		3)
			GOVERNOR="powersave"
		;;
		4)
			GOVERNOR="performance"
		;;
		5)
			GOVERNOR="schedutil"
		;;
		6)
			cpupower_del
			break
		;;
		0)
			menu
			break
		;;
		*)
			echo "你的输入无效 ,请重新输入 !!!"
			pause
			cpupower
		;;
		esac
		if [[ ${GOVERNOR} != "" ]]; then
			if [[ -n `echo "${governors}" | grep -o "${GOVERNOR}"` ]]; then
				echo "您选择的CPU模式：${GOVERNOR}"
				echo
				cpupower_add
			else
				echo "您的CPU不支持该模式！"
				cpupower
			fi
		fi
	done
}

cpu_governor_apply(){
	local governor="$1" policy
	[[ "$governor" =~ ^[a-z]+$ ]] || return 1
	for policy in /sys/devices/system/cpu/cpufreq/policy*; do
		[ -d "$policy" ] || continue
		grep -qw "$governor" "$policy/scaling_available_governors" || return 1
	done
	for policy in /sys/devices/system/cpu/cpufreq/policy*; do
		[ -d "$policy" ] || continue
		printf '%s\n' "$governor" > "$policy/scaling_governor" || return 1
	done
}
cpupower_add(){
	cpu_governor_apply "$GOVERNOR" || { TIME r "电源模式设置失败。"; return 1; }
	install_runtime || return 1
	printf '%s\n' "$GOVERNOR" > /etc/default/pve-script-governor
	chmod 600 /etc/default/pve-script-governor
	cat > /etc/systemd/system/pve-script-governor.service <<'EOF'
# Managed by pve.sh
[Unit]
Description=Apply CPU governor configured by pve.sh
After=systemd-modules-load.service
[Service]
Type=oneshot
ExecStart=/bin/bash /usr/local/lib/pve-script/runtime.sh --apply-governor
RemainAfterExit=yes
[Install]
WantedBy=multi-user.target
EOF
	systemctl daemon-reload && systemctl enable pve-script-governor.service && systemctl restart pve-script-governor.service
	TIME y "只管理专属systemd服务；旧版CPU Power Mode crontab若存在，请核查并移除以免冲突。"
	pause
}
cpupower_del(){
	systemctl disable --now pve-script-governor.service >/dev/null 2>&1 || true
	rm -f /etc/default/pve-script-governor /etc/systemd/system/pve-script-governor.service
	systemctl daemon-reload
	TIME g "已取消脚本电源模式开机服务；当前模式保持不变，重启后使用系统默认。"
}
#--------------设置CPU电源模式----------------


#--------------CPU、主板、硬盘温度显示----------------

# 选择要注入 PVE 节点状态面板的监控模块，支持空格勾选、回车确认
select_temp_features(){
	local features=(CPU_POWER CPU_FREQ CPU_TEMP CORE_TEMP BOARD_TEMP CORE_FREQ NVME SATA)
	local labels=("CPU功耗" "CPU频率" "CPU温度（CPU Package / Tdie）" "核心温度（全部核心）" "主板温度" "核心频率" "NVME盘" "SATA盘")
	local align_labels=("左侧" "居中" "右侧")
	local -a selected=(1 1 1 0 1 0 1 0)
	local align_cursor=2 align_index=2 align_row
	local cursor=0 count=${#features[@]} total_rows=$(( ${#features[@]} + 1 + ${#align_labels[@]} )) i key rest feature feature_choice
	local align_choice
	for feature in "${features[@]}"; do eval "TEMP_${feature}=0"; done

	if [ ! -t 0 ]; then
		printf '选择要显示的项目，可多选并用逗号分隔（1-8，直接回车使用默认12357）：'
		read -r feature_choice || feature_choice=12357
		feature_choice=${feature_choice:-12357}
		for i in "${!features[@]}"; do
			[[ "$feature_choice" == *$((i+1))* ]] && printf -v "TEMP_${features[$i]}" 1
		done
	else
		printf '选择要显示的项目（空格勾选/取消，回车确认）：\n'
		printf '\033[?25l'
		while :; do
			for i in "${!features[@]}"; do
				local mark='[ ]' pointer='  '
				[ "${selected[$i]}" = 1 ] && mark='[x]'
				[ "$i" = "$cursor" ] && pointer='>'
				printf '\033[K%s %s %d. %s\n' "$pointer" "$mark" "$((i+1))" "${labels[$i]}"
			done
			printf '\033[K  对齐方式：\n'
			for i in "${!align_labels[@]}"; do
				align_row=$((count + 1 + i))
				local mark='( )' pointer='  '
				[ "$i" = "$align_index" ] && mark='(*)'
				[ "$align_row" = "$cursor" ] && pointer='>'
				printf '\033[K%s %s %s\n' "$pointer" "$mark" "${align_labels[$i]}"
			done
			printf '\033[K  ↑↓/j/k 移动，空格勾选/选择对齐，回车确认，q 取消\n'
			IFS= read -rsn1 key || key=''
			if [ "$key" = $'\x1b' ]; then
				IFS= read -rsn2 -t 0.05 rest || rest=''
				key+="$rest"
			fi
			case "$key" in
				$'\x1b[A'|k)
					if ((cursor > 0)); then cursor=$((cursor - 1)); ((cursor == count)) && cursor=$((count - 1)); fi
				;;
				$'\x1b[B'|j)
					if ((cursor < total_rows - 1)); then cursor=$((cursor + 1)); ((cursor == count)) && cursor=$((count + 1)); fi
				;;
				' ')
					if ((cursor < count)); then
						selected[$cursor]=$((1 - selected[$cursor]))
					else
						align_index=$((cursor - count - 1))
					fi
				;;
				$'\x1b[D'|h)
					if ((cursor > count)); then align_index=$((cursor - count - 1)); ((align_index > 0)) && ((align_index--)); cursor=$((count + 1 + align_index)); fi
				;;
				$'\x1b[C'|l)
					if ((cursor > count)); then align_index=$((cursor - count - 1)); ((align_index < ${#align_labels[@]} - 1)) && ((align_index++)); cursor=$((count + 1 + align_index)); fi
				;;
				''|$'\r'|$'\n') break ;;
				q|Q)
					printf '\033[?25h\n'
					TIME r "已取消选择。"
					return 1
				;;
			esac
			printf '\033[%dA\033[J' $((total_rows + 1))
		done
		printf '\033[?25h'
		for i in "${!features[@]}"; do
			[ "${selected[$i]}" = 1 ] && printf -v "TEMP_${features[$i]}" 1
		done
		case "$align_index" in
			0) ALIGN_MODE=left ;;
			1) ALIGN_MODE=center ;;
			*) ALIGN_MODE=right ;;
		esac
	fi
	local flags=""
	for feature in "${features[@]}"; do
		eval "flags+=\$TEMP_${feature}"
	done
	if [ "$flags" = "${flags//1/}" ]; then
		TIME r "没有选择有效项目。"
		return 1
	fi
	if [ ! -t 0 ]; then
		printf '选择显示对齐方式：1. 左侧  2. 居中  3. 右侧（默认）\n'
		while :; do
			printf '请输入编号 [默认3]：'
			read -r align_choice || align_choice=3
			align_choice=${align_choice:-3}
			case "$align_choice" in
				1|left|l|L) ALIGN_MODE=left; break ;;
				2|center|c|C) ALIGN_MODE=center; break ;;
				3|right|r|R) ALIGN_MODE=right; break ;;
				*) TIME r "请输入 1、2 或 3。" ;;
			esac
		done
	fi
}

# 安装工具
cpu_add()(
	local injection_complete=0
	select_temp_features || return 1

nodes="/usr/share/perl5/PVE/API2/Nodes.pm"
pvemanagerlib="/usr/share/pve-manager/js/pvemanagerlib.js"

pvever=$(pveversion | awk -F"/" '{print $2}')
echo pve版本$pvever

# 温度注入使用版本化原文件备份；不覆盖或删除历史备份
if [ "$EUID" -ne 0 ]; then TIME r "请使用 root 执行。"; return 1; fi
for target in "$nodes" "$pvemanagerlib"; do
	if [ ! -f "$target" ]; then TIME r "缺少 PVE 文件：$target"; return 1; fi
done
if [ -e "$nodes.$pvever.bak" ] || [ -e "$pvemanagerlib.$pvever.bak" ]; then
	TIME y "检测到温度功能备份，可能已注入或正在等待恢复；为避免重复修改，已停止。请先使用选项5恢复。"
	return 1
fi
if ! grep -q 'PVE::pvecfg::version_text' "$nodes" || ! grep -q 'pveversion' "$pvemanagerlib"; then
	TIME r "未找到预期的 PVE 注入锚点，文件版本可能不兼容。"
	return 1
fi
cp -a "$nodes" "$nodes.$pvever.bak" || return 1
cp -a "$pvemanagerlib" "$pvemanagerlib.$pvever.bak" || { rm -f "$nodes.$pvever.bak"; return 1; }
trap 'if [ "$injection_complete" != 1 ]; then cp -a "$nodes.$pvever.bak" "$nodes"; cp -a "$pvemanagerlib.$pvever.bak" "$pvemanagerlib"; TIME r "注入未完成，已恢复原文件（备份保留）。"; fi; [ -z "${tmpf:-}" ] || rm -f "$tmpf"' EXIT

# 按需安装，已有依赖时不刷新软件源。
packages=(lm-sensors nvme-cli sysstat linux-cpupower smartmontools python3)
local -a missing=()
for package in "${packages[@]}"; do
	dpkg-query -W -f='${Status}' "$package" 2>/dev/null | grep -q 'install ok installed' || missing+=("$package")
done
if ((${#missing[@]})); then
	apt_update_with_report || TIME y "源更新存在错误，使用可用索引尝试安装；不会关闭签名验证。"
	apt-get install -y "${missing[@]}" || return 1
fi
install=ok


modprobe msr 2>/dev/null || true
modprobe msr && echo msr > /etc/modules-load.d/turbostat-msr.conf


# 软件包安装完成
if [ "$install" == "ok" ]; then
    echo 软件包安装完成，检测硬件信息
sensors-detect --auto > /tmp/sensors
drivers=`sed -n '/Chip drivers/,/\#----cut here/p' /tmp/sensors|sed '/Chip /d'|sed '/cut/d'`
if [ `echo $drivers|wc -w` = 0 ];then
    echo 没有找到任何驱动，似乎你的系统不支持或驱动安装失败。
    pause
    menu
else
    for i in $drivers
    do
        modprobe $i
        if [ `grep $i /etc/modules|wc -l` = 0 ];then
            echo $i >> /etc/modules
        fi
    done
    sensors
    sleep 3
    echo 驱动信息配置成功。
fi
[[ -e /etc/init.d/kmod ]] && /etc/init.d/kmod start
rm /tmp/sensors
# 驱动信息配置完成
fi

echo "准备修改PVE节点状态面板"
# 生成系统变量
tmpf=$(mktemp) || { TIME r "无法创建临时文件。"; return 1; }
if [ "$TEMP_CPU_POWER" -eq 1 ] || [ "$TEMP_CPU_FREQ" -eq 1 ] || [ "$TEMP_CPU_TEMP" -eq 1 ] || [ "$TEMP_CORE_TEMP" -eq 1 ] || [ "$TEMP_BOARD_TEMP" -eq 1 ] || [ "$TEMP_CORE_FREQ" -eq 1 ]; then
cat > "$tmpf" << 'EOF'
EOF
	{ [ "$TEMP_CPU_TEMP" -eq 1 ] || [ "$TEMP_CORE_TEMP" -eq 1 ] || [ "$TEMP_BOARD_TEMP" -eq 1 ]; } && cat >> "$tmpf" << 'EOF'
        $res->{thermalstate} = `sensors`;
EOF
	if [ "$TEMP_CPU_FREQ" -eq 1 ] || [ "$TEMP_CORE_FREQ" -eq 1 ]; then cat >> "$tmpf" << 'EOF'
        $res->{cpusensors} = `grep MHz /proc/cpuinfo; LC_ALL=C lscpu | grep MHz`;
EOF
	fi
	[ "$TEMP_CPU_POWER" -eq 1 ] && cat >> "$tmpf" << 'EOF'
        my $powermode = `cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_governor && turbostat -S -q -s PkgWatt -i 0.1 -n 1 -c package | grep -v PkgWatt`;
        $res->{cpupower} = $powermode;
EOF
fi
if [ "$TEMP_SATA" -eq 1 ]; then
cat >> "$tmpf" << 'EOF'
        $res->{hdd_temperatures} = `for disk in /dev/sd[a-z]; do if [ -b \$disk ]; then echo "===\$disk==="; smartctl -a \$disk; fi; done | grep -E "===|Device Model|Model Family|User Capacity|Power_On_Hours|Temperature"`;
EOF
fi


# NVME磁盘变量
if [ "$TEMP_NVME" -eq 1 ]; then
for i in {0..9}; do
    for dev in "/dev/nvme${i}" "/dev/nvme${i}n1"; do
        if [ -b "$dev" ]; then
            echo "检测到NVME磁盘: $dev" >&2
            cat >> $tmpf << EOF

        my \$nvme${i}_temperatures = \`smartctl -a $dev | grep -E "Model Number|(?=Total|Namespace)[^:]+Capacity|Temperature:|Available Spare:|Percentage|Data Unit|Power Cycles|Power On Hours|Unsafe Shutdowns|Integrity Errors"\`;
        my \$nvme${i}_io = \`iostat -d -x -k 1 1 | grep -E "^${dev##*/}"\`;
        \$res->{nvme${i}_status} = \$nvme${i}_temperatures . \$nvme${i}_io;

EOF
            break
        fi
    done
done
fi

###################  修改node.pm   ##########################
echo 修改node.pm：
echo 找到关键字 PVE::pvecfg::version_text 的行号并跳到下一行
# 显示匹配的行
ln=$(expr $(sed -n -e '/PVE::pvecfg::version_text/=' $nodes) + 1)
echo "匹配的行号：" $ln

echo 修改结果：
	if ! sed -i "${ln}r $tmpf" "$nodes"; then
		cp -a "$nodes.$pvever.bak" "$nodes"
		cp -a "$pvemanagerlib.$pvever.bak" "$pvemanagerlib"
		rm -f "$tmpf"
		TIME r "节点 API 注入失败，已恢复原文件。"
		return 1
	fi



###################  修改pvemanagerlib.js   ##########################
tmpf=$(mktemp) || { TIME r "无法创建临时文件。"; return 1; }
touch $tmpf
cat > $tmpf << 'EOF'

		{
	          itemId: 'CPUW',
	          colspan: 2,
	          printBar: false,
	          title: gettext('CPU功耗'),
	          textField: 'cpupower',
		          renderer:function(value){
				  const lines = String(value || '').trim().split(/\n/).filter(Boolean);
				  const mode = lines[0] || '未知';
				  const wattMatch = lines.slice(1).join(' ').match(/[0-9]+(?:\.[0-9]+)?/);
				  const watts = wattMatch ? wattMatch[0] : '未知';
				  return `CPU电源模式: <strong>${mode}</strong> | CPU功耗: <strong>${watts} W</strong>`;
		            }
		},

		{
	          itemId: 'MHz',
	          colspan: 2,
	          printBar: false,
	          title: gettext('CPU频率'),
	          textField: 'cpusensors',
		          renderer:function(value){
				  const formatFreq = mhz => {
				      const n = Number(mhz);
				      if (!isFinite(n) || n <= 0) return '未知';
				      if (n < 1220) return `${n.toFixed(0)} MHz`;
				      return `${(n / 1000).toFixed(2).replace(/\.?0+$/, '')} GHz`;
				  };
				  const frequencies = [...String(value || '').matchAll(/^cpu MHz\s*:\s*([\d.]+)/gmi)].map(match => Number(match[1]));
				  const minMatch = String(value || '').match(/CPU min MHz\s*:\s*([\d.]+)/i);
				  const maxMatch = String(value || '').match(/CPU max MHz\s*:\s*([\d.]+)/i);
				  const live = frequencies.length ? formatFreq(frequencies[0]) : '未知';
				  return `CPU实时: <strong>${live}</strong> | 最小: ${minMatch ? formatFreq(minMatch[1]) : '未知'} | 最大: ${maxMatch ? formatFreq(maxMatch[1]) : '未知'}`;
	            }
		},
		
		{
	          itemId: 'thermal',
	          colspan: 2,
	          printBar: false,
	          title: gettext('CPU温度'),
	          textField: 'thermalstate',
		          renderer: function(value) {
				  value = String(value || '');
				  const temps = [];
				  const packageMatch = value.match(/(?:Package|SoC)\s*(?:id \d+)?.*?\+\s*([\d.]+)/i);
				  const tdieMatch = value.match(/(?:Tdie|Tctl).*?\+\s*([\d.]+)/i);
				  const k10tempMatch = value.match(/k10temp-pci-\w+\n[^+]*\+\s*([\d.]+)/);
				  const cpuTemp = packageMatch || tdieMatch || k10tempMatch;
				  if (cpuTemp) {
				      temps.push(`CPU温度: <strong>${cpuTemp[1]}℃</strong>`);
				  }
				  const intelIgpuMatch = value.match(/(?:GFX|Graphics).*?\+\s*([\d.]+)/i);
				  const amdIgpuMatch = value.match(/(?:junction|edge).*?\+\s*([\d.]+)/i);
				  if (intelIgpuMatch) {
				      temps.push(`核显: ${intelIgpuMatch[1]}℃`);
				  } else if (amdIgpuMatch) {
				      temps.push(`核显: ${amdIgpuMatch[1]}℃`);
				  }
				  return temps.join(' | ') || '未获取到CPU温度信息';
	          }
		},

		{
	          itemId: 'coretemp',
	          colspan: 2,
	          printBar: false,
	          title: gettext('核心温度'),
	          textField: 'thermalstate',
		          renderer: function(value) {
				  value = String(value || '');
				  const coreTemps = [];
				  for (const coreMatch of value.matchAll(/(?:Core\s*\d+|Core\d+).*?\+\s*([\d.]+)/gi)) {
				      const coreNumberMatch = coreMatch[0].match(/Core\s*(\d+)/i);
				      const coreNum = coreNumberMatch ? parseInt(coreNumberMatch[1], 10) + 1 : coreTemps.length + 1;
				      coreTemps.push(`核心${coreNum}: <strong>${coreMatch[1]}℃</strong>`);
				  }
				  if (coreTemps.length === 0) {
				      const fallback = value.match(/(?:Tdie|Tctl).*?\+\s*([\d.]+)/i) || value.match(/k10temp-pci-\w+\n[^+]*\+\s*([\d.]+)/);
				      if (fallback) {
				          coreTemps.push(`CPU温度: <strong>${fallback[1]}℃</strong>`);
				      }
				  }
				  if (coreTemps.length === 0) return '未获取到核心温度信息';
				  const groupedTemps = [];
				  for (let i = 0; i < coreTemps.length; i += 4) {
				      groupedTemps.push(coreTemps.slice(i, i + 4).join(' | '));
				  }
				  return groupedTemps.join('<br>');
	          }
		},

		{
	          itemId: 'boardtemp',
	          colspan: 2,
	          printBar: false,
	          title: gettext('主板温度'),
	          textField: 'thermalstate',
		          renderer: function(value) {
				  value = String(value || '');
				  const boardTempMatch = value.match(/(?:temp1|motherboard|sys).*?\+\s*([\d.]+)/i);
				  return boardTempMatch ? `主板: <strong>${boardTempMatch[1]}℃</strong>` : '未获取到主板温度信息';
	          }
		},

		{
	          itemId: 'HEXIN',
	          colspan: 2,
	          printBar: false,
	          title: gettext('核心频率'),
	          textField: 'cpusensors',
			  renderer: function(value) {
				  const frequencies = [...String(value || '').matchAll(/^cpu MHz\s*:\s*([\d.]+)/gmi)];
				  if (frequencies.length === 0) return '无法获取CPU频率信息';
				  const groupedFreqs = [];
				  for (let i = 0; i < frequencies.length; i += 4) {
				      groupedFreqs.push(frequencies.slice(i, i + 4).map((match, offset) => `核心${i + offset + 1}: <strong>${Number(match[1]).toFixed(0)} MHz</strong>`).join(' | '));
				  }
				  return groupedFreqs.join('<br>');
	           }
		},
		
		/* 检测不到相关参数的可以注释掉---需要的注释本行即可
		// 风扇转速
	          colspan: 2,
	          printBar: false,
	          title: gettext('CPU风扇'),
	          textField: 'thermalstate',
	          renderer:function(value){
				  const fan1 = value.match(/fan1:.*?\ ([\d.]+) R/)[1];
				  const fan2 = value.match(/fan2:.*?\ ([\d.]+) R/)[1];
				  if (fan1 === "0") {
				    fan11 = "停转";
				  } else {
				    fan11 = fan1 + " RPM";
				  }
				  if (fan2 === "0") {
				    fan22 = "停转";
				  } else {
				    fan22 = fan2 + " RPM";
				  }
				  return `CPU风扇: ${fan11} | 系统风扇: ${fan22}`
	            }
		},
		检测不到相关参数的可以注释掉---需要的注释本行即可  */

EOF

# NVME硬盘温度
if [ "$TEMP_NVME" -eq 1 ]; then
for i in {0..9}; do
    for dev in "/dev/nvme${i}" "/dev/nvme${i}n1"; do
        if [ -b "$dev" ]; then
            echo "添加NVME磁盘: $dev" >&2
            cat >> $tmpf << EOF
		{
		    itemId: 'nvme${i}-status',
		    colspan: 2,
		    printBar: false,
		    title: gettext('NVME盘'),
		    textField: 'nvme${i}_status',
			    renderer:function(value){
				  value = String(value || '');
				  if (value.length > 0) {
				  if (!value.trim()) return '提示: 未安装 NVME 或已直通 NVME 控制器！';
				  value = value.replace(/Â/g, '');
		            let data = [];
		            let nvmeNumber = -1;
		            let nvmes = value.matchAll(/(^(?:Model|Total|Temperature:|Available Spare:|Percentage|Data|Power|Unsafe|Integrity Errors|nvme)[\s\S]*)+/gm);
		            for (const nvme of nvmes) {
		             if (/Model Number:/.test(nvme[1])) {
		             nvmeNumber++;
		                data[nvmeNumber] = {
		                    Models: [],
		                    Integrity_Errors: [],
		                    Capacitys: [],
		                    Temperatures: [],
		                    Available_Spares: [],
		                    Useds: [],
		                    Reads: [],
		                    Writtens: [],
		                    Cycles: [],
		                    Hours: [],
		                    Shutdowns: [],
		                    States: [],
		                    r_kBs: [],
		                    r_awaits: [],
		                    w_kBs: [],
		                    w_awaits: [],
		                    utils: []
		                };
		                }
		                if (nvmeNumber < 0) continue;
		                let Models = nvme[1].matchAll(/^Model Number: *([ \S]*)$/gm);
		                for (const Model of Models) {
		                    data[nvmeNumber]['Models'].push(Model[1]);
		                }
		                let Integrity_Errors = nvme[1].matchAll(/^Media and Data Integrity Errors: *([ \S]*)$/gm);
		                for (const Integrity_Error of Integrity_Errors) {
		                    data[nvmeNumber]['Integrity_Errors'].push(Integrity_Error[1]);
		                }
		                let Capacitys = nvme[1].matchAll(/^(?=Total|Namespace)[^:]+Capacity:[^\[]*\[([ \S]*)\]$/gm);
		                for (const Capacity of Capacitys) {
		                    data[nvmeNumber]['Capacitys'].push(Capacity[1]);
		                }
		                let Temperatures = nvme[1].matchAll(/^Temperature: *([\d]*)[ \S]*$/gm);
		                for (const Temperature of Temperatures) {
		                    data[nvmeNumber]['Temperatures'].push(Temperature[1]);
		                }
		                let Available_Spares = nvme[1].matchAll(/^Available Spare: *([\d]*%)[ \S]*$/gm);
		                for (const Available_Spare of Available_Spares) {
		                    data[nvmeNumber]['Available_Spares'].push(Available_Spare[1]);
		                }
		                let Useds = nvme[1].matchAll(/^Percentage Used: *([ \S]*)%$/gm);
		                for (const Used of Useds) {
		                    data[nvmeNumber]['Useds'].push(Used[1]);
		                }
		                let Reads = nvme[1].matchAll(/^Data Units Read:[^\[]*\[([ \S]*)\]$/gm);
		                for (const Read of Reads) {
		                    data[nvmeNumber]['Reads'].push(Read[1]);
		                }
		                let Writtens = nvme[1].matchAll(/^Data Units Written:[^\[]*\[([ \S]*)\]$/gm);
		                for (const Written of Writtens) {
		                    data[nvmeNumber]['Writtens'].push(Written[1]);
		                }
		                let Cycles = nvme[1].matchAll(/^Power Cycles: *([ \S]*)$/gm);
		                for (const Cycle of Cycles) {
		                    data[nvmeNumber]['Cycles'].push(Cycle[1]);
		                }
		                let Hours = nvme[1].matchAll(/^Power On Hours: *([ \S]*)$/gm);
		                for (const Hour of Hours) {
		                    data[nvmeNumber]['Hours'].push(Hour[1]);
		                }
		                let Shutdowns = nvme[1].matchAll(/^Unsafe Shutdowns: *([ \S]*)$/gm);
		                for (const Shutdown of Shutdowns) {
		                    data[nvmeNumber]['Shutdowns'].push(Shutdown[1]);
		                }
		                let States = nvme[1].matchAll(/^nvme\S+(( *\d+\.\d{2}){22})/gm);
		                for (const State of States) {
		                    data[nvmeNumber]['States'].push(State[1]);
		                    const IO_array = [...State[1].matchAll(/\d+\.\d{2}/g)];
		                    if (IO_array.length > 0) {
		                        data[nvmeNumber]['r_kBs'].push(IO_array[1]);
		                        data[nvmeNumber]['r_awaits'].push(IO_array[4]);
		                        data[nvmeNumber]['w_kBs'].push(IO_array[7]);
		                        data[nvmeNumber]['w_awaits'].push(IO_array[10]);
		                        data[nvmeNumber]['utils'].push(IO_array[21]);
		                    }
		                }
		                let output = '';
		                for (const [i, nvme] of data.entries()) {
		                 if (i > 0) output += '<br><br>';
		                    if (nvme.Models.length > 0) {
		                        output += \`<strong>\${nvme.Models[0]}</strong>\`;
		                        if (nvme.Integrity_Errors.length > 0) {
		                         for (const nvmeIntegrity_Error of nvme.Integrity_Errors) {
		                         if (nvmeIntegrity_Error != 0) {
		                         output += \`(\`;
		                         output += \`0E: \${nvmeIntegrity_Error}-故障！\`;
		                         if (nvme.Available_Spares.length > 0) {
		                         output += ', ';
		                         for (const Available_Spare of nvme.Available_Spares) {
		                         output += \`备用空间: \${Available_Spare}\`;
		                         }
		                         }
		                         output += \`)\`;
		                         }
		                         }
		                        }
		                        output += '<br>';
		                        }
		                    if (nvme.Capacitys.length > 0) {
		                        for (const nvmeCapacity of nvme.Capacitys) {
		                            output += \`容量: \${nvmeCapacity.replace(/ |,/gm, '')}\`;
		                        }
		                    }
		                    if (nvme.Useds.length > 0) {
		                        output += ' | ';
		                        for (const nvmeUsed of nvme.Useds) {
		                            output += \`寿命: <strong>\${100-Number(nvmeUsed)}%</strong>\` ;
		                            if (nvme.Reads.length > 0) {
		                                output += '(';
		                                for (const nvmeRead of nvme.Reads) {
		                                    output += \`已读\${nvmeRead.replace(/ |,/gm, '')}\`;
		                                    output += ')';
		                                }
		                            }
		                            if (nvme.Writtens.length > 0) {
		                                output = output.slice(0, -1);
		                                output += ', ';
		                                for (const nvmeWritten of nvme.Writtens) {
		                                    output += \`已写\${nvmeWritten.replace(/ |,/gm, '')}\`;
		                                }
		                                output += ')';
		                            }
		                        }
		                    }
		                    if (nvme.Temperatures.length > 0) {
		                        output += ' | ';
		                        for (const nvmeTemperature of nvme.Temperatures) {
		                            output += \`温度: <strong>\${nvmeTemperature}°C</strong>\`;
		                        }
		                    }
		                    if (nvme.States.length > 0) {
		                        if (nvme.Models.length > 0) {
		                            output += '\n';
		                        }
		                        output += 'I/O: ';
		                        if (nvme.r_kBs.length > 0 || nvme.r_awaits.length > 0) {
		                            output += '读-';
		                            if (nvme.r_kBs.length > 0) {
		                                for (const nvme_r_kB of nvme.r_kBs) {
		                                    var nvme_r_mB = \`\${nvme_r_kB}\` / 1024;
		                                    nvme_r_mB = nvme_r_mB.toFixed(2);
		                                    output += \`速度\${nvme_r_mB}MB/s\`;
		                                }
		                            }
		                            if (nvme.r_awaits.length > 0) {
		                                for (const nvme_r_await of nvme.r_awaits) {
		                                    output += \`, 延迟\${nvme_r_await}ms /\` ;
		                                }
		                            }
		                        }
		                        if (nvme.w_kBs.length > 0 || nvme.w_awaits.length > 0) {
		                            output += '写-';
		                            if (nvme.w_kBs.length > 0) {
		                                for (const nvme_w_kB of nvme.w_kBs) {
		                                    var nvme_w_mB = \`\${nvme_w_kB}\` / 1024;
		                                    nvme_w_mB = nvme_w_mB.toFixed(2);
		                                    output += \`速度\${nvme_w_mB}MB/s\`;
		                                }
		                            }
		                            if (nvme.w_awaits.length > 0) {
		                                for (const nvme_w_await of nvme.w_awaits) {
		                                    output += \`, 延迟\${nvme_w_await}ms |\` ;
		                                }
		                            }
		                        }
		                        if (nvme.utils.length > 0) {
		                            for (const nvme_util of nvme.utils) {
		                                output += \`负载\${nvme_util}%\`;
		                            }
		                        }
		                    }
		                        if (nvme.Cycles.length > 0) {
		                            output += '\n';
		                            for (const nvmeCycle of nvme.Cycles) {
		                                output += \`通电: \${nvmeCycle.replace(/ |,/gm, '')}次\`;
		                            }
		                            if (nvme.Shutdowns.length > 0) {
		                                output += ', ';
		                                for (const nvmeShutdown of nvme.Shutdowns) {
		                                    output += \`不安全断电\${nvmeShutdown.replace(/ |,/gm, '')}次\`;
		                                    break
		                                }
		                            }
		                            if (nvme.Hours.length > 0) {
		                                output += ', ';
		                                for (const nvmeHour of nvme.Hours) {
		                                    output += \`累计\${nvmeHour.replace(/ |,/gm, '')}小时\`;
		                                }
		                            }
		                        }
		                    //output = output.slice(0, -3);
		                }
		                return output.replace(/\n/g, '<br>');
		            }
		            return output;
		        } else {
		            return \`提示: 未安装 NVME 或已直通 NVME 控制器！\`;
		        }
		    }
		},

EOF
            break
        fi
    done
done
fi


# SATA硬盘温度
if [ "$TEMP_SATA" -eq 1 ]; then
cat >> $tmpf << 'EOF'

		{
		    itemId: 'hdd-temperatures',
		    colspan: 2,
		    printBar: false,
		    title: gettext('SATA盘'),
		    textField: 'hdd_temperatures',
		    renderer: function(value) {
		        if (!value || value.length === 0) {
		            return '提示: 未安装硬盘或已直通硬盘控制器';
		        }

		        var diskBlocks = value.split(/===(?=\/dev\/sd)/g);
		        var outputs = [];

		        for (var i = 0; i < diskBlocks.length; i++) {
		            var blockText = diskBlocks[i].trim();
		            if (!blockText) continue;

		            var devMatch = blockText.match(/^\/dev\/(sd[a-z])===/);
		            var devName = devMatch ? devMatch[1] : 'unknown';
		            
		            var model = '';
		            var capacity = '';
		            var hours = '';
		            var temp = '';

		            var lines = blockText.split('\n');
		            for (var j = 0; j < lines.length; j++) {
		                var line = lines[j];
		                if (/Device Model:|Model Family:/i.test(line)) {
		                    model = (line.split(':').slice(1).join(':') || '').trim();
		                } else if (/User Capacity:/i.test(line)) {
		                    var capMatch = line.match(/\[([^\]]+)\]/);
		                    capacity = capMatch ? capMatch[1] : (line.split(':').slice(1).join(':') || '').trim();
		                } else if (/Power_On_Hours/i.test(line)) {
		                    var hoursMatch = line.match(/\s-\s+(\d+)/);
		                    if (hoursMatch) hours = hoursMatch[1];
		                } else if (/Temperature/i.test(line)) {
		                    var tempMatch = line.match(/^\s*(194|190)\s+.*?\s-\s+(\d+)/);
		                    if (tempMatch && (tempMatch[1] === '194' || !temp)) {
		                        temp = tempMatch[2];
		                    }
		                }
		            }

		            if (!model) model = "未知型号 SATA 盘 (" + devName + ")";

		            var info = "<strong>[" + devName.toUpperCase() + "] " + model + "</strong><br>";
		            info += "容量: " + (capacity || '未知');
		            if (hours) info += " | 已通电: " + hours + "小时";
		            if (temp) info += " | 温度: <strong>" + temp + "°C</strong>";
		            else info += " | 温度: 未能获取";

		            outputs.push(info);
		        }

		        return outputs.length ? outputs.join('<br><br>') : '提示: 未能识别到有效SATA硬盘数据';
		    }
		},

EOF
fi

# 按完整顶层对象过滤，避免留下孤立的左花括号；为注入项添加对齐设置。
python3 - "$tmpf" "$TEMP_CPU_POWER" "$TEMP_CPU_FREQ" "$TEMP_CPU_TEMP" "$TEMP_CORE_TEMP" "$TEMP_BOARD_TEMP" "$TEMP_CORE_FREQ" "${ALIGN_MODE:-right}" <<'PY'
import pathlib, re, sys
p = pathlib.Path(sys.argv[1])
text = p.read_text()
flags = dict(zip(('CPUW', 'MHz', 'thermal', 'coretemp', 'boardtemp', 'HEXIN'), map(int, sys.argv[2:8])))
mode = sys.argv[8] if len(sys.argv) > 8 and sys.argv[8] in ('left', 'center', 'right') else 'right'
css = '.pve-script-align{display:flex;align-items:baseline;}.pve-script-align>.left-aligned{float:none;flex:0 0 auto;}.pve-script-align>.right-aligned{float:none;flex:1 1 auto;min-width:0;margin-left:8px;}.pve-script-align-left>.right-aligned{text-align:left;}.pve-script-align-center>.right-aligned{text-align:center;}.pve-script-align-right>.right-aligned{text-align:right;}'
listener = """\t\t\tlisteners: {
\t\t\t\tafterrender: function(cmp) {
\t\t\t\t\tvar styleId = 'pve-script-align-style';
\t\t\t\t\tif (!document.getElementById(styleId)) {
\t\t\t\t\t\tvar style = document.createElement('style');
\t\t\t\t\t\tstyle.id = styleId;
\t\t\t\t\t\tstyle.textContent = '""" + css + """';
\t\t\t\t\t\tdocument.head.appendChild(style);
\t\t\t\t\t}
\t\t\t\t\tvar label = cmp.getComponent('label');
\t\t\t\t\tif (label && label.getEl()) {
\t\t\t\t\t\tlabel.getEl().addCls('pve-script-align');
\t\t\t\t\t\tlabel.getEl().addCls('pve-script-align-""" + mode + """');
\t\t\t\t\t}
\t\t\t\t},
\t\t\t},
"""
def process(m):
    block = m[0]
    item = re.search(r"itemId:\s*'([^']+)'", block)
    if item and not flags.get(item[1], 1):
        return ''
    return block[:4] + listener + block[4:]
text = re.sub(r'(?m)^\t\t\{\n.*?^\t\t\},\n', process, text, flags=re.S)
p.write_text(text)
PY

echo 找到关键字pveversion的行号
# 显示匹配的行
ln=$(sed -n '/pveversion/,+10{/},/{=;q}}' $pvemanagerlib)
[[ "$ln" =~ ^[0-9]+$ ]] || { TIME r "找不到唯一面板注入位置。"; return 1; }
echo "匹配的行号pveversion：" "$ln"

echo 修改结果：
sed -i "${ln}r $tmpf" "$pvemanagerlib" || return 1
# 显示修改结果
# sed -n '/pveversion/,+30p' $pvemanagerlib
rm $tmpf


echo 设置节点状态面板自适应高度
# 固定 height 会在多磁盘、文字换行或浏览器缩放时裁切内容。
# 改为 minHeight 保留 PVE 默认最小高度，同时允许面板由内容自然撑开。
sed -i -r '/widget\.pveNodeStatus/,+5{s/^([[:space:]]*)height:[[:space:]]*[0-9]+,/\1minHeight: 350,/}' $pvemanagerlib

# 布局修改仅作用于节点面板，避免固定偏移写入其他组件。


# 对候选文件先检查再提交，失败由 EXIT trap 恢复原文件。
if ! perl -c "$nodes"; then return 1; fi
if command -v node >/dev/null 2>&1; then node --check "$pvemanagerlib" || return 1; fi
systemctl restart pveproxy.service || return 1
injection_complete=1
trap - EXIT
rm -f "$tmpf"
echo "请刷新浏览器缓存shift+f5"


)

# 删除工具
cpu_del(){

nodes="/usr/share/perl5/PVE/API2/Nodes.pm"
pvemanagerlib="/usr/share/pve-manager/js/pvemanagerlib.js"

pvever=$(pveversion | awk -F"/" '{print $2}')
echo pve版本$pvever
if [ -f "$nodes.$pvever.bak" ] && [ -f "$pvemanagerlib.$pvever.bak" ]; then
	if cmp -s "$nodes" "$nodes.$pvever.bak" && cmp -s "$pvemanagerlib" "$pvemanagerlib.$pvever.bak"; then
		rm -f "$nodes.$pvever.bak" "$pvemanagerlib.$pvever.bak"
		TIME y "备份文件与当前文件一致，未发现注入内容。"
	else
		read -r -p "恢复 PVE 原始节点文件与面板文件？当前自定义改动将被备份后替换 [y/N]：" restore_confirm
		if [[ "$restore_confirm" != [yY] ]]; then return 1; fi
		cp -a "$nodes" "$nodes.$pvever.before-restore.bak" || return 1
		cp -a "$pvemanagerlib" "$pvemanagerlib.$pvever.before-restore.bak" || return 1
		if cp -a "$nodes.$pvever.bak" "$nodes" && cp -a "$pvemanagerlib.$pvever.bak" "$pvemanagerlib"; then
			rm -f "$nodes.$pvever.bak" "$pvemanagerlib.$pvever.bak"
			TIME g "已恢复 PVE 原始文件；修改前版本保留为 *.before-restore.bak。"
		else
			cp -a "$nodes.$pvever.before-restore.bak" "$nodes"
			cp -a "$pvemanagerlib.$pvever.before-restore.bak" "$pvemanagerlib"
			TIME r "恢复失败，已回滚当前文件。"
			return 1
		fi
	fi
	systemctl restart pveproxy.service
	return 0
fi
TIME r "未找到完整且匹配当前 PVE 版本的备份；未改动文件。"


}

#--------------CPU、主板、硬盘温度显示----------------


#--------------一键卸载旧内核----------------
remove_kernel(){

YW="\033[33m"
GN="\033[1;92m"
RD="\033[01;31m"
CL="\033[m"

echo -e "${RD}此操作非常危险，风险自行承担！！！${CL}"
echo -e "${RD}操作不当会引起系统崩溃，请知悉！${CL}"
echo -e "${RD}底层内核是无法卸载的！！！${CL}"

current_kernel=$(uname -r)
available_kernels=$(dpkg --list | grep 'kernel-.*-pve' | awk '{print $2}' | grep -v "$current_kernel" | sort -V)

if [ -z "$available_kernels" ]; then
  echo -e "${GN}未检测到旧内核，当前内核: ${current_kernel}${CL}"
  exit 0
fi

echo -e "${YW}可供移除的内核:${CL}"
echo "$available_kernels" | nl -w 2 -s '. '

echo -e "\n${YW}选择要删除的内核（以逗号分隔，例如 1,2）:${CL}"
read -r selected

# Parse selection
IFS=',' read -r -a selected_indices <<<"$selected"
kernels_to_remove=()

for index in "${selected_indices[@]}"; do
  kernel=$(echo "$available_kernels" | sed -n "${index}p")
  if [ -n "$kernel" ]; then
    kernels_to_remove+=("$kernel")
  fi
done

if [ ${#kernels_to_remove[@]} -eq 0 ]; then
  echo -e "${RD}未做出有效选择，退出。${CL}"
  exit 1
fi

# Confirm removal
echo -e "${YW}待移除的内核:${CL}"
printf "%s\n" "${kernels_to_remove[@]}"
read -rp "继续删除吗？(y/n): " confirm
if [[ "$confirm" != "y" ]]; then
  echo -e "${RD}已中止${CL}"
  exit 1
fi

# Remove kernels
for kernel in "${kernels_to_remove[@]}"; do
  echo -e "${YW}移除 $kernel...${CL}"
  if apt-get purge -y "$kernel" >/dev/null 2>&1; then
    echo -e "${GN}已成功移除: $kernel${CL}"
  else
    echo -e "${RD}删除失败: $kernel ，检查依赖关系。${CL}"
  fi
done

# Clean up and update GRUB
echo -e "${YW}清理中...${CL}"
apt-get autoremove -y >/dev/null 2>&1 && update-grub >/dev/null 2>&1
echo -e "${GN}清理和 GRUB 更新完成。${CL}"


}

#--------------一键卸载旧内核----------------


# 仅查询 SMART，不触发自检或更改磁盘设置。
disk_health_summary(){
	command -v smartctl >/dev/null || { TIME r "请先安装 smartmontools。"; return 1; }
	local disk type removable output status found=0
	while read -r disk type removable; do
		[[ "$type" == disk && "$removable" == 0 ]] || continue
		found=1
		printf '\n========== %s ==========\n' "$disk"
		output=$(LC_ALL=C timeout 20 smartctl -a "$disk" 2>&1); status=$?
		printf '%s\n' "$output" | grep -E 'Device Model:|Model Number:|Product:|User Capacity:|Total NVM Capacity:|SMART overall-health|SMART Health Status|Temperature:|Current Drive Temperature:|Reallocated_Sector|Current_Pending|Offline_Uncorrectable|Temperature_Celsius|Critical Warning:|Percentage Used:|Media and Data Integrity Errors:|Power On Hours:' || true
		if ((status == 124 || (status & 7) != 0)); then
			TIME y "无法完整读取 SMART（返回码 $status）；不应视为健康，可能为权限/直通/不支持。"
			printf '%s\n' "$output"
		elif ((status != 0)); then
			TIME r "SMART 报告告警（返回码 $status），请核查详细报告。"
		elif ! printf '%s\n' "$output" | grep -qE 'SMART overall-health|SMART Health Status'; then
			TIME y "没有整体健康结论，状态未知。"
		fi
	done < <(lsblk -dnpo NAME,TYPE,RM)
	((found)) || TIME y "未发现可查询的非可移动磁盘。"
}

# 白名单导出不包含运行脚本或 unit 文件，防止导入归档执行任意代码。
config_archive(){
	local action="$1" archive="$2"
	python3 - "$action" "$archive" <<'PY'
import datetime, hashlib, io, json, os, pathlib, shutil, sys, tarfile, tempfile
allowed = {
 'etc/default/pve-script-cpufreq',
 'etc/default/grub.d/99-pve-script-vfio.cfg',
 'etc/modules-load.d/pve-script-vfio.conf',
 'etc/modprobe.d/pve-script-vfio.conf',
}
def valid(n):
    p=pathlib.PurePosixPath(n)
    return not p.is_absolute() and '..' not in p.parts and (n in allowed or (n.startswith('etc/default/pve-script-fans/') and len(p.parts)==4 and p.name.endswith('.conf') and all(c in '0123456789abcdef.conf' for c in p.name)))
def export(dst):
    paths=[pathlib.Path('/'+n) for n in allowed]
    paths+=list(pathlib.Path('/etc/default/pve-script-fans').glob('*.conf'))
    data={str(p)[1:]:p.read_bytes() for p in paths if p.is_file() and not p.is_symlink()}
    manifest={'format':1,'files':{n:hashlib.sha256(b).hexdigest() for n,b in data.items()}}
    with tarfile.open(dst,'w:gz') as t:
        for n,b in {**data,'manifest.json':json.dumps(manifest).encode()}.items():
            i=tarfile.TarInfo(n); i.size=len(b); i.mode=0o600; t.addfile(i,io.BytesIO(b))
    os.chmod(dst,0o600)
    print('已导出：'+dst)
try:
    action,path=sys.argv[1:]
    if action=='export':
        export(path); sys.exit()
    with tarfile.open(path,'r:gz') as t:
        members=t.getmembers()
        if len(members)>100 or sum(m.size for m in members)>1024*1024: raise ValueError('归档过大')
        if len({m.name for m in members})!=len(members): raise ValueError('重复文件名')
        if any(not m.isfile() or (m.name!='manifest.json' and not valid(m.name)) for m in members): raise ValueError('非白名单文件或链接')
        blobs={m.name:t.extractfile(m).read() for m in members}
    manifest=json.loads(blobs.pop('manifest.json'))
    if manifest.get('format')!=1 or set(manifest['files'])!=set(blobs): raise ValueError('清单不匹配')
    for n,b in blobs.items():
        text=b.decode('utf-8')
        if n=='etc/default/pve-script-cpufreq':
            import re
            if not re.fullmatch(r'[0-9]{1,10} [0-9]{1,10}\n',text): raise ValueError('非法CPU配置')
        elif n.startswith('etc/default/pve-script-fans/'):
            import re
            if not re.fullmatch(r'/sys/[^\n]+\npwm[0-9]+\n[0-9]{1,3}\n',text): raise ValueError('非法风扇配置')
        elif n.endswith('99-pve-script-vfio.cfg'):
            if text not in ('# Managed by pve.sh\nGRUB_CMDLINE_LINUX_DEFAULT="${GRUB_CMDLINE_LINUX_DEFAULT} intel_iommu=on"\n','# Managed by pve.sh\nGRUB_CMDLINE_LINUX_DEFAULT="${GRUB_CMDLINE_LINUX_DEFAULT} amd_iommu=on"\n'): raise ValueError('非法GRUB配置')
        elif n.startswith('etc/modules-load.d/'):
            if text!='# Managed by pve.sh\nvfio\nvfio_iommu_type1\nvfio_pci\n': raise ValueError('非法模块配置')
        elif n.startswith('etc/modprobe.d/'):
            if text!='# Managed by pve.sh; no device IDs are configured by default.\n': raise ValueError('非法VFIO配置')
        if hashlib.sha256(b).hexdigest()!=manifest['files'][n]: raise ValueError('校验失败：'+n)
        target=pathlib.Path('/'+n)
        if any(p.is_symlink() for p in (target,*target.parents)): raise ValueError('目标路径存在符号链接')
        print('/'+n)
    if action=='check': sys.exit()
    backup='/root/pve-script-before-restore-'+datetime.datetime.now().strftime('%Y%m%d-%H%M%S')+'.tar.gz'
    export(backup)
    # 不提取归档路径，只将已校验字节写入白名单目标。
    for n,b in blobs.items():
        target=pathlib.Path('/'+n); target.parent.mkdir(parents=True,exist_ok=True)
        fd,tmp=tempfile.mkstemp(dir=target.parent)
        with os.fdopen(fd,'wb') as f: f.write(b)
        os.chmod(tmp,0o600); os.replace(tmp,target)
    print('配置已恢复。为安全起见未启动服务、未更改GRUB；请在对应菜单检查后应用。')
except Exception as e:
    print('配置操作失败：'+str(e),file=sys.stderr); sys.exit(1)
PY
}
config_menu(){
	local choice archive confirm
	echo "1.导出脚本配置  2.恢复脚本配置  3.恢复APT源原始备份  0.返回"
	read -r -p "选择：" choice || return
	case "$choice" in
	1)
		archive="/root/pve-script-config-$(date +%Y%m%d-%H%M%S).tar.gz"
		config_archive export "$archive"
	;;
	2)
		read -r -p "归档绝对路径：" archive || return
		config_archive check "$archive" || return 1
		read -r -p "将覆盖上述脚本配置（不会启动服务）。输入 RESTORE 确认：" confirm
		[ "$confirm" = RESTORE ] || return
		config_archive restore "$archive"
	;;
	3)
		read -r -p "恢复APT备份会覆盖对应源文件，输入 RESTORE 确认：" confirm
		[ "$confirm" = RESTORE ] && apt_restore_managed
	;;
	esac
}

# 主菜单
menu(){
	cat <<-EOF

`TIME y "    PVE优化脚本 - 2027    "`
┌──────────────────────────────────────────┐
    1. 一键优化PVE(换源、去订阅等)
    2. 配置PCI硬件直通
    3. 设置CPU电源模式
    4. 添加CPU、主板、硬盘温度显示（支持多选）
    5. 删除CPU、主板、硬盘温度显示
    6. 调整CPU主频
    7. 多控制器/多通道风扇调速（临时/永久）
    8. PVE8/9添加ceph-squid源
    9. 一键卸载ceph
    10. 一键卸载旧内核(危险，谨慎操作！)
    11. 硬盘健康状态总览
    12. 配置导出/恢复、APT源恢复
├──────────────────────────────────────────┤
    0. 退出
└──────────────────────────────────────────┘

EOF
	echo -ne " 请选择: [ ]\b\b"
	read -t 60 menuid
	menuid=${menuid:-0}
	case ${menuid} in
	1)
		pve_optimization
		echo
		pause
		menu
	;;
	2)
		hw_passth
		echo
		pause
		menu
	;;
	3)
		cpupower
		echo
		pause
		menu
	;;
	4)
		cpu_add
		echo
		pause
		menu
	;;
	5)
		cpu_del
		echo
		pause
		menu
	;;
	6)
		cpufreq_adjust
		menu
	;;
	7)
		fan_menu
		menu
	;;
	8)
		pve9_ceph
		echo
		pause
		menu
	;;
	9)
		remove_ceph
		echo
		pause
		menu
	;;
	10)
		remove_kernel
		echo
		pause
		menu
	;;
	11)
		disk_health_summary
		pause
		menu
	;;
	12)
		config_menu
		pause
		menu
	;;
	0)
		clear
		exit 0
	;;
	*)
		echo "你的输入无效 ,请重新输入 !!!"
		pause
		menu
	;;
	esac
}
if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
	((EUID == 0)) || { printf '%s\n' '请使用root执行。' >&2; exit 1; }
	case "${1:-}" in
	--apply-cpufreq) cpu_freq_apply_config; exit $? ;;
	--apply-fans) fan_apply_saved; exit $? ;;
	--apply-governor) read -r governor < /etc/default/pve-script-governor && cpu_governor_apply "$governor"; exit $? ;;
	'') menu ;;
	*) printf '%s\n' '未知参数。' >&2; exit 1 ;;
	esac
fi
