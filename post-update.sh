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
TMP_DIR="${CUR_DIR}/.tmp-update-merlin-box"

#=========================================
# 入口
#=========================================
main(){
  # 由1.1.11版本升级, 此版本需要处理smartdns的配置文件
  if [ ! -e "${CUR_DIR}/conf/dns.conf" ]; then
    from1_1_11
  fi
  # 由1.1.12版本升级, 此版本需要处理配置文件
  if [ ! -e "${CUR_DIR}/conf/ai.conf" ]; then
    from1_1_12
  fi
}

#=========================================
# 1. 复制且覆盖 TMP_DIR/conf/ai.conf 文件到 CUR_DIR/conf/ai.conf
# 2. 复制且覆盖 TMP_DIR/conf/chn.conf 文件到 CUR_DIR/conf/chn.conf
# 3. 复制且覆盖 TMP_DIR/conf/gfw.conf 文件到 CUR_DIR/conf/gfw.conf
# 4. 复制且覆盖 TMP_DIR/conf/smartdns.conf 文件到 CUR_DIR/conf/smartdns.conf
# 5. 修改 CUR_DIR/conf/dns.conf 文件, 将其中的多个 'china' 替换为 'direct' 及 'foreign' 替换为 'proxy'
# 6. 修改 CUR_DIR/db/db.json 文件, 将其中的多个 '"china"' 替换为 '"direct"' 及 '"foreign"' 替换为 '"proxy"'  (注意这里面有双引号)
#=========================================
from1_1_12(){
  cp -f "${TMP_DIR}/conf/ai.conf" "${CUR_DIR}/conf/ai.conf"
  cp -f "${TMP_DIR}/conf/chn.conf" "${CUR_DIR}/conf/chn.conf"
  cp -f "${TMP_DIR}/conf/gfw.conf" "${CUR_DIR}/conf/gfw.conf"
  cp -f "${TMP_DIR}/conf/smartdns.conf" "${CUR_DIR}/conf/smartdns.conf"

  sed -i 's/china/direct/g; s/foreign/proxy/g' "${CUR_DIR}/conf/dns.conf"
  sed -i 's/"china"/"direct"/g; s/"foreign"/"proxy"/g' "${CUR_DIR}/db/db.json"
}

#=========================================
# 1. 递归复制且覆盖 TMP_DIR/res/blacklist 文件夹到 CUR_DIR/res/blacklist
# 2. 递归复制且覆盖 TMP_DIR/res/mode 文件夹到 CUR_DIR/res/mode
# 3. 递归复制且覆盖 TMP_DIR/res/blocklist 文件夹到 CUR_DIR/res/blocklist
# 4. 递归复制且覆盖 TMP_DIR/res/whitelist 文件夹到 CUR_DIR/res/whitelist
# 5. 读取 CUR_DIR/conf/smartdns.conf 文件:
# 5.1 将 # ====dns begin==== 与 # ====dns end==== 之间的内容读出并把内容写入 CUR_DIR/conf/dns.conf 文件, 注意包含 # ====dns begin==== 与 # ====dns end==== 这两行
# 5.2 读取一下 # force-AAAA-SOA yes 行, 如果没有注释掉, 用个变量记录下来
# 6. 复制且覆盖 TMP_DIR/conf/smartdns.conf 文件到 CUR_DIR/conf/smartdns.conf
# 7. 如果第5.2步记录了 force-AAAA-SOA yes, 则在 CUR_DIR/conf/smartdns.conf 文件中取消注释 force-AAAA-SOA
#=========================================
from1_1_11(){
  local SMARTDNS_CONF="${CUR_DIR}/conf/smartdns.conf"
  local DNS_CONF="${CUR_DIR}/conf/dns.conf"
  local PRESERVE_FORCE_AAAA_SOA=0

  if grep -Eq '^[[:space:]]*force-AAAA-SOA([[:space:]]|$)' "$SMARTDNS_CONF"; then
    PRESERVE_FORCE_AAAA_SOA=1
  fi

  sed -n '/^# ====dns begin====$/,/^# ====dns end====$/p' "$SMARTDNS_CONF" > "$DNS_CONF"

  for resource in blacklist blocklist whitelist; do
    mkdir -p "${CUR_DIR}/res/${resource}"
    cp -rf "${TMP_DIR}/res/${resource}/." "${CUR_DIR}/res/${resource}/"
  done

  cp -f "${TMP_DIR}/conf/smartdns.conf" "$SMARTDNS_CONF"
  cp -f "${TMP_DIR}/conf/mode.conf" "${CUR_DIR}/conf/mode.conf"
  cp -f "${TMP_DIR}/conf/chn.conf" "${CUR_DIR}/conf/chn.conf"
  cp -f "${TMP_DIR}/conf/gfw.conf" "${CUR_DIR}/conf/gfw.conf"

  if [ "$PRESERVE_FORCE_AAAA_SOA" = "1" ]; then
    sed -i 's/^[[:space:]]*#*[[:space:]]*force-AAAA-SOA.*/force-AAAA-SOA yes/' "$SMARTDNS_CONF"
  fi
}

main
