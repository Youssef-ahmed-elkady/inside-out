# Design choices (edit these from YOUR measurements; Git keeps the history)
A. Log format: `ts,cpu,mem,disk_free,load,temp,zombies` (CSV with header). Why: ____
B. Thresholds (from the stress diary): CPU idles at __%, tired at __%; load __; disk __%; temp __. Why: ____
C. Personality: name ____, speaks like ____, habit: ____
D. Extra metric: zombie processes (fever when >= ZOMBIE_T, also used when there is no temperature sensor in a VM). Why: ____
E. Report style: stats table + CPU line chart + alert list (web/report.html). Why: ____
