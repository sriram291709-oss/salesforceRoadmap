# Quarantine table: nothing vanishes silently

When a row fails validation, most pipelines drop it. Nobody gets an alert, and the numbers are quietly wrong. This template sends every failed row to a quarantine table instead, with the rule it broke, so you can fix it and replay it.

Built for Salesforce data landing in Databricks (bronze → silver). Works the same in plain Spark SQL.

## How it works

1. Every validation rule is one SQL condition with a name.
2. Rows that pass all rules go to the clean (silver) table.
3. Rows that fail any rule go to `quarantine.<object>` with the failed rule names, the reason, the load time and the original values.
4. After every load: `clean + quarantine = raw`. If not, the load fails.
5. Alert when quarantine grows faster than usual.
6. Fix the source (or the rule), then replay quarantined rows on the next run.

## Files

- [`quarantine_template.sql`](quarantine_template.sql): the table, the rules, the split, the reconciliation check and the replay step, with a worked `Opportunity` example.
- [`quarantine_pyspark.py`](quarantine_pyspark.py): the same pattern in PySpark, with the rules kept in one dictionary.

## Rules of thumb

- Never `DROP` or `filter()` a bad row away. Route it.
- Keep the raw values in quarantine. You can't fix what you didn't keep.
- One row can break several rules; store them all.
- Quarantine is a to-do list, not a graveyard: review it weekly.

Data Kitchen Part 9 · Sharath Sriramoju
