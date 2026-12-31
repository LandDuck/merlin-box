#!/bin/bash

#
#  merlin-box - A sing-box + smartdns routing and proxy script solution for ASUSWRT-Merlin routers.
#  Copyright (C) 2026 LandDuck <https://github.com/LandDuck/>
#
#  This program is free software: you can redistribute it and/or modify
#  it under the terms of the GNU General Public License as published by
#  the Free Software Foundation, either version 3 of the License, or
#  (at your option) any later version.
#
#  This program is distributed in the hope that it will be useful,
#  but WITHOUT ANY WARRANTY; without even the implied warranty of
#  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
#  GNU General Public License for more details.
#
#  You should have received a copy of the GNU General Public License
#  along with this program.  If not, see <https://www.gnu.org/licenses/>.
#

# 当前目录
CUR_DIR=$(cd "$(dirname "$0")"; pwd)
# 脚本名称
SCRIPT_NAME="$(basename "$0")"
# 脚本版本
SCRIPT_VERSION="1.1.12"
# PID
PID_FILE="/tmp/merlin-box.pid"
# Server PID
SERVER_PID_FILE="/tmp/merlin-box-server.pid"

# 全局防火墙链名定义
readonly MB_INPUT_CHAIN="MERLINKBOX_INPUT"
readonly MB_DNS_CHAIN="MERLINKBOX_DNS"
readonly MB_PROXY_CHAIN="MERLINKBOX_PROXY"
readonly MB_ONESELF_CHAIN="MERLINKBOX_ONESELF"
readonly MB_INPUT_CHAIN_V6="MERLINKBOX_INPUT_V6"
readonly MB_DNS_CHAIN_V6="MERLINKBOX_DNS_V6"
readonly MB_PROXY_CHAIN_V6="MERLINKBOX_PROXY_V6"
readonly MB_ONESELF_CHAIN_V6="MERLINKBOX_ONESELF_V6"

# sing-box 监听的 TPROXY 端口
readonly MB_TPROXY_PORT=65002
# sing-box 监听的 REDIRECT 端口
readonly MB_REDIRECT_PORT=65003
# iptables 打标值与 ip rule 匹配值（一个32位无符号整数, 建议1到255）
readonly MB_FWMARK=168
# 自定义本地路由表编号 (1到32767)
readonly MB_ROUTE_TABLE=111
# 必须在 sing-box 的 outbound 中配置 （一个32位无符号整数, 建议1到255）
readonly MB_SINGBOX_OUT_MARK=169
# IP分流/白名单相关变量(直连)
readonly MB_IPSET_NAME="merlinkbox_whitelist"
readonly MB_IPSET_NAME_V6="merlinkbox_whitelist_v6"
# IP分流/黑名单相关变量(强制代理)
readonly MB_IPSET_BLACKLIST_NAME="merlinkbox_blacklist"
readonly MB_IPSET_BLACKLIST_NAME_V6="merlinkbox_blacklist_v6"
# 设备黑名单MAC地址SET NAME
readonly MB_MAC_BLACKLIST_NAME="merlinkbox_mac_blacklist"
# 设备白名单MAC地址SET NAME
readonly MB_MAC_WHITELIST_NAME="merlinkbox_mac_whitelist"
# IP资源文件路径
MB_IP4_FILE="${CUR_DIR}/res/%s-ip4.txt"
readonly MB_IP4_WHITELIST_FILE="${CUR_DIR}/res/ip4-whitelist.txt" #这里面的东西不会被代理
readonly MB_IP4_BLACKLIST_FILE="${CUR_DIR}/res/ip4-blacklist.txt" #这里面的东西会被强制代理
MB_IP6_FILE="${CUR_DIR}/res/%s-ip6.txt"
readonly MB_IP6_WHITELIST_FILE="${CUR_DIR}/res/ip6-whitelist.txt" #这里面的东西不会被代理
readonly MB_IP6_BLACKLIST_FILE="${CUR_DIR}/res/ip6-blacklist.txt" #这里面的东西会被强制代理
# MAC资源文件路径
readonly MB_MAC_BLACKLIST_FILE="${CUR_DIR}/res/device_blacklist.txt" #这里面的设备不会被代理
readonly MB_MAC_WHITELIST_FILE="${CUR_DIR}/res/device_whitelist.txt" #这里面的设备会被代理
# 是否启用 IPv6 支持 (0 DISABLE, 1 ENABLE)。注意系统会检测到 IPv6 是否可用，如果不可用则会自动禁用 IPv6 支持
MB_ENABLE_IPV6=1
# 屏蔽来自局域网的QUIC协议访问 (0 不屏蔽, 1 屏蔽)
MB_DISABLE_QUIC_FROM_LAN=1
# 是否启用UDP (0 DISABLE, 1 ENABLE)
MB_ENABLE_UDP=0
# 是否启用路由自身代理 (0 DISABLE, 1 ENABLE)。需要 singbox 的 inbound 配置中有 redirect
MB_ENABLE_ONESELF_PROXY=0
# 屏蔽来自局域网的WebRTC (0 不屏蔽, 1 屏蔽)
MB_DISABLE_WEBRTC_FROM_LAN=1

# 引入fun.sh脚本, ./sh/fun.sh
if [ -f "$CUR_DIR/sh/fun.sh" ]; then
    . "$CUR_DIR/sh/fun.sh"
fi

# 引入 tool.sh 脚本, ./sh/tool.sh
if [ -f "$CUR_DIR/sh/tool.sh" ]; then
    . "$CUR_DIR/sh/tool.sh"
fi

# ==========================================
# 显示帮助信息
# ==========================================
show_help() {
	cat <<EOF
用法:
  $SCRIPT_NAME <command> [args]

命令:
  start             启动服务，可选参数: [enable_ipv6] [disable_quic_from_lan] [enable_udp] [enable_oneself_proxy] [tcp_fast_open(0/1/2/3)] [enable_webrtc_block]
  stop              停止服务
  restart           重启服务，可选参数: [enable_ipv6] [disable_quic_from_lan] [enable_udp] [enable_oneself_proxy] [tcp_fast_open(0/1/2/3)] [enable_webrtc_block]
  restart_singbox   仅重启 sing-box 服务
  restart_smartdns  仅重启 smartdns 服务
  server            启动WEBUI服务，子命令：start/stop/restart 默认start，可选参数: [port]
  update            更新merlin-box
  remote_version    显示远程仓库最新版本
  install           设置 merlin-box 开机自启
  uninstall         卸载 merlin-box 开机自启
  doctor            检查环境兼容性
  tool              工具命令
  test              测试命令

tool 子命令:
  compress_singbox   压缩 sing-box 可执行文件
  compress_smartdns  压缩 smartdns 可执行文件
  compress_merlinbox 压缩 merlin-box 可执行文件
  show_devices       显示局域网 DHCP 设备列表
  update_rules       更新规则文件 (chn-ip4/ip6/site)
  build_singbox      编译构建 sing-box 可执行文件
  download_smartdns  下载 smartdns 可执行文件
  sub2box            将订阅链接转换为 sing-box 配置文件
  sub2nodes          将订阅链接转换为节点列表
  build_merlinbox    编译构建 merlin-box 可执行文件
  build_ui           构建 web-ui
  package            打包为tar.gz文件
  show_isp_dns       显示运营商 DNS 服务器列表

test 子命令:
  print        测试彩色打印输出
  debug        测试调试函数

start 参数说明 (默认值: 1 1 0 0 1 0):
  enable_ipv6            是否启用 IPv6 (0/1)
  disable_quic_from_lan  是否屏蔽 LAN 侧 QUIC (0/1)
  enable_udp             是否启用 UDP 代理 (0/1)
  enable_oneself_proxy   是否启用路由自身代理 (0/1)
  tcp_fast_open          TCP Fast Open 值 (0/1/2/3)
  enable_webrtc_block    是否屏蔽 LAN 侧 WebRTC (0/1)

选项:
  -h, --help    显示帮助信息
  -v, --version 显示脚本版本
EOF
}

#=========================================
# 显示版本信息
#=========================================
show_version() {
  print_success "$SCRIPT_NAME version $SCRIPT_VERSION Copyright (C) 2026 LandDuck <https://github.com/LandDuck/>"
  print_warning "License GPLv3+: GNU GPL version 3 or later <https://gnu.org/licenses/gpl.html>."
  print_warning "This is free software: you are free to change and redistribute it."
  print_warning "There is NO WARRANTY, to the extent permitted by law."
}

#=========================================
# 启动服务
#=========================================
start() {

  #如果未在路由器中执行, 直接return并给出警告
  if ! is_running_on_router; then
      print_warning "⚠️ 当前环境非路由器，无法启动 merlin-box。$1 $2 $3 $4 $5 $6 $7"
      return 1
  fi

  local start_enable_ipv6="${1:-$MB_ENABLE_IPV6}"
  local start_disable_quic_from_lan="${2:-$MB_DISABLE_QUIC_FROM_LAN}"
  local start_enable_udp="${3:-$MB_ENABLE_UDP}"
  local start_enable_oneself_proxy="${4:-$MB_ENABLE_ONESELF_PROXY}"
  local tcp_fast_open="${5:-1}"
  local start_enable_webRTC_from_lan="${6:-$MB_DISABLE_WEBRTC_FROM_LAN}"
  local ip_traffic_mode="${7:-chn}"

  case "$start_enable_ipv6" in
    0|1) ;;
    *)
      print_error "错误: start 参数 enable_ipv6 只能是 0 或 1，当前值: '$start_enable_ipv6'"
      exit 1
      ;;
  esac
  case "$start_disable_quic_from_lan" in
    0|1) ;;
    *)
      print_error "错误: start 参数 disable_quic_from_lan 只能是 0 或 1，当前值: '$start_disable_quic_from_lan'"
      exit 1
      ;;
  esac
  case "$start_enable_udp" in
    0|1) ;;
    *)
      print_error "错误: start 参数 enable_udp 只能是 0 或 1，当前值: '$start_enable_udp'"
      exit 1
      ;;
  esac
  case "$start_enable_oneself_proxy" in
    0|1) ;;
    *)
      print_error "错误: start 参数 enable_oneself_proxy 只能是 0 或 1，当前值: '$start_enable_oneself_proxy'"
      exit 1
      ;;
  esac
  case "$start_enable_webRTC_from_lan" in
    0|1) ;;
    *)
      print_error "错误: start 参数 enable_webRTC_from_lan 只能是 0 或 1，当前值: '$start_enable_webRTC_from_lan'"
      exit 1
      ;;
  esac
  case "$tcp_fast_open" in
    0|1|2|3) ;;
    *)
      print_error "错误: start 参数 tcp_fast_open 只能是 0, 1, 2 或 3，当前值: '$tcp_fast_open'"
      exit 1
      ;;
  esac
  case "$ip_traffic_mode" in
    0|chn) ;;
    *)
      print_error "错误: start 参数 ip_traffic_mode 只能是 0 或 chn，当前值: '$ip_traffic_mode'"
      exit 1
      ;;
  esac

  MB_ENABLE_IPV6="$start_enable_ipv6"
  MB_DISABLE_QUIC_FROM_LAN="$start_disable_quic_from_lan"
  MB_ENABLE_UDP="$start_enable_udp"
  MB_ENABLE_ONESELF_PROXY="$start_enable_oneself_proxy"
  MB_DISABLE_WEBRTC_FROM_LAN="$start_enable_webRTC_from_lan"

  MB_IP4_FILE=$(printf "$MB_IP4_FILE" "$ip_traffic_mode")
  MB_IP6_FILE=$(printf "$MB_IP6_FILE" "$ip_traffic_mode")

	print_line "start merlin-box ${MB_ENABLE_IPV6} ${MB_DISABLE_QUIC_FROM_LAN} ${MB_ENABLE_UDP} ${MB_ENABLE_ONESELF_PROXY} ${MB_DISABLE_WEBRTC_FROM_LAN} ${tcp_fast_open} ${ip_traffic_mode}"

  # 如果已经启用IPV6支持，使用 check_ipv6_support 函数检测当前路由是否支持IPv6，如果不支持则禁用IPv6支持
  if [ "$MB_ENABLE_IPV6" -eq 1 ]; then
    if ! check_ipv6_support; then
      print_warning "当前路由器不支持或已弃用 IPv6，自动禁用 IPv6 支持。"
      MB_ENABLE_IPV6=0
    fi
  fi

  # 如果未能成功加载 TPROXY 模块，停止执行
  if ! check_and_load_tproxy; then
      print_error "脚本终止执行：因不支持 tproxy。"
      exit 1
  fi

  # 如果存在 merlin-box 已经在运行，先停止它
  if is_running; then
    print_warning "检测到 merlin-box 已经在运行，先停止它"
    stop
    sleep 2
  fi

  # set_tcp_fast_open
  set_tcp_fast_open "$tcp_fast_open"

	# 清理iptables规则
	reset_iptables
  # 启动singbox socks:65001  tproxy:65002 redirect:65003
  start_singbox
  # 启动smartdns服务
	start_smartdns
  # 重启dnsmasq服务
  restart_dnsmasq

  # 保存 sing-box 的 PID
  pidof sing-box > "$PID_FILE"

  # 完成
	print_line "merlin-box complete"
}

#=========================================
# 停止服务
#=========================================
stop() {

  #如果未在路由器中执行, 直接return并给出警告
  if ! is_running_on_router; then
      print_warning "⚠️ 当前环境非路由器，无法停止 merlin-box。"
      return 1
  fi

	print_line "stop merlin-box"

	reset_tcp_fast_open

	stop_singbox
	stop_smartdns
	clear_iptables
	restart_dnsmasq

	# 删除 PID 文件
	if [ -f "$PID_FILE" ]; then
    rm -f "$PID_FILE"
  fi

	print_line "merlin-box stopped"
}

#=========================================
# 重启服务
#=========================================
restart() {

  #如果未在路由器中执行, 直接return并给出警告
  if ! is_running_on_router; then
      print_warning "⚠️ 当前环境非路由器，无法重启 merlin-box。$1 $2 $3 $4 $5 $6 $7"
      #print_warning "⚠️ 当前环境非路由器，无法重启 merlin-box。"
      return 1
  fi

  print_line "restart merlin-box $1 $2 $3 $4 $5 $6 $7"

  stop_singbox
  stop_smartdns
  clear_iptables
  # 删除 PID 文件
  if [ -f "$PID_FILE" ]; then
    rm -f "$PID_FILE"
  fi
  sleep 2
  start "$1" "$2" "$3" "$4" "$5" "$6" "$7"
}

#=========================================
# 仅重启singbox服务
#=========================================
restart_singbox() {

  #如果未在路由器中执行, 直接return并给出警告
  if ! is_running_on_router; then
      print_warning "⚠️ 当前环境非路由器，无法重启 sing-box。"
      return 1
  fi

  start_singbox 1
}

#=========================================
# 仅重启smartdns服务
#=========================================
restart_smartdns() {

  #如果未在路由器中执行, 直接return并给出警告
  if ! is_running_on_router; then
      print_warning "⚠️ 当前环境非路由器，无法重启 smartdns。"
      return 1
  fi

  # 启动smartdns服务
  start_smartdns 1
  # 重启dnsmasq服务
  restart_dnsmasq
}

#=========================================
# 测试函数
#=========================================
test_debug() {
	#reset_iptables
	#clear_iptables
	#start_singbox
	#start_smartdns

  #config_file="${CUR_DIR}/db/db.json"
  #enableIPv6=$(get_json_value "enableIPv6" 1 "$config_file")
  #enableUDP=$(get_json_value "enableUDP" 0 "$config_file")
  #disableQUIC=$(get_json_value "disableQUIC" 1 "$config_file")
  #routeSelfProxy=$(get_json_value "routeSelfProxy" 0 "$config_file")

  #echo "enableIPv6: $enableIPv6"
  #echo "enableUDP: $enableUDP"
  #echo "disableQUIC: $disableQUIC"
  #echo "routeSelfProxy: $routeSelfProxy"

  #local server_output_bin="${CUR_DIR}/bin/merlin-box"
  #local raw_version_info
  #raw_version_info=$("$server_output_bin" version 2>&1)
  #local raw_version
  #raw_version=$(echo "$raw_version_info" | sed -n 's/.*\([0-9][0-9]*\.[0-9][0-9]*\.[0-9][0-9]*\).*/\1/p' | tail -n 1)
  #
  ##echo "raw_version_info: $raw_version_info"
  #echo "raw_version: $raw_version"

  #VERSION=$(get_github_latest_release "LandDuck/merlin-box")
  #print_warning "远程仓库最新版本: $VERSION"
  #check_and_load_tproxy

  #测试下载
  download_file "https://raw.githubusercontent.com/LandDuck/merlin-box/main/res/chn-ip4.txt" "${CUR_DIR}/chn-ip4.txt"

	:
}

#=========================================
# 测试彩色打印函数
#=========================================
test_print() {
  print_normal "This is a normal message."
  print_success "This is an info message."
  print_warning "This is a warning message."
  print_error "This is an error message."
  :
}

#=========================================
# 用于第一次初始化
#=========================================
init() {
  #判断是否在路由器中
  if ! is_running_on_router; then
      print_warning "⚠️ 当前环境非路由器，无法初始化 merlin-box。"
      return 1
  fi
  #调整脚本权限
  print_line "初始化merlin-box脚本权限"
  chmod +x "$CUR_DIR/start_merlin_box.sh"
  chmod +x "$CUR_DIR/bin/sing-box"
  chmod +x "$CUR_DIR/bin/smartdns"
  chmod +x "$CUR_DIR/bin/merlin-box"
  chmod +x "$CUR_DIR/scripts/dnsmasq.postconf"
  local merlinbox_bin="${CUR_DIR}/bin/merlin-box"
  if [ -f "$merlinbox_bin" ]; then
    chmod +x "$merlinbox_bin"
  fi
  print_success "完成脚本权限修改"
  #询问用户是否安装自动启动
  read -p "是否安装开机自启脚本？(y/n): " install_autostart
  if [ "$install_autostart" = "y" ] || [ "$install_autostart" = "Y" ]; then
    install
  else
    print_warning "未安装开机自启脚本，请手动执行 'merlin-box.sh install' 来设置开机自启。"
  fi
  #是否启动WEBUI
  if [ -f "$merlinbox_bin" ]; then
    read -p "是否启动WEBUI服务？(y/n): " start_webui
    if [ "$start_webui" = "y" ] || [ "$start_webui" = "Y" ]; then
      read -p "请输入WEBUI端口号 (默认: 8080): " webui_port
      webui_port="${webui_port:-8080}"
      start_server "$webui_port"
      local router_ip
      if ! router_ip="$(get_router_lan_ip)"; then
        router_ip="<路由IP>"
      fi
      print_success "WEBUI服务已启动，请访问 http://${router_ip}:${webui_port} 来访问WEBUI。"
    else
      print_warning "未启动WEBUI服务，请手动执行 'merlin-box.sh server' 来启动WEBUI。"
    fi
  else
    print_warning "当前使用的是无UI版本，请手动配置 sing-box 配置文件，再使用 'merlin-box.sh start' 来启动服务。"
  fi
}

# 删除本实例的 post-mount 配置。
remove_post_mount_hook() {
  local hook="$1"
  local boot_script="$2"
  local escaped_script
  escaped_script=$(printf '%s\n' "$boot_script" | sed 's/[][\\.^$*|]/\\&/g')
  sed -i "\|^# merlin-box post-mount begin: ${escaped_script}$|,\|^# merlin-box post-mount end: ${escaped_script}$|d" "$hook"
}

#=========================================
# 生成启动脚本 & 将 当前脚本放在 /jffs/scripts/wan-event 中以便每次拨号后自动启动
#=========================================
install() {
  print_line "设置merlin-box开机自启"

  # 目标启动脚本的绝对路径
  local boot_script="${CUR_DIR}/start_merlin_box.sh"
  local mount_info mount_point quoted_mount_point quoted_boot_script
  if ! mount_info=$(df -P "${CUR_DIR}"); then
    print_error "无法确定启动脚本所在的挂载点：${CUR_DIR}"
    return 1
  fi
  mount_point=$(printf '%s\n' "$mount_info" | awk 'NR == 2 { for (i = 0; i < 5; i++) sub(/^[[:space:]]*[^[:space:]]+[[:space:]]+/, ""); print; exit }')
  if [ -z "$mount_point" ]; then
    print_error "无法确定启动脚本所在的挂载点：${CUR_DIR}"
    return 1
  fi
  quoted_mount_point=$(printf '%s' "$mount_point" | sed 's/["\\$`]/\\&/g')
  quoted_boot_script=$(printf '%s' "$boot_script" | sed 's/["\\$`]/\\&/g')
  # wan状态改变时触发的脚本路径
  local merlin_wan_event="/jffs/scripts/wan-event"
  local merlin_wan_event_cifs="/cifs2/scripts/wan-event" # 此脚本用于安装了 USB2JFFS v2.2.0 的路由，因jffs目录被迁移，有可能在未挂载时不执行，原版merlin应该没有这个。
  # WAN 接口起来之后 384.15 起已 deprecated
  local merlin_wan_start="/jffs/scripts/wan-start"
  local merlin_wan_start_cifs="/cifs2/scripts/wan-start" # 此脚本用于安装了 USB2JFFS v2.2.0 的路由，因jffs目录被迁移，有可能在未挂载时不执行，原版merlin应该没有这个。
  # U盘挂载后执行
  local merlin_post_mount="/jffs/scripts/post-mount"
  local merlin_post_mount_cifs="/cifs2/scripts/post-mount" # 此脚本用于安装了 USB2JFFS v2.2.0 的路由，因jffs目录被迁移，有可能在未挂载时不执行，原版merlin应该没有这个。

  print_normal "修改脚本中的 MD_ROOT_DIR 为当前目录"

  # 修改脚本中的 MD_ROOT_DIR 为当前目录
  sed -i "s|^readonly MD_ROOT_DIR=.*|readonly MD_ROOT_DIR=\"${CUR_DIR}\"|" "${boot_script}"

  print_normal "修改脚本中的 INSTALL_YEAR 为当前年份"

  # 修改脚本中的 INSTALL_YEAR 为当前年份
  sed -i "s|^readonly INSTALL_YEAR=.*|readonly INSTALL_YEAR=$(date +%Y)|" "${boot_script}"

  # 检查并开启梅林固件的 wan-event
  if [ ! -f "${merlin_wan_event}" ]; then
    print_normal "创建 merlin wan-event 脚本"
    echo "#!/bin/sh" > "${merlin_wan_event}"
    chmod +x "${merlin_wan_event}"
  fi
  if grep -qsE '^[^ ]+ /cifs2 ' /proc/mounts && [ ! -f "${merlin_wan_event_cifs}" ]; then
    print_normal "创建 merlin wan-event 脚本 on cifs"
    echo "#!/bin/sh" > "${merlin_wan_event_cifs}" 2>/dev/null
    chmod +x "${merlin_wan_event_cifs}" 2>/dev/null
  fi
  # 检查并开启梅林固件的 wan-start
  if [ ! -f "${merlin_wan_start}" ]; then
    print_normal "创建 merlin wan-start 脚本"
    echo "#!/bin/sh" > "${merlin_wan_start}"
    chmod +x "${merlin_wan_start}"
  fi
  if grep -qsE '^[^ ]+ /cifs2 ' /proc/mounts && [ ! -f "${merlin_wan_start_cifs}" ]; then
    print_normal "创建 merlin wan-start 脚本 on cifs"
    echo "#!/bin/sh" > "${merlin_wan_start_cifs}" 2>/dev/null
    chmod +x "${merlin_wan_start_cifs}" 2>/dev/null
  fi
  # 检查并开启梅林固件的 post-mount
  if [ ! -f "${merlin_post_mount}" ]; then
    print_normal "创建 merlin post-mount 脚本"
    echo "#!/bin/sh" > "${merlin_post_mount}"
    chmod +x "${merlin_post_mount}"
  fi
  if grep -qsE '^[^ ]+ /cifs2 ' /proc/mounts && [ ! -f "${merlin_post_mount_cifs}" ]; then
    print_normal "创建 merlin post-mount 脚本 on cifs"
    echo "#!/bin/sh" > "${merlin_post_mount_cifs}" 2>/dev/null
    chmod +x "${merlin_post_mount_cifs}" 2>/dev/null
  fi

  print_normal "将启动脚本添加到 merlin wan-event 和 wan-start 以及 post-mount 中"

  # 将脚本放入 wan-event 和 wan-start 还有 post-mount（先清理旧的历史写入）
  sed -i "\|${boot_script}|d" "${merlin_wan_event}"
  if [ -f "${merlin_wan_event_cifs}" ]; then
    sed -i "\|${boot_script}|d" "${merlin_wan_event_cifs}" 2>/dev/null
  fi
  sed -i "\|${boot_script}|d" "${merlin_wan_start}"
  if [ -f "${merlin_wan_start_cifs}" ]; then
    sed -i "\|${boot_script}|d" "${merlin_wan_start_cifs}" 2>/dev/null
  fi
  remove_post_mount_hook "${merlin_post_mount}" "${boot_script}"
  if [ -f "${merlin_post_mount_cifs}" ]; then
    remove_post_mount_hook "${merlin_post_mount_cifs}" "${boot_script}" 2>/dev/null
  fi

  # 执行脚本，将 $1 $2 作为参数传递给 wan_event 以便开机自动启动。$1 WAN unit、$2 事件类型
  echo "${boot_script} wan_event \"\$1\" \"\$2\" >/dev/null 2>&1 &" >> "${merlin_wan_event}"
  if [ -f "${merlin_wan_event_cifs}" ]; then
    echo "${boot_script} wan_event \"\$1\" \"\$2\" >/dev/null 2>&1 &" >> "${merlin_wan_event_cifs}" 2>/dev/null
  fi
  # 执行脚本，将 $1 作为参数传递给 wan_start 以便开机自动启动。$1 WAN unit
  echo "${boot_script} wan_start \"\$1\" >/dev/null 2>&1 &" >> "${merlin_wan_start}"
  if [ -f "${merlin_wan_start_cifs}" ]; then
    echo "${boot_script} wan_start \"\$1\" >/dev/null 2>&1 &" >> "${merlin_wan_start_cifs}" 2>/dev/null
  fi
  # 仅在启动脚本所在分区挂载时执行。
  local post_mount_hook
  post_mount_hook=$(cat <<EOF
# merlin-box post-mount begin: ${boot_script}
if [ "\$1" = "${quoted_mount_point}" ]; then
    "${quoted_boot_script}" post_mount >/dev/null 2>&1 &
fi
# merlin-box post-mount end: ${boot_script}
EOF
)
  printf '%s\n' "$post_mount_hook" >> "${merlin_post_mount}"
  if [ -f "${merlin_post_mount_cifs}" ]; then
    printf '%s\n' "$post_mount_hook" >> "${merlin_post_mount_cifs}" 2>/dev/null
  fi


  print_success "merlin-box启动脚本已设置完成，wan-event、wan-start 和 post-mount 已配置。"
}

#=========================================
# 卸载启动脚本 & 删除 /jffs/scripts/wan-event 中的对应行
#=========================================
uninstall() {
  print_line "卸载merlin-box开机自启"

  local boot_script="${CUR_DIR}/start_merlin_box.sh"
  local merlin_wan_event="/jffs/scripts/wan-event"
  local merlin_wan_event_cifs="/cifs2/scripts/wan-event"
  local merlin_wan_start="/jffs/scripts/wan-start"
  local merlin_wan_start_cifs="/cifs2/scripts/wan-start"
  local merlin_post_mount="/jffs/scripts/post-mount"
  local merlin_post_mount_cifs="/cifs2/scripts/post-mount"

  # 从 /jffs/scripts/wan-event 中删除启动脚本行
  if [ -f "${merlin_wan_event}" ]; then
    print_normal "从 merlin wan-event 中删除启动脚本行"
    sed -i "\|${boot_script}|d" "${merlin_wan_event}"
  fi
  if [ -f "${merlin_wan_event_cifs}" ]; then
    print_normal "从 merlin wan-event on cifs 中删除启动脚本行"
    sed -i "\|${boot_script}|d" "${merlin_wan_event_cifs}" 2>/dev/null
  fi
  # 从 /jffs/scripts/wan-start 中删除启动脚本行
  if [ -f "${merlin_wan_start}" ]; then
    print_normal "从 merlin wan-start 中删除启动脚本行"
    sed -i "\|${boot_script}|d" "${merlin_wan_start}"
  fi
  if [ -f "${merlin_wan_start_cifs}" ]; then
    print_normal "从 merlin wan-start on cifs 中删除启动脚本行"
    sed -i "\|${boot_script}|d" "${merlin_wan_start_cifs}" 2>/dev/null
  fi
  if [ -f "${merlin_post_mount}" ]; then
    print_normal "从 merlin post-mount 中删除启动脚本行"
    remove_post_mount_hook "${merlin_post_mount}" "${boot_script}"
  fi
  if [ -f "${merlin_post_mount_cifs}" ]; then
    print_normal "从 merlin post-mount on cifs 中删除启动脚本行"
    remove_post_mount_hook "${merlin_post_mount_cifs}" "${boot_script}" 2>/dev/null
  fi

  print_line "merlin-box开机自启已卸载完成"
}

#=========================================
# 主函数
#=========================================
main() {
	if [ "$#" -lt 1 ]; then
		print_error "错误: 必须传入参数。"
		show_help
		exit 1
	fi

  # 根据传入的参数执行相应的操作
	case "$1" in
	  init)
      init
      ;;
	  install)
  		install
  		;;
  	uninstall)
			uninstall
			;;
		test)
      case "$2" in
        print)
          test_print
          ;;
        debug)
          test_debug
          ;;
        *)
          print_error "错误: 不支持的测试子命令 '$2'"
          print_normal "可用子命令: print, debug"
          exit 1
          ;;
      esac
      ;;
		start)
      if [ "$#" -gt 8 ]; then
        print_error "错误: start 最多支持 7 个可选参数，当前传入: $(($# - 1))"
        print_normal "用法: $SCRIPT_NAME start [enable_ipv6] [disable_quic_from_lan] [enable_udp] [enable_oneself_proxy] [tcp_fast_open(0/1/2/3)] [enable_webrtc_block] [ip_traffic_mode(0/chn)]"
        exit 1
      fi
			start "$2" "$3" "$4" "$5" "$6" "$7" "$8"
			;;
		stop)
			stop
			;;
	  server)
	    case "$2" in
	      start)
          start_server "$3"
          ;;
        stop)
          stop_server
          ;;
        restart)
          start_server "$3"
          ;;
        *)
          start_server "$2"
          ;;
      esac
      ;;
    tool)
      case "$2" in
        show_isp_dns)
          show_isp_dns
          ;;
        compress_singbox)
          compress_singbox
          ;;
        compress_smartdns)
          compress_smartdns
          ;;
        compress_merlinbox)
          compress_merlinbox
          ;;
        show_devices)
          print_dhcp_devices
          ;;
        update_rules)
          update_rules
          ;;
        build_singbox)
          # 判断是否传入了 $3(平台)
          if [ -z "$3" ]; then
            #手动执行
            build_singbox
          else
            #由github action 自动执行
            VERSION=$(get_github_latest_release "sagernet/sing-box")
            print_warning "远程仓库最新版本: $VERSION"
            build_singbox "$VERSION" "$3"
          fi
          ;;
        download_smartdns)
          #VERSION=$(get_github_latest_release "pymumu/smartdns")
          #VERSION=$(get_github_latest_release "sagernet/sing-box")
          #print_warning "远程仓库最新版本: $VERSION"
          #download_smartdns "$VERSION" "arm64" #版本纯数字 架构arm64/arm
          # 判断是否传入了 $3(平台)
          if [ -z "$3" ]; then
            #手动执行
            download_smartdns
          else
            #由github action 自动执行
            VERSION=$(get_github_latest_release "pymumu/smartdns")
            print_warning "远程仓库最新版本: $VERSION"
            download_smartdns "$VERSION" "$3"
          fi
          ;;
        sub2box)
          subscription_to_singbox_config "$3"
          ;;
        sub2nodes)
          if [ -z "$3" ] || [ -z "$4" ]; then
            print_error "错误: sub2nodes 子命令需要两个参数: <订阅链接> <分组标识>"
            print_normal "用法: $SCRIPT_NAME tool sub2nodes https://www.cloudflare.com/xxxx cloudflare"
            exit 1
          fi
          subscription_to_nodes "$3" "$4"
          ;;
        build_ui)
          build_ui
          ;;
        build_merlinbox)
          build_merlinbox
          ;;
        package)
          package "$3"
          ;;
        -h|--help|"")
          print_normal "用法: $SCRIPT_NAME tool <subcommand>"
          print_normal "可用子命令: compress_singbox, compress_smartdns, compress_merlinbox, show_devices, update_rules, build_singbox, download_smartdns, sub2box, sub2nodes, build_ui, build_merlinbox, package, show_isp_dns"
          ;;
        *)
          print_error "错误: 不支持的工具子命令 '$2'"
          print_normal "可用子命令: compress_singbox, compress_smartdns, compress_merlinbox, show_devices, update_rules, build_singbox, download_smartdns, sub2box, sub2nodes, build_ui, build_merlinbox, package, show_isp_dns"
          exit 1
          ;;
      esac
      ;;
	  restart)
	    if [ "$#" -gt 8 ]; then
        print_error "错误: restart 最多支持 7 个可选参数，当前传入: $(($# - 1))"
        print_normal "用法: $SCRIPT_NAME restart [enable_ipv6] [disable_quic_from_lan] [enable_udp] [enable_oneself_proxy] [tcp_fast_open(0/1/2/3)] [enable_webrtc_block] [ip_traffic_mode(0/chn)]"
        exit 1
      fi
			restart "$2" "$3" "$4" "$5" "$6" "$7" "$8"
			;;
	  restart_singbox)
      restart_singbox
      ;;
    restart_smartdns)
      restart_smartdns
      ;;
	  remote_version)
      VERSION=$(get_github_latest_release "LandDuck/merlin-box")
      print_warning "远程仓库最新版本: $VERSION"
      ;;
    update)
      update
      ;;
    doctor)
      doctor
      ;;
		-h|--help)
			show_help
			;;
		-v|--version)
			show_version
			;;
		*)
			print_error "错误: 不支持的参数 '$1'"
			show_help
			exit 1
			;;
	esac
}

main "$@"
