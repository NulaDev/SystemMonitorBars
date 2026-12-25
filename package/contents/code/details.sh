#!/bin/sh
# Prints key=value lines with extra details for the System Monitor dropdown.
# usage: details.sh cpu|ram|gpu|vram|disk|net
rd() { [ -r "$1" ] && cat "$1" 2>/dev/null; }
case "$1" in
cpu)
  echo "model=$(grep -m1 'model name' /proc/cpuinfo | cut -d: -f2 | sed 's/^ *//')"
  echo "threads=$(grep -c '^processor' /proc/cpuinfo)"
  awk '/^cpu MHz/{s+=$4;n++;if($4>m)m=$4} END{if(n>0) printf "mhz_avg=%d\nmhz_top=%d\n", s/n, m}' /proc/cpuinfo
  v=$(rd /sys/devices/system/cpu/cpu0/cpufreq/cpuinfo_max_freq); [ -n "$v" ] && echo "mhz_cap=$((v/1000))"
  v=$(rd /sys/devices/system/cpu/cpu0/cpufreq/scaling_governor); [ -n "$v" ] && echo "gov=$v"
  echo "load=$(cut -d' ' -f1-3 /proc/loadavg)"
  echo "procs=$(cut -d' ' -f4 /proc/loadavg)"
  echo "uptime=$(cut -d' ' -f1 /proc/uptime)"
  ;;
ram)
  awk '/^MemTotal/{t=$2}/^MemAvailable/{a=$2}/^MemFree/{f=$2}/^Buffers/{b=$2}/^Cached/{c=$2}/^Shmem:/{s=$2} END{printf "total=%d\navail=%d\nfree=%d\nbuffers=%d\ncached=%d\nshmem=%d\n",t*1024,a*1024,f*1024,b*1024,c*1024,s*1024}' /proc/meminfo
  ;;
gpu|vram)
  for d in /sys/class/drm/card*/device; do
    [ -r "$d/gpu_busy_percent" ] || continue
    addr=$(basename "$(readlink -f "$d")")
    n=$(lspci -s "$addr" 2>/dev/null | sed 's/^[^:]*:[^:]*: //; s/^[^:]*: //')
    [ -n "$n" ] && echo "name=$n"
    echo "busy=$(rd $d/gpu_busy_percent)"
    for k in mem_busy_percent mem_info_vram_used mem_info_vram_total mem_info_vis_vram_used mem_info_vis_vram_total mem_info_gtt_used mem_info_gtt_total; do
      v=$(rd "$d/$k"); [ -n "$v" ] && echo "$k=$v"
    done
    for h in "$d"/hwmon/hwmon*; do
      for k in temp1_input temp2_input temp3_input power1_average power1_input power1_cap fan1_input freq1_input freq2_input; do
        v=$(rd "$h/$k"); [ -n "$v" ] && echo "$k=$v"
      done
      break
    done
    v=$(grep '\*' "$d/pp_dpm_sclk" 2>/dev/null | sed 's/[^0-9]*\([0-9]*\)[Mm][Hh]z.*/\1/'); [ -n "$v" ] && echo "sclk=$v"
    v=$(grep '\*' "$d/pp_dpm_mclk" 2>/dev/null | sed 's/[^0-9]*\([0-9]*\)[Mm][Hh]z.*/\1/'); [ -n "$v" ] && echo "mclk=$v"
    break
  done
  ;;
disk)
  echo "ts=$(date +%s.%N)"
  awk '$3 ~ /^(nvme[0-9]+n[0-9]+|sd[a-z]+|vd[a-z]+|mmcblk[0-9]+)$/ {print "io:"$3":"$6":"$10}' /proc/diskstats
  for b in /sys/block/*; do
    n=$(basename "$b")
    case "$n" in nvme*n[0-9]|sd[a-z]|vd[a-z]) m=$(rd "$b/device/model" | sed 's/ *$//'); [ -n "$m" ] && echo "model:$n:$m";; esac
  done
  for h in /sys/class/hwmon/hwmon*; do
    [ "$(rd $h/name)" = nvme ] && echo "nvmetemp=$(rd $h/temp1_input)"
  done
  ;;
net)
  i=$(ip route show default 2>/dev/null | awk '{for(j=1;j<NF;j++) if($j=="dev"){print $(j+1);exit}}')
  [ -z "$i" ] && exit 0
  echo "iface=$i"
  echo "ip=$(ip -4 -o addr show dev "$i" 2>/dev/null | awk '{print $4;exit}')"
  echo "rx=$(rd /sys/class/net/$i/statistics/rx_bytes)"
  echo "tx=$(rd /sys/class/net/$i/statistics/tx_bytes)"
  v=$(rd /sys/class/net/$i/speed); [ -n "$v" ] && echo "linkspeed=$v"
  [ -d "/sys/class/net/$i/wireless" ] && echo "wifi=1"
  ;;
esac
exit 0
