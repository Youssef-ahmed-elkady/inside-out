#!/bin/bash
# BRAIN: least-squares trend on recent history, extrapolated AHEAD_MIN minutes
DATA=${DATA:-/data}; INTERVAL=${INTERVAL:-5}; WINDOW=${WINDOW:-360}; AHEAD_MIN=${AHEAD_MIN:-30}
CPU_T=${CPU_T:-70}; DISK_T=${DISK_T:-10}; EVERY=${EVERY:-30}
HIST=$DATA/history.csv; OUT=$DATA/prediction.json
steps=$((AHEAD_MIN*60/INTERVAL))
while true; do
  sleep "$EVERY"
  [ -s "$HIST" ] || continue
  tail -n +2 "$HIST" | tail -n "$WINDOW" | awk -F, -v steps=$steps -v ct=$CPU_T -v dt=$DISK_T -v now=$(date +%s) -v m=$AHEAD_MIN '
    {n++; x=n; sx+=x; sxx+=x*x; c+=$2; cxy+=x*$2; d+=$4; dxy+=x*$4}
    END{
      if(n<12){printf "{\"ts\":%d,\"worried\":false,\"reason\":\"learning normal... only %d samples\"}\n",now,n; exit}
      den=n*sxx-sx*sx
      bc=(n*cxy-sx*c)/den; ac=(c-bc*sx)/n; pc=ac+bc*(n+steps)
      bd=(n*dxy-sx*d)/den; ad=(d-bd*sx)/n; pd=ad+bd*(n+steps)
      if(pc>100)pc=100; if(pc<0)pc=0; if(pd>100)pd=100; if(pd<0)pd=0
      w="false"; r=sprintf("trend looks fine: CPU ~%.0f%%, free disk ~%.0f%% in %d min",pc,pd,m)
      if(pc>=ct){w="true"; r=sprintf("CPU trend reaches %.0f%% in %d min (limit %d%%)",pc,m,ct)}
      else if(pd<dt){w="true"; r=sprintf("free disk trend drops to %.0f%% in %d min (limit %d%%)",pd,m,dt)}
      printf "{\"ts\":%d,\"worried\":%s,\"reason\":\"%s\",\"cpu_pred\":%.1f,\"disk_pred\":%.1f}\n",now,w,r,pc,pd
    }' > "$DATA/.pred" && mv "$DATA/.pred" "$OUT"
done
