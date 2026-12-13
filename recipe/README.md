# The Salesforce → Azure recipe, on one page

| # | Step | What it means | Template |
|---|------|---------------|----------|
| 1 | **Extract** | Pull changed records only (`SystemModstamp` watermark), Bulk API for big objects | [incremental load](../sql/incremental-load.md) |
| 2 | **Land raw** | Write the extract untouched to bronze, append-only, by load date | [migration checklist](../migration-checklist/README.md) |
| 3 | **Clean** | Fix dates, currencies, picklists in silver; failed rows go to quarantine, never dropped | [cleaning rules](../cleaning-rules/README.md) · [quarantine](../quarantine/README.md) |
| 4 | **Gold tables** | One table per business question, built for the dashboard | [gold tables](../gold-tables/README.md) |
| 5 | **Write back** | Upsert to Salesforce on an External ID, never insert | [external ID](../external-id/README.md) · [MERGE](../merge-upsert/README.md) |
| 6 | **Reconcile** | Salesforce count = silver + quarantine, totals match, before go-live | [reconcile](../reconcile/README.md) |
| 7 | **Alert** | Every failure (and every "succeeded but wrong") pings email or Teams | [alerts](../alerts/README.md) |

```
Salesforce ──extract──▶ bronze (raw) ──clean──▶ silver ──model──▶ gold ──▶ Power BI
     ▲                        │                  │
     └──upsert on External ID─┘   quarantine ◀───┘      reconcile + alert at every step
```

Data Kitchen Part 15 · Sharath Sriramoju
