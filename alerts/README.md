# Alert on every failure: no more silent pipeline failures

If last night's run failed and nobody was told, tomorrow's meeting runs on wrong numbers. Send an alert on every failure, to email or Teams.

## Option A: Databricks Jobs (built in)

Job → **Job notifications** → *On failure*: add your email, and a Teams destination
(Workspace settings → Notifications → add a **Microsoft Teams** destination with the channel's webhook URL).
Also tick *On duration warning* so a stuck job alerts too.

## Option B: Azure Data Factory

Add an **On Failure** path from each critical activity to a **Web** activity:
```
POST <Teams workflow / incoming webhook URL>
Body: {"text": "ADF pipeline @{pipeline().Pipeline} FAILED in run @{pipeline().RunId}: @{activity('Copy_Salesforce').error.message}"}
```
Or set an **Azure Monitor alert** on the metric *Failed pipeline runs > 0* with an action group (email + Teams).

## Option C: inside a notebook (any scheduler)

```python
import requests, traceback

TEAMS_URL = dbutils.secrets.get("alerts", "teams_webhook")

def notify(msg):
    requests.post(TEAMS_URL, json={"text": msg}, timeout=10)

try:
    run_pipeline()
except Exception as e:
    notify(f"Pipeline FAILED: {e}\n{traceback.format_exc()[-1500:]}")
    raise   # keep the job marked as failed
```

## Also alert on "succeeded but wrong"

- Quarantine rows jumped vs the usual batch (see the quarantine template, Part 9).
- Reconciliation check failed (Part 12).
- Zero rows loaded when you expected some.

Data Kitchen Part 13 · Sharath Sriramoju
