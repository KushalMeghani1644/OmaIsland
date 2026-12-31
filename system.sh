#!/usr/bin/env bash
# Read-only system probe for the Island's system card, process viewer and storage menu.
# --quick returns CPU, memory, network, load, uptime and temperature sensors.
# --full adds the process table and open Hyprland windows.
# --storage returns mounted filesystems, inode usage and swap statistics.
set -u

mode="--quick"
case "${1:---quick}" in
  --quick) mode="--quick" ;;
  --full) mode="--full" ;;
  --storage) mode="--storage" ;;
  *)
    echo "usage: system.sh [--quick|--full|--storage]" >&2
    exit 2
    ;;
esac

export LC_ALL=C
parent_pid=$PPID

now_ms() {
  local value
  value=$(date +%s%3N 2>/dev/null) || value=""
  if [[ "$value" =~ ^[0-9]+$ ]]; then
    printf '%s' "$value"
  else
    printf '%s000' "$(date +%s)"
  fi
}

if [[ "$mode" == "--storage" ]]; then
  # Mounted filesystems: capacity and read-only/removable flags. Pseudo
  # filesystems and transient runtime mounts are left out of the storage list.
  storage_mounts_tsv=$(df -PT -B1 2>/dev/null | awk '
    function keep(type, mount, lower) {
      lower = tolower(type)
      if (type ~ /^(tmpfs|devtmpfs|squashfs|proc|sysfs|devpts|cgroup|cgroup2|pstore|securityfs|debugfs|tracefs|configfs|fusectl|mqueue|hugetlbfs|bpf|autofs|nsfs|ramfs|rpc_pipefs|efivarfs|selinuxfs|binfmt_misc)$/) return 0
      if (type == "overlay" && mount != "/") return 0
      if (lower ~ /^fuse\.(gvfs|portal|snapfuse)/) return 0
      if (lower ~ /appimage/) return 0
      if (mount ~ /^\/tmp\/\.mount_/) return 0
      if (mount ~ /^\/snap(\/|$)/) return 0
      return 1
    }
    BEGIN {
      while ((getline line < "/proc/mounts") > 0) {
        split(line, fields, " ")
        if (length(fields) >= 4) {
          mount = fields[2]
          gsub(/\\040/, " ", mount)
          gsub(/\\011/, "\t", mount)
          mount_options[mount] = fields[4]
        }
      }
      close("/proc/mounts")
    }
    NR > 1 {
      type = $2
      mount = $7
      for (i = 8; i <= NF; i++) mount = mount " " $i
      if (!keep(type, mount)) next
      total = $3 + 0
      used = $4 + 0
      available = $5 + 0
      percent = $6
      sub(/%$/, "", percent)
      percent = percent + 0
      read_only = (mount_options[mount] ~ /(^|,)ro(,|$)/) ? "true" : "false"
      removable = (mount ~ /^\/(run\/media|media)\//) ? "true" : "false"
      device = $1
      gsub(/\t/, " ", device)
      gsub(/\t/, " ", mount)
      print device "\t" type "\t" total "\t" used "\t" available "\t" percent "\t" read_only "\t" removable "\t" mount
    }
  ')
  storage_inodes_tsv=$(df -PT -i 2>/dev/null | awk '
    NR > 1 {
      mount = $7
      for (i = 8; i <= NF; i++) mount = mount " " $i
      total = $3
      if (total !~ /^[0-9]+$/ || total + 0 <= 0) next
      used = $4 + 0
      available = $5 + 0
      percent = $6
      sub(/%$/, "", percent)
      percent = percent + 0
      gsub(/\t/, " ", mount)
      print mount "\t" total "\t" used "\t" available "\t" percent
    }
  ')
  storage_mounts_json=$(printf '%s' "$storage_mounts_tsv" | jq -R -s '
    split("\n") | map(select(length > 0) | split("\t") | {
      device: .[0],
      type: .[1],
      total: (try ((.[2] // "0") | tonumber) catch 0),
      used: (try ((.[3] // "0") | tonumber) catch 0),
      available: (try ((.[4] // "0") | tonumber) catch 0),
      percent: (try ((.[5] // "0") | tonumber) catch 0),
      readOnly: (.[6] == "true"),
      removable: (.[7] == "true"),
      mount: .[8]
    })
  ') || storage_mounts_json="[]"
  [[ "$storage_mounts_json" == \[* ]] || storage_mounts_json="[]"
  storage_inodes_json=$(printf '%s' "$storage_inodes_tsv" | jq -R -s '
    reduce (split("\n") | map(select(length > 0) | split("\t")))[] as $row ({};
      .[$row[0]] = {
        total: (try (($row[1] // "0") | tonumber) catch 0),
        used: (try (($row[2] // "0") | tonumber) catch 0),
        available: (try (($row[3] // "0") | tonumber) catch 0),
        percent: (try (($row[4] // "0") | tonumber) catch 0)
      }
    )
  ') || storage_inodes_json="{}"
  [[ "$storage_inodes_json" == \{* ]] || storage_inodes_json="{}"

  swap_total_kb=0
  swap_free_kb=0
  while read -r key value _; do
    case "$key" in
      SwapTotal:) swap_total_kb=${value:-0} ;;
      SwapFree:) swap_free_kb=${value:-0} ;;
    esac
  done < /proc/meminfo
  [[ "$swap_total_kb" =~ ^[0-9]+$ ]] || swap_total_kb=0
  [[ "$swap_free_kb" =~ ^[0-9]+$ ]] || swap_free_kb=0
  swap_total=$((swap_total_kb * 1024))
  swap_free=$((swap_free_kb * 1024))
  (( swap_free > swap_total )) && swap_free=$swap_total
  swap_used=$((swap_total - swap_free))
  swap_percent=0
  if (( swap_total > 0 )); then
    swap_percent=$(( (swap_used * 100 + swap_total / 2) / swap_total ))
  fi

  jq -n \
    --argjson ts "$(now_ms)" \
    --argjson swap_total "$swap_total" \
    --argjson swap_used "$swap_used" \
    --argjson swap_free "$swap_free" \
    --argjson swap_percent "$swap_percent" \
    --argjson mounts "$storage_mounts_json" \
    --argjson inodes "$storage_inodes_json" \
    '{
      ts: $ts,
      swap: { total: $swap_total, used: $swap_used, free: $swap_free, percent: $swap_percent },
      mounts: ($mounts | map(. + { inodes: ($inodes[.mount] // null) }))
    }'
  exit 0
fi

# Aggregate CPU counters, matching SystemModel.cpu()/cpuUsage().
read -r -a cpu_fields <<< "$(head -n 1 /proc/stat 2>/dev/null)"
cpu_total=0
for ((i = 1; i < ${#cpu_fields[@]}; i++)); do
  cpu_total=$((cpu_total + cpu_fields[i]))
done
cpu_idle=$(( ${cpu_fields[4]:-0} + ${cpu_fields[5]:-0} ))

mem_total=0
mem_available=-1
mem_free=0
mem_buffers=0
mem_cached=0
swap_total=0
swap_free=0
while read -r key value _; do
  case "$key" in
    MemTotal:) mem_total=$((value)) ;;
    MemAvailable:) mem_available=$((value)) ;;
    MemFree:) mem_free=$((value)) ;;
    Buffers:) mem_buffers=$((value)) ;;
    Cached:) mem_cached=$((value)) ;;
    SwapTotal:) swap_total=$((value)) ;;
    SwapFree:) swap_free=$((value)) ;;
  esac
done < /proc/meminfo
if (( mem_available < 0 )); then
  mem_available=$((mem_free + mem_buffers + mem_cached))
fi
mem_used=$((mem_total - mem_available))
(( mem_used < 0 )) && mem_used=0
mem_percent=0
if (( mem_total > 0 )); then
  mem_percent=$(( (mem_used * 100 + mem_total / 2) / mem_total ))
fi

read -r load1 load5 load15 _ < /proc/loadavg
read -r uptime _ < /proc/uptime

cores=$(nproc 2>/dev/null) || cores=""
if [[ ! "$cores" =~ ^[0-9]+$ ]] || (( cores < 1 )); then
  cores=$(grep -c '^processor' /proc/cpuinfo 2>/dev/null) || cores=1
fi
if [[ ! "$cores" =~ ^[0-9]+$ ]] || (( cores < 1 )); then
  cores=1
fi

clk=$(getconf CLK_TCK 2>/dev/null) || clk=""
if [[ ! "$clk" =~ ^[0-9]+$ ]] || (( clk < 1 )); then
  clk=100
fi
page_kb=$(getconf PAGESIZE 2>/dev/null) || page_kb=4096
if [[ ! "$page_kb" =~ ^[0-9]+$ ]] || (( page_kb < 1 )); then
  page_kb=4096
fi
page_kb=$((page_kb / 1024))
(( page_kb < 1 )) && page_kb=1

net_json=$(awk '
  NR > 2 {
    line = $0
    sub(/^[ \t]+/, "", line)
    split(line, parts, ":")
    name = parts[1]
    if (name == "lo") next
    data = parts[2]
    sub(/^[ \t]+/, "", data)
    count = split(data, fields, /[ \t]+/)
    if (count >= 9) {
      rx += fields[1]
      tx += fields[9]
    }
  }
  END { printf "[%.0f,%.0f]", rx, tx }
' /proc/net/dev 2>/dev/null) || net_json="[0,0]"
[[ "$net_json" =~ ^\[[0-9]+,[0-9]+\]$ ]] || net_json="[0,0]"

sanitize() {
  local value=${1//$'\t'/ }
  value=${value//$'\n'/ }
  value=${value//$'\r'/ }
  value=${value//$'\x1f'/ }
  printf '%s' "$value"
}

sensor_tsv=""
for hw in /sys/class/hwmon/hwmon*; do
  [[ -d "$hw" ]] || continue
  name=""
  if [[ -r "$hw/name" ]]; then
    IFS= read -r name < "$hw/name" || name=""
  fi
  [[ -n "$name" ]] || name="hwmon"
  name=$(sanitize "$name")
  for input in "$hw"/temp*_input; do
    [[ -r "$input" ]] || continue
    base=${input%_input}
    label=""
    if [[ -r "${base}_label" ]]; then
      IFS= read -r label < "${base}_label" || label=""
    fi
    [[ -n "$label" ]] || label="temp"
    label=$(sanitize "$label")
    raw=""
    IFS= read -r raw < "$input" || raw=""
    [[ "$raw" =~ ^-?[0-9]+$ ]] || continue
    sensor_tsv+="${name}"$'\t'"${label}"$'\t'"${raw}"$'\n'
  done
done
for zone in /sys/class/thermal/thermal_zone*; do
  [[ -r "$zone/temp" ]] || continue
  type=""
  if [[ -r "$zone/type" ]]; then
    IFS= read -r type < "$zone/type" || type=""
  fi
  [[ -n "$type" ]] || type="thermal"
  type=$(sanitize "$type")
  raw=""
  IFS= read -r raw < "$zone/temp" || raw=""
  [[ "$raw" =~ ^-?[0-9]+$ ]] || continue
  sensor_tsv+="thermal"$'\t'"${type}"$'\t'"${raw}"$'\n'
done
sensors_json=$(printf '%s' "$sensor_tsv" | jq -R -s '
  split("\n") | map(select(length > 0) | split("\t") | {
    name: .[0], label: .[1], value: ((.[2] | tonumber) / 1000)
  })
') || sensors_json="[]"
[[ "$sensors_json" == \[* ]] || sensors_json="[]"

processes_json="[]"
clients_json="[]"
if [[ "$mode" == "--full" ]]; then
  process_tsv=""
  for proc_dir in /proc/[0-9]*; do
    pid=${proc_dir#/proc/}
    [[ "$pid" =~ ^[0-9]+$ ]] || continue
    [[ "$pid" == "$$" ]] && continue
    [[ -r "$proc_dir/stat" ]] || continue
    line=""
    IFS= read -r line < "$proc_dir/stat" || continue
    rest=${line##*) }
    read -r -a fields <<< "$rest"
    ((${#fields[@]} >= 22)) || continue
    state=${fields[0]}
    ppid=${fields[1]}
    [[ "$ppid" =~ ^-?[0-9]+$ ]] || ppid=0
    utime=${fields[11]:-0}
    stime=${fields[12]:-0}
    threads=${fields[17]:-1}
    start=${fields[19]:-0}
    rss_pages=${fields[21]:-0}
    [[ "$utime" =~ ^-?[0-9]+$ ]] || utime=0
    [[ "$stime" =~ ^-?[0-9]+$ ]] || stime=0
    [[ "$threads" =~ ^-?[0-9]+$ ]] || threads=1
    [[ "$start" =~ ^-?[0-9]+$ ]] || start=0
    [[ "$rss_pages" =~ ^-?[0-9]+$ ]] || rss_pages=0
    comm=""
    if [[ -r "$proc_dir/comm" ]]; then
      IFS= read -r comm < "$proc_dir/comm" || comm=""
    fi
    [[ -n "$comm" ]] || comm="unknown"
    comm=${comm//$'\t'/ }
    comm=${comm//$'\n'/ }
    comm=${comm//$'\r'/ }
    comm=${comm//$'\x1f'/ }
    cmd=""
    if [[ -r "$proc_dir/cmdline" ]] && mapfile -d '' -t argv < "$proc_dir/cmdline" 2>/dev/null; then
      if ((${#argv[@]} > 0)); then
        cmd="${argv[*]}"
      fi
    fi
    if [[ -z "$cmd" ]]; then
      cmd="[$comm]"
    fi
    cmd=${cmd//$'\t'/ }
    cmd=${cmd//$'\n'/ }
    cmd=${cmd//$'\r'/ }
    cmd=${cmd//$'\x1f'/ }
    rss_kb=$((rss_pages * page_kb))
    ticks=$((utime + stime))
    process_tsv+="${pid}"$'\t'"${ppid}"$'\t'"${state}"$'\t'"${comm}"$'\t'"${rss_kb}"$'\t'"${ticks}"$'\t'"${threads}"$'\t'"${start}"$'\t'"${cmd}"$'\n'
  done
  processes_json=$(printf '%s' "$process_tsv" | jq -R -s '
    split("\n") | map(select(length > 0) | split("\t") | {
      pid: (.[0] | tonumber),
      ppid: (.[1] | tonumber),
      state: .[2],
      comm: .[3],
      rss: (.[4] | tonumber),
      ticks: (.[5] | tonumber),
      threads: (.[6] | tonumber),
      start: (.[7] | tonumber),
      cmd: .[8]
    })
  ') || processes_json="[]"
  [[ "$processes_json" == \[* ]] || processes_json="[]"

  if command -v hyprctl >/dev/null 2>&1; then
    clients_json=$(hyprctl -j clients 2>/dev/null | jq -c '
      if type == "array" then map({
        pid: (.pid // 0),
        class: (.class // ""),
        title: (.title // ""),
        address: (.address // ""),
        workspace: ((.workspace // {}) | (.name // ""))
      }) else [] end
    ' 2>/dev/null) || clients_json="[]"
  fi
  [[ "$clients_json" == \[* ]] || clients_json="[]"
fi

jq -n \
  --argjson ts "$(now_ms)" \
  --argjson cpu "[$cpu_total,$cpu_idle]" \
  --argjson mem_total "$mem_total" \
  --argjson mem_available "$mem_available" \
  --argjson mem_used "$mem_used" \
  --argjson mem_percent "$mem_percent" \
  --argjson swap_total "$swap_total" \
  --argjson swap_free "$swap_free" \
  --argjson load "[$load1,$load5,$load15]" \
  --argjson uptime "$uptime" \
  --argjson cores "$cores" \
  --argjson clk "$clk" \
  --argjson sensors "$sensors_json" \
  --argjson net "$net_json" \
  --argjson processes "$processes_json" \
  --argjson clients "$clients_json" \
  --argjson parent_pid "$parent_pid" \
  '{
    ts: $ts,
    cpu: $cpu,
    mem: {
      total: $mem_total,
      available: $mem_available,
      used: $mem_used,
      percent: $mem_percent
    },
    swap: { total: $swap_total, free: $swap_free },
    load: $load,
    uptime: $uptime,
    cores: $cores,
    clk: $clk,
    sensors: $sensors,
    net: $net,
    processes: $processes,
    clients: $clients,
    parentPid: $parent_pid
  }'
