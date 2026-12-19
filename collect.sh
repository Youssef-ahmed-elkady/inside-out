#!/bin/bash
# SENSES: one CSV line every INTERVAL seconds -> history.csv, alerts -> alerts.log
INTERVAL=${INTERVAL:-5}; DATA=${DATA:-/data}
CPU_T=${CPU_T:-70}; LOAD_T=${LOAD_T:-2}; DISK_T=${DISK_T:-10}
TEMP_T=${TEMP_T:-80}; ZOMBIE_T=${ZOMBIE_T:-3}; SLEEP_CPU=${SLEEP_CPU:-3}; SLEEP_N=${SLEEP_N:-36}
HIST=$DATA/history.csv; ALERTS=$DATA/alerts.log
mkdir -p "$DATA"; touch "$ALERTS"
[ -s "$HIST" ] || echo "ts,cpu,mem,disk_free,load,temp,zombies" > "$HIST"
printf '{"cpu":%s,"load":%s,"disk":%s,"temp":%s,"z":%s,"sleep_cpu":%s,"sleep_n":%s,"interval":%s}\n' \
  $CPU_T $LOAD_T $DISK_T $TEMP_T $ZOMBIE_T $SLEEP_CPU $SLEEP_N $INTERVAL > "$DATA/thresholds.json"

alert(){ echo "$(date +%s)|SENSES|$1" >> "$ALERTS"; }
ge(){ awk -v a="$1" -v b="$2" 'BEGIN{print (a>=b)?1:0}'; }
declare -A st
# alert only when a condition becomes true (not on every sample)
check(){ if [ "$2" = 1 ]; then [ "${st[$1]}" = 1 ] || alert "$3"; st[$1]=1; else st[$1]=0; fi; }
cpu_sample(){ awk '/^cpu /{t=0;for(i=2;i<=8;i++)t+=$i;print t,$5+$6}' /proc/stat; }

read pt pi < <(cpu_sample); n=0
while true; do
  sleep "$INTERVAL"
  read t i < <(cpu_sample)
  cpu=$(awk -v t=$t -v pt=$pt -v i=$i -v pi=$pi 'BEGIN{d=t-pt;printf "%.1f",(d>0)?100*(d-(i-pi))/d:0}')
  pt=$t; pi=$i
  mem=$(awk '/MemTotal/{t=$2}/MemAvailable/{a=$2}END{printf "%.1f",100*(t-a)/t}' /proc/meminfo)
  disk=$(df -P "$DATA" | awk 'NR==2{gsub("%","",$5);print 100-$5}')
  load=$(cut -d' ' -f1 /proc/loadavg)
  temp=0
  for f in /sys/class/thermal/thermal_zone*/temp; do
    [ -r "$f" ] && { temp=$(awk '{printf "%.0f",$1/1000}' "$f"); break; }
  done
  z=$(cat /proc/[0-9]*/stat 2>/dev/null | awk '{print $3}' | grep -c '^Z')
  echo "$(date +%s),$cpu,$mem,$disk,$load,$temp,$z" >> "$HIST"

  check cpu  "$(ge $cpu $CPU_T)"   "CPU at ${cpu}% (limit ${CPU_T}%)"
  check load "$(ge $load $LOAD_T)" "Load average ${load} (limit ${LOAD_T})"
  check disk "$(ge $DISK_T $disk)" "Only ${disk}% disk free (limit ${DISK_T}%)"
  check temp "$(ge $temp $TEMP_T)" "Temperature ${temp}C (limit ${TEMP_T}C)"
  check zomb "$(ge $z $ZOMBIE_T)"  "${z} zombie processes (limit ${ZOMBIE_T})"

  { head -1 "$HIST"; tail -n +2 "$HIST" | tail -n 120; } > "$DATA/.recent" && mv "$DATA/.recent" "$DATA/recent.csv"
  n=$((n+1))
  if [ $((n%500)) = 0 ]; then { head -1 "$HIST"; tail -n 20000 "$HIST"; } > "$DATA/.h" && mv "$DATA/.h" "$HIST"; fi
done
