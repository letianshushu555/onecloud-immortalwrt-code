#!/bin/bash
#=================================================
# OneCloud ImmortalWrt 自定义配置脚本
# 旁路由模式：IP 192.168.31.75 / 网关 192.168.31.1
# 已集成 PassWall + daede
#=================================================
set -euo pipefail

echo "[DIY] Start OneCloud customizations (旁路由模式)"

# 校验运行路径
if [ ! -x "./scripts/feeds" ] || [ ! -d "package/base-files/files" ]; then
  echo "[DIY] 请在 ImmortalWrt 源码根目录运行"
  exit 1
fi

CFG_GEN="package/base-files/files/bin/config_generate"

echo "[DIY] 修改默认 IP 为 192.168.31.75"
# 精确匹配 option ipaddr
sed -i "s/\(option ipaddr '\)192\.168\.1\.1\(')\?/\1192.168.31.75\2/g" "$CFG_GEN" || true
# 兜底全局替换
sed -i 's/192\.168\.1\.1/192.168.31.75/g' "$CFG_GEN" || true

echo "[DIY] 修改主机名为 OneCloud"
sed -i "s/\(option hostname '\)ImmortalWrt\(')\?/\1OneCloud\2/g" "$CFG_GEN" || true
sed -i 's/ImmortalWrt/OneCloud/g' "$CFG_GEN" || true

echo "[DIY] 写入旁路由 uci-defaults（时区 + LAN 配置）"
mkdir -p files/etc/uci-defaults
cat > files/etc/uci-defaults/99-onecloud-bypass << 'EOF'
#!/bin/sh

# 时区
uci set system.@system[0].timezone='CST-8'
uci set system.@system[0].zonename='Asia/Shanghai'
uci commit system

# ===== 旁路由核心配置 =====
# LAN 静态 IP
uci set network.lan.proto='static'
uci set network.lan.ipaddr='192.168.31.75'
uci set network.lan.netmask='255.255.255.0'
uci set network.lan.gateway='192.168.31.1'
uci set network.lan.dns='223.6.6.6 8.8.8.8'
uci commit network

# 关闭 LAN 口 DHCP（旁路由必须关闭，避免与主路由冲突）
uci set dhcp.lan.ignore='1'
uci commit dhcp

# 可选：关闭 IPv6 相关（旁路由常用）
# uci set network.lan.ip6assign=''
# uci delete network.lan.ip6addr 2>/dev/null || true
# uci commit network

exit 0
EOF
chmod +x files/etc/uci-defaults/99-onecloud-bypass

echo "[DIY] 自定义 banner"
mkdir -p files/etc
cat > files/etc/banner << 'EOF'
  ___              ____ _                 _ 
 / _ \ _ __   ___ / ___| | ___  _   _  __| |
| | | | '_ \ / _ \ |   | |/ _ \| | | |/ _` |
| |_| | | | |  __/ |___| | (_) | |_| | (_| |
 \___/|_| |_|\___|\____|_|\___/ \__,_|\____|
 ---------------------------------------------
 ImmortalWrt for OneCloud (Bypass Mode)
 IP: 192.168.31.75  |  Gateway: 192.168.31.1
 DNS: 223.6.6.6 / 8.8.8.8
 PassWall + daede included
 ---------------------------------------------
EOF

# ==================================================
# 添加第三方 feeds
# ==================================================
echo "[DIY] 添加 PassWall 和 daede feeds"

# PassWall 官方源
if ! grep -q 'passwall_packages' feeds.conf.default 2>/dev/null; then
  echo "src-git passwall_packages https://github.com/xiaorouji/openwrt-passwall-packages.git;main" >> feeds.conf.default
fi
if ! grep -q '^src-git passwall ' feeds.conf.default 2>/dev/null; then
  echo "src-git passwall https://github.com/xiaorouji/openwrt-passwall.git;main" >> feeds.conf.default
fi

# daede（kenzok8）
if ! grep -q 'openwrt-daede' feeds.conf.default 2>/dev/null; then
  echo "src-git daede https://github.com/kenzok8/openwrt-daede.git;main" >> feeds.conf.default
fi

# 也可以用 small 源（里面也有 dae/daed/passwall 等，二选一即可）
# if ! grep -q 'kenzo' feeds.conf.default 2>/dev/null; then
#   echo "src-git kenzo https://github.com/kenzok8/openwrt-packages" >> feeds.conf.default
#   echo "src-git small https://github.com/kenzok8/small" >> feeds.conf.default
# fi

echo "[DIY] 更新并安装 feeds（PassWall + daede）"
./scripts/feeds update passwall_packages passwall daede
./scripts/feeds install -a -p passwall_packages
./scripts/feeds install -a -p passwall
./scripts/feeds install -a -p daede

echo "[DIY] Done."
