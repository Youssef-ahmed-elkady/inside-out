# SysPet: <your creature's name>
Run: `docker compose up --build`, then open http://localhost:8080 (report: /report.html).

## Parts and owners (fill in)
| Part | Owner | Branch |
|---|---|---|
| Senses (collector/) | | senses |
| Face & skeleton (web/, compose, README) | | face |
| Brain (brain/) | | brain |
| Guard dog (guard/) | | guard-dog |

## Mood faces drawn by (fill in; one face per member at least)
happy / tired / hungry / feverish / scared / worried / sleeping: ____

## Layout
collector -> data/history.csv, alerts.log; brain -> prediction.json; guard -> alerts.log (GUARD); web reads all of them.
