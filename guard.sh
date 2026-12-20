#!/bin/bash
# GUARD DOG: 4 checks. Events go to alerts.log as GUARD (the pet gets scared).
DATA=${DATA:-/data}; ALERTS=$DATA/alerts.log; EVERY=${GUARD_EVERY:-10}
HOT=${HOT_CPU:-80}; AUTH_LOG=${AUTH_LOG:-/host/auth.log}
WHITELIST=${WHITELIST:-"dockerd containerd Xorg gnome-shell chrome firefox code"}
WATCH=${WATCH:-"/host/etc/passwd /host/etc/hosts"}
mkdir -p "$DATA"; touch "$ALERTS"
alert(){ echo "$(date +%s)|GUARD|$1" >> "$ALERTS"; }
ports(){ ss -tuln | awk 'NR>1{print $1"/"$5}' | sort -u; }
base_ports=$(ports); base_hash=$(sha256sum $WATCH 2>/dev/null)
fails0=0; [ -r "$AUTH_LOG" ] && fails0=$(grep -c "Failed password" "$AUTH_LOG")
declare -A seen
while true; do
  sleep "$EVERY"
  # 1) new listening ports
  for p in $(comm -13 <(echo "$base_ports") <(ports)); do
    alert "New listening port: $p"; base_ports=$(printf '%s\n%s\n' "$base_ports" "$p" | sort -u)
  done
  # 2) changed files (sha256)
  cur=$(sha256sum $WATCH 2>/dev/null)
  if [ "$cur" != "$base_hash" ]; then alert "Watched file changed (sha256 mismatch)"; base_hash=$cur; fi
  # 3) unknown high-CPU process
  while read -r pid cpu name; do
    [ -z "$pid" ] && continue
    case " $WHITELIST " in *" $name "*) continue;; esac
    [ -n "${seen[$pid]}" ] && continue
    seen[$pid]=1; alert "Unknown busy process: $name (pid $pid, ${cpu}% CPU)"
  done < <(ps -eo pid,pcpu,comm --sort=-pcpu | awk -v h=$HOT 'NR>1 && $2>=h{print $1,$2,$3}')
  # 4) failed logins (only if an auth log is mounted)
  if [ -r "$AUTH_LOG" ]; then
    f=$(grep -c "Failed password" "$AUTH_LOG")
    [ "$f" -gt "$fails0" ] && alert "$((f-fails0)) new failed login(s)"; fails0=$f
  fi
done
