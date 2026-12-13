#!/usr/bin/env bash
# hotspot-apsta.sh — يشغل هوت‌سبوت بدون قطع اتصال الواي فاي الحالي
# مخصص لشرائح Intel iwlwifi (AX200/AX210/AX211) — يستخدم واجهة managed افتراضية
# يحوّلها hostapd داخليًا إلى AP عند التشغيل، متجاوزًا قيد "Device or resource busy"
# الذي يحدث عند طلب نوع __ap مباشرة بسبب P2P-Device الذي ينشئه wpa_supplicant.
#
# الاستخدام:
#   sudo bash hotspot-apsta.sh <interface> <ssid> <password>
#   sudo bash hotspot-apsta.sh stop
#
# المتطلبات:
#   sudo pacman -S hostapd dnsmasq iproute2
set -euo pipefail

IFACE_STA="${1:-wlan0}"
IFACE_AP="${IFACE_STA}.ap"
SSID="${2:-MyHotspot}"
PASS="${3:-12345678}"
AP_IP="192.168.42.1"
DHCP_RANGE="192.168.42.10,192.168.42.100"

cleanup() {
  echo "[*] تنظيف..."
  pkill -f "hostapd.*${IFACE_AP}" 2>/dev/null || true
  pkill -f "dnsmasq.*${IFACE_AP}" 2>/dev/null || true
  iptables -t nat -D POSTROUTING -o "${IFACE_STA}" -j MASQUERADE 2>/dev/null || true
  iptables -D FORWARD -i "${IFACE_AP}" -o "${IFACE_STA}" -j ACCEPT 2>/dev/null || true
  iptables -D FORWARD -i "${IFACE_STA}" -o "${IFACE_AP}" -m state --state RELATED,ESTABLISHED -j ACCEPT 2>/dev/null || true
  ip link set "${IFACE_AP}" down 2>/dev/null || true
  sleep 0.3
  iw dev "${IFACE_AP}" del 2>/dev/null || true
}
trap cleanup EXIT

if [[ "${1:-}" == "stop" ]]; then
  cleanup
  trap - EXIT
  echo "[✓] تم إيقاف الهوت‌سبوت وإزالة الواجهة الافتراضية."
  exit 0
fi

if [[ "$(id -u)" -ne 0 ]]; then
  echo "شغّل هذا السكربت بصلاحيات root: sudo bash $0 ..." >&2
  exit 1
fi

for cmd in hostapd dnsmasq iptables iw; do
  command -v "$cmd" >/dev/null 2>&1 || { echo "الأمر ${cmd} غير مثبت. ثبّته أولاً." >&2; exit 1; }
done

echo "[*] استخراج قناة ${IFACE_STA} الحالية..."
FREQ=$(iw dev "${IFACE_STA}" link | grep -oP '(?<=freq: )[\d.]+' | head -1)
if [[ -z "${FREQ}" ]]; then
  echo "خطأ: لا يوجد اتصال حالي على ${IFACE_STA}. تأكد من الاتصال بشبكة أولاً." >&2
  exit 1
fi
FREQ_INT=$(printf '%.0f' "${FREQ}")
if (( FREQ_INT == 2484 )); then
  CHANNEL=14
elif (( FREQ_INT >= 2412 && FREQ_INT <= 2484 )); then
  CHANNEL=$(( (FREQ_INT - 2407) / 5 ))
elif (( FREQ_INT >= 5170 && FREQ_INT <= 5885 )); then
  CHANNEL=$(( (FREQ_INT - 5000) / 5 ))
else
  echo "تردد غير معروف: ${FREQ_INT}" >&2
  exit 1
fi
HW_MODE="g"
[[ ${CHANNEL} -gt 14 ]] && HW_MODE="a"
echo "[*] القناة المكتشفة: ${CHANNEL} (وضع ${HW_MODE})"

echo "[*] إزالة أي واجهة افتراضية سابقة بنفس الاسم (إن وجدت)..."
iw dev "${IFACE_AP}" del 2>/dev/null || true
sleep 0.3

echo "[*] إنشاء واجهة افتراضية ${IFACE_AP} بنوع managed (يحوّلها hostapd إلى AP لاحقًا)..."
if ! iw dev "${IFACE_STA}" interface add "${IFACE_AP}" type managed 2>/tmp/iw_add_err.log; then
  echo "فشل إنشاء الواجهة الافتراضية. الخطأ:" >&2
  cat /tmp/iw_add_err.log >&2
  echo "" >&2
  echo "هذا يعني أن AX211/iwlwifi لا يدعم حتى واجهة managed ثانية أثناء الاتصال." >&2
  echo "الخيار الوحيد المتبقي: دونجل USB واي فاي خارجي منفصل للبث." >&2
  exit 1
fi

RAND_MAC="02:$(head -c 5 /dev/urandom | od -An -tx1 | tr -d ' \n' | sed 's/\(..\)/\1:/g;s/:$//')"
ip link set "${IFACE_AP}" address "${RAND_MAC}" 2>/dev/null || true

echo "[*] استبعاد ${IFACE_AP} من إدارة NetworkManager (تبقى ${IFACE_STA} متصلة بشكل طبيعي)..."
nmcli device set "${IFACE_AP}" managed no 2>/dev/null || true
sleep 0.5

ip addr flush dev "${IFACE_AP}" 2>/dev/null || true
ip link set "${IFACE_AP}" up

HOSTAPD_CONF="/tmp/hostapd_${IFACE_STA}.conf"
cat > "${HOSTAPD_CONF}" <<EOF
interface=${IFACE_AP}
driver=nl80211
ssid=${SSID}
hw_mode=${HW_MODE}
channel=${CHANNEL}
auth_algs=1
wpa=2
wpa_passphrase=${PASS}
wpa_key_mgmt=WPA-PSK
rsn_pairwise=CCMP
ieee80211n=1
ieee80211ac=1
wmm_enabled=1
EOF

echo "[*] تشغيل hostapd على ${IFACE_AP} (سيحوّلها داخليًا إلى وضع AP)..."
if ! hostapd -B "${HOSTAPD_CONF}" -P "/tmp/hostapd_${IFACE_STA}.pid" 2>/tmp/hostapd_err.log; then
  echo "فشل تشغيل hostapd. الخطأ:" >&2
  cat /tmp/hostapd_err.log >&2
  exit 1
fi
sleep 1

ip addr add "${AP_IP}/24" dev "${IFACE_AP}"

DNSMASQ_CONF="/tmp/dnsmasq_${IFACE_STA}.conf"
cat > "${DNSMASQ_CONF}" <<EOF
interface=${IFACE_AP}
bind-interfaces
dhcp-range=${DHCP_RANGE},255.255.255.0,12h
dhcp-option=option:router,${AP_IP}
dhcp-option=option:dns-server,8.8.8.8,1.1.1.1
EOF

echo "[*] تشغيل dnsmasq لتوزيع IP على عملاء الهوت‌سبوت..."
dnsmasq -C "${DNSMASQ_CONF}" --pid-file="/tmp/dnsmasq_${IFACE_STA}.pid"

echo "[*] تفعيل تمرير الحزم (IP forwarding)..."
sysctl -w net.ipv4.ip_forward=1 >/dev/null

echo "[*] تفعيل NAT لتمرير الإنترنت من ${IFACE_STA} إلى عملاء ${IFACE_AP}..."
iptables -t nat -A POSTROUTING -o "${IFACE_STA}" -j MASQUERADE
iptables -A FORWARD -i "${IFACE_AP}" -o "${IFACE_STA}" -j ACCEPT
iptables -A FORWARD -i "${IFACE_STA}" -o "${IFACE_AP}" -m state --state RELATED,ESTABLISHED -j ACCEPT

trap - EXIT
echo ""
echo "[✓] الهوت‌سبوت يعمل الآن:"
echo "    SSID: ${SSID}"
echo "    القناة: ${CHANNEL}"
echo "    IP الهوت‌سبوت: ${AP_IP}"
echo "    ${IFACE_STA} لا يزال متصلاً بشبكتك الأصلية بدون انقطاع."
echo ""
echo "لإيقاف الهوت‌سبوت: sudo bash $0 stop"