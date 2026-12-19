# Inside Out
 
> Your computer has feelings.
 
Inside Out is a system-monitoring tool for Linux that turns the health of
your own computer into a creature living on a web page. Behind the face is
a real monitoring system: Bash scripts that collect metrics from `/proc`
and `/sys`, a recorded history, alerts, a trend-based prediction, defensive
security checks and a web page in HTML, CSS and JavaScript.
 
Built for the Operating Systems course (Project 12, SysPet), College of
Computing and Information Technology, AASTMT.
 
## The pet's moods
 
| Mood | When | Part |
|---|---|---|
| Happy | everything is below the warning levels | face |
| Tired | CPU usage or load average above the limit | senses |
| Hungry | free disk space below the limit | senses |
| Feverish | temperature high (no sensor in a VM: too many zombie processes) | senses |
| Scared | a security event from the guard dog | guard dog |
| Worried | the brain predicts trouble in the next 30 minutes | brain |
| Sleeping | very low CPU for several minutes | face |
 
The page picks the first matching mood in this order:
scared, feverish, hungry, tired, worried, sleeping, happy.
 
## How it fits together
 
    /proc  /sys  df  ss  ps  sha256sum
            |
    collector/collect.sh  (senses)  --> data/history.csv, recent.csv,
            |                           thresholds.json, alerts.log
            |
    brain/brain.sh        (brain)   --> data/prediction.json
    guard/guard.sh        (guard)   --> data/alerts.log (GUARD lines)
            |
    web/  (face)  reads everything in data/ and shows the pet
    run.sh starts all four parts and serves the page on port 8080
 
## Requirements
 
Linux, WSL or a Linux virtual machine with:
 
    bash, awk, python3, ss (iproute2), ps (procps), sha256sum, git
 
Install the extras on Debian, Ubuntu or Kali:
 
    sudo apt update
    sudo apt install -y python3 iproute2 procps git
 
## Run
 
    git clone <repository-url>
    cd inside-out
    ./run.sh
 
Open http://localhost:8080 and wait 10 to 20 seconds for the first data.
Press Ctrl+C in the terminal to stop everything.
 
If you get "permission denied", run `chmod +x run.sh` first.
 
Optional settings can be given on the command line:
 
    INTERVAL=2 CPU_T=60 ./run.sh
 
| Setting | Default | Meaning |
|---|---|---|
| `INTERVAL` | 5 | seconds between samples |
| `CPU_T` | 70 | CPU % where the pet gets tired |
| `LOAD_T` | 2 | load average where the pet gets tired |
| `DISK_T` | 10 | free disk % where the pet gets hungry |
| `TEMP_T` | 80 | temperature (C) where the pet gets feverish |
| `ZOMBIE_T` | 3 | zombie processes that count as a fever |
| `PORT` | 8080 | web page port |
| `WHITELIST` | a few common programs | process names the guard dog ignores |
 
## Try it: make the pet change mood
 
Open a second terminal.
 
| Experiment | Command | Expected mood |
|---|---|---|
| Heavy CPU | `yes > /dev/null` (stop with Ctrl+C) | tired, then scared (unknown busy process) |
| Full disk | `fallocate -l 1G big.tmp`, then `rm big.tmp` | hungry if free space drops below the limit |
| New port | `python3 -m http.server 9999` | scared |
| Idle | do nothing for a few minutes | sleeping |
 
## The four parts
 
| Part | Folder | Branch | Owner |
|---|---|---|---|
| Senses: collect and log | `collector/` | `senses` | |
| Face and skeleton: web page, run script, README | `web/`, `run.sh` | `face` | |
| Brain: predict | `brain/` | `brain` | |
| Guard dog: protect | `guard/` | `guard-dog` | |
 
### Senses (`collector/collect.sh`)
Reads CPU (from two readings of `/proc/stat`), memory (`/proc/meminfo`),
free disk (`df`), load (`/proc/loadavg`), temperature
(`/sys/class/thermal`) and zombie processes (`/proc/*/stat`). Writes one
CSV line every `INTERVAL` seconds and raises an alert only when a limit is
first crossed, not on every sample.
 
### Brain (`brain/brain.sh`)
Fits a straight line (least squares, in awk) to the recent history of CPU
and free disk and extends it 30 minutes ahead. If the prediction crosses a
limit, it writes `worried: true` with a reason to `data/prediction.json`.
 
### Guard dog (`guard/guard.sh`)
Four checks, each writing a GUARD alert that scares the pet:
1. new listening ports (`ss -tuln`)
2. changed files (`sha256sum` of `/etc/passwd` and `/etc/hosts`)
3. unknown high-CPU processes (`ps`, with a whitelist)
4. failed logins (`/var/log/auth.log`, only if readable)
 
### Face (`web/`)
`index.html`, `style.css` and `app.js` show the face, live numbers, the
brain's reason and the last 5 alerts, refreshing every 3 seconds.
`report.html` shows the last hour: a statistics table, a CPU line chart
and the alerts.
 
## Data files (`data/`, created at run time, not committed)
 
| File | Written by | Content |
|---|---|---|
| `history.csv` | senses | `ts,cpu,mem,disk_free,load,temp,zombies` |
| `recent.csv` | senses | last 120 lines of the history |
| `thresholds.json` | senses | the limits the page uses |
| `alerts.log` | senses, guard | `time|SENSES or GUARD|message` |
| `prediction.json` | brain | `ts, worried, reason, cpu_pred, disk_pred` |
 
## Project layout
 
    inside-out/
    |-- collector/collect.sh
    |-- brain/brain.sh
    |-- guard/guard.sh
    |-- web/  (index.html, style.css, app.js, report.html)
    |-- run.sh
    |-- DESIGN.md      our design choices
    |-- AI_LOG.md      every use of AI tools
    |-- README.md
    |-- evidence/      stress diary, bug stories, decision log
    `-- .gitignore
 
## Our creature
 
- Name: ____
- Personality: ____
- Faces drawn by:
 
| Mood | Face | Drawn by |
|---|---|---|
| happy | | |
| tired | | |
| hungry | | |
| feverish | | |
| scared | | |
| worried | | |
| sleeping | | |
 
## Evidence
 
Everything is in `evidence/`: the stress diary (3 experiments per member,
with screenshots showing username and hostname and the matching history
lines), 3 bug stories and the decision log. Our design choices (log
format, thresholds, personality, extra metric, report style) are in
`DESIGN.md`.
 
## Team workflow
 
One repository, one branch per part (`senses`, `face`, `brain`,
`guard-dog`). Each member commits to their own branch and merges into
`main` through a pull request that another member reviews.
 
## Known limits
 
- The guard dog's process check uses lifetime CPU average from `ps`, so a
  new busy process takes a few seconds to be noticed.
- The guard dog may report the web server's own port if it starts first.
- The brain needs a few minutes of history and cannot predict sudden spikes.
- Temperature is not available in most virtual machines, so zombie
  processes are our extra metric for the feverish mood.
 
## Team
 
| Name | Part |
|---|---|
| | |
| | |
| | |
| | |
 
Assistant lecturers: Eng. Youssef Ahmed Mehanna, Eng. Islam Ahmed,
Eng. Moustafa Elshenawy.
 
