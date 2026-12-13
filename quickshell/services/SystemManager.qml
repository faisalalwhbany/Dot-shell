//SystemManager.qml
pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell.Io
import Quickshell


Singleton {
    id: systemManager

    property real   cpuLoad:       0.0
    property real   cpuTemp:       0.0
    property real   ramLoad:       0.0
    property real   diskLoad:      0.0
    property string ramInfoStr:    "..."
    property string diskInfoStr:   "..."
    property string uptime:        "..."
    property string kernelVersion: "..."
    property string hostname:      "..."
    property string gpuName:       "..."
    property string gpuLoad:       "..."
    property real   gpuLoadVal:    0.0
    property string gpuTemp:       "..."
    property string cpuName:       "..."
    property string osName:        "..."
    property string localIp:       "..."
    property string netDown:       "0 KB/s"
    property string netUp:         "0 KB/s"
    property real   netDownVal:    0.0
    property real   netUpVal:      0.0
    property string netIface:      ""

    // ===== CPU + Temp =====
    Process {
        id: cpuProc
        command: ["bash", "-c",
            "top -bn1 | grep 'Cpu(s)' | awk '{print $2+$4}'; " +

            "temp=0; " +
            "for f in /sys/class/hwmon/hwmon*/temp*_input; do " +
            "  label_file=\"${f%_input}_label\"; " +
            "  label=''; " +
            "  [ -f \"$label_file\" ] && label=$(cat \"$label_file\" 2>/dev/null | tr '[:upper:]' '[:lower:]'); " +
            "  case \"$label\" in " +
            "    *tctl*|*tdie*|*core*|*package*|*cpu*) " +
            "      v=$(cat \"$f\" 2>/dev/null); " +
            "      [ -n \"$v\" ] && [ \"$v\" -gt \"$temp\" ] && temp=$v ;; " +
            "  esac; " +
            "done; " +

            "if [ \"$temp\" -eq 0 ]; then " +
            "  for zone in /sys/class/thermal/thermal_zone*/; do " +
            "    type_file=\"${zone}type\"; " +
            "    temp_file=\"${zone}temp\"; " +
            "    [ -f \"$type_file\" ] && [ -f \"$temp_file\" ] || continue; " +
            "    type=$(cat \"$type_file\" 2>/dev/null | tr '[:upper:]' '[:lower:]'); " +
            "    case \"$type\" in " +
            "      *x86_pkg*|*cpu*|*coretemp*|*k10temp*) " +
            "        v=$(cat \"$temp_file\" 2>/dev/null); " +
            "        [ -n \"$v\" ] && [ \"$v\" -gt \"$temp\" ] && temp=$v ;; " +
            "    esac; " +
            "  done; " +
            "fi; " +

            "if [ \"$temp\" -eq 0 ]; then " +
            "  for f in /sys/class/thermal/thermal_zone*/temp; do " +
            "    v=$(cat \"$f\" 2>/dev/null); " +
            "    [ -n \"$v\" ] && [ \"$v\" -ge 30000 ] && [ \"$v\" -le 110000 ] && [ \"$v\" -gt \"$temp\" ] && temp=$v; " +
            "  done; " +
            "fi; " +

            "[ \"$temp\" -gt 1000 ] && temp=$((temp/1000)); " +
            "echo $temp"
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split('\n')
                if (lines.length >= 2) {
                    systemManager.cpuLoad = parseFloat(lines[0].replace(',', '.')) / 100
                    systemManager.cpuTemp = parseFloat(lines[1])
                }
            }
        }
    }

    // ===== RAM =====
    Process {
        id: ramProc
        command: ["bash", "-c", "free -b | grep Mem | awk '{print $2,$3}'"]
        stdout: StdioCollector {
            onStreamFinished: {
                const nums = text.trim().match(/\d+/g)
                if (nums && nums.length >= 2) {
                    systemManager.ramLoad    = parseFloat(nums[1]) / parseFloat(nums[0])
                    systemManager.ramInfoStr = (parseFloat(nums[1]) / (1024**3)).toFixed(1)
                        + " / " + (parseFloat(nums[0]) / (1024**3)).toFixed(0) + " GB"
                }
            }
        }
    }

    // ===== Disk =====
    Process {
        id: diskProc
        command: ["bash", "-c", "df -h / | tail -1"]
        stdout: StdioCollector {
            onStreamFinished: {
                const parts = text.trim().split(/\s+/)
                if (parts.length >= 5) {
                    systemManager.diskInfoStr = parts[2] + " / " + parts[1]
                    systemManager.diskLoad    = parseInt(parts[4].replace("%", "")) / 100
                }
            }
        }
    }

    // ===== GPU — Intel iGPU =====
    Process {
        id: gpuProc
        command: ["bash", "-c",
            "name=$(lspci | grep -i 'vga\\|3d\\|display' | grep -o '\\[.*\\]' | tr -d '[]' | head -1); " +
            "[ -z \"$name\" ] && name='Intel GPU'; " +

            "if command -v intel_gpu_top &>/dev/null; then " +
            "  util=$(intel_gpu_top -J -s 1000 2>/dev/null " +
            "    | awk '/\"Render\\/3D\"/{found=1} found && /\"busy\"/{" +
            "      gsub(/[^0-9.]/,\"\",$2); printf \"%.0f\", $2+0; exit}'); " +
            "  [ -z \"$util\" ] && util=0; " +

            "else " +
            "  cur=$(cat /sys/class/drm/card0/gt_cur_freq_mhz 2>/dev/null || echo 0); " +
            "  max=$(cat /sys/class/drm/card0/gt_max_freq_mhz 2>/dev/null || echo 1); " +
            "  util=$(awk \"BEGIN{printf \\\"%.0f\\\", ($cur/$max)*100}\"); " +
            "fi; " +

            "temp=0; " +
            "for f in /sys/class/hwmon/hwmon*/temp1_input; do " +
            "  dev=$(cat $(dirname $f)/name 2>/dev/null); " +
            "  case \"$dev\" in coretemp|i915) v=$(cat $f 2>/dev/null); temp=$((v/1000)) ;; esac; " +
            "done; " +

            "echo \"$name,$util,$temp\""
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                const line = text.trim()
                if (!line) return
                const parts = line.split(",")
                if (parts.length >= 3) {
                    systemManager.gpuName    = parts[0].trim()
                    const util               = parseFloat(parts[1].trim()) || 0
                    systemManager.gpuLoadVal = util / 100
                    systemManager.gpuLoad    = util.toFixed(0) + "%"
                    systemManager.gpuTemp    = parts[2].trim() !== "0"
                        ? parts[2].trim() + "°C" : "N/A"
                }
            }
        }
    }

    // ===== Network Speed =====
    Process {
        id: netProc
        command: ["bash", "-c",
            "iface=$(ip route get 1.1.1.1 2>/dev/null | awk '/dev/{for(i=1;i<=NF;i++) if($i==\"dev\") print $(i+1)}' | head -1); " +
            "[ -z \"$iface\" ] && iface=$(ip link | awk '/state UP/{gsub(\":\",\"\",$2); print $2}' | head -1); " +
            "[ -z \"$iface\" ] && echo '?,0 KB/s,0 KB/s,0,0' && exit; " +

            "rx1=$(cat /sys/class/net/$iface/statistics/rx_bytes 2>/dev/null || echo 0); " +
            "tx1=$(cat /sys/class/net/$iface/statistics/tx_bytes 2>/dev/null || echo 0); " +
            "sleep 1; " +
            "rx2=$(cat /sys/class/net/$iface/statistics/rx_bytes 2>/dev/null || echo 0); " +
            "tx2=$(cat /sys/class/net/$iface/statistics/tx_bytes 2>/dev/null || echo 0); " +

            "awk -v iface=\"$iface\" -v rx1=$rx1 -v rx2=$rx2 -v tx1=$tx1 -v tx2=$tx2 'BEGIN{" +
            "  down = rx2 - rx1; " +
            "  up   = tx2 - tx1; " +
            "  if (down >= 1048576)   ds = sprintf(\"%.1f MB/s\", down/1048576); " +
            "  else if (down >= 1024) ds = sprintf(\"%.0f KB/s\", down/1024); " +
            "  else                   ds = sprintf(\"%d B/s\", down); " +
            "  if (up >= 1048576)     us = sprintf(\"%.1f MB/s\", up/1048576); " +
            "  else if (up >= 1024)   us = sprintf(\"%.0f KB/s\", up/1024); " +
            "  else                   us = sprintf(\"%d B/s\", up); " +
            "  printf \"%s|%s|%s|%d|%d\\n\", iface, ds, us, down, up" +
            "}'"
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                const line = text.trim()
                if (!line) return
                const parts = line.split("|")
                if (parts.length >= 5) {
                    systemManager.netIface = parts[0]
                    systemManager.netDown  = parts[1]
                    systemManager.netUp    = parts[2]

                    const downBytes = parseInt(parts[3])
                    const upBytes   = parseInt(parts[4])

                    // ✅ مقياس لوغاريتمي — 1KB/s=~0.17 | 100KB/s=~0.33 | 1MB/s=~0.50 | 10MB/s=~0.67
                    const logScale = (bytes) => {
                        if (bytes <= 0) return 0.0
                        const kb = bytes / 1024
                        return Math.min(Math.log10(kb + 1) / Math.log10(10 * 1024), 1.0)
                    }

                    systemManager.netDownVal = logScale(downBytes)
                    systemManager.netUpVal   = logScale(upBytes)
                }
            }
        }
    }

    // ===== النواة =====
    Process {
        id: kernelProc
        command: ["uname", "-r"]
        stdout: StdioCollector {
            onStreamFinished: {
                const v = text.trim()
                if (v !== "") systemManager.kernelVersion = v
            }
        }
    }

    // ===== اسم الجهاز =====
    Process {
        id: hostnameProc
        command: ["cat", "/etc/hostname"]
        stdout: StdioCollector {
            onStreamFinished: {
                const v = text.trim()
                if (v !== "") systemManager.hostname = v
            }
        }
    }

    // ===== اسم المعالج =====
    Process {
        id: cpuNameProc
        command: ["bash", "-c", "grep -m1 'model name' /proc/cpuinfo | cut -d: -f2 | xargs"]
        stdout: StdioCollector {
            onStreamFinished: {
                const v = text.trim()
                if (v !== "") systemManager.cpuName = v
            }
        }
    }

    // ===== نظام التشغيل =====
    Process {
        id: osProc
        command: ["bash", "-c", "grep '^PRETTY_NAME' /etc/os-release | cut -d= -f2 | tr -d '\"'"]
        stdout: StdioCollector {
            onStreamFinished: {
                const v = text.trim()
                if (v !== "") systemManager.osName = v
            }
        }
    }

    // ===== IP المحلي =====
    Process {
        id: ipProc
        command: ["bash", "-c", "ip route get 1.1.1.1 2>/dev/null | awk '/src/{print $7}' | head -1"]
        stdout: StdioCollector {
            onStreamFinished: {
                const v = text.trim()
                if (v !== "") systemManager.localIp = v
            }
        }
    }

    // ===== Uptime =====
    Process {
        id: uptimeProc
        command: ["bash", "-c", "uptime -p | sed 's/up //'"]
        stdout: StdioCollector {
            onStreamFinished: {
                const v = text.trim()
                if (v !== "") systemManager.uptime = v
            }
        }
    }

    // ===== تشغيل أولي للمعلومات الثابتة =====
    Timer {
        interval: 100
        running:  true
        repeat:   false
        onTriggered: {
            kernelProc.running   = true
            hostnameProc.running = true
            cpuNameProc.running  = true
            osProc.running       = true
            ipProc.running       = true
            uptimeProc.running   = true
        }
    }

    // ===== تحديث CPU + RAM + Disk كل ثانيتين =====
    Timer {
        interval:         2000
        running:          true
        repeat:           true
        triggeredOnStart: true
        onTriggered: {
            cpuProc.running  = false; cpuProc.running  = true
            ramProc.running  = false; ramProc.running  = true
            diskProc.running = false; diskProc.running = true
        }
    }

    // ===== تحديث GPU كل 3 ثوان =====
    Timer {
        interval:         3000
        running:          true
        repeat:           true
        triggeredOnStart: true
        onTriggered: {
            gpuProc.running = false
            gpuProc.running = true
        }
    }

    // ===== تحديث الشبكة كل ثانيتين =====
    Timer {
        interval:         2000
        running:          true
        repeat:           true
        triggeredOnStart: true
        onTriggered: {
            netProc.running = false
            netProc.running = true
        }
    }

    // ===== تحديث Uptime كل دقيقة =====
    Timer {
        interval: 60000
        running:  true
        repeat:   true
        onTriggered: {
            uptimeProc.running = false
            uptimeProc.running = true
        }
    }
}
