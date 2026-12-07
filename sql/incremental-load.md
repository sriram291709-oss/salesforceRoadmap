# Incremental load template: Salesforce to Azure / Databricks

Load only what changed since the last run. Part 5 of the Data Kitchen series by Sharath (@sharath_data_ai).

## 1. Pull only changed rows (SOQL)

```sql
-- Salesforce (SOQL): only changed rows
SELECT Id, Name, SystemModstamp
FROM Account
WHERE SystemModstamp >= :last_watermark
ORDER BY SystemModstamp

-- then save the new watermark = MAX(SystemModstamp) you loaded
```

## 2. Upsert on Id so overlapping rows do not duplicate

```sql
MERGE INTO silver.account AS t
USING staging.account AS s
  ON t.Id = s.Id
WHEN MATCHED THEN UPDATE SET *
WHEN NOT MATCHED THEN INSERT *;
```

[VERIFY] The `UPDATE SET *` / `INSERT *` form is Databricks / Delta. In SQL Server, list the columns explicitly and end the statement with a semicolon.

## 3. Read these before you trust it

1. Deleted records do not come back. Run a periodic full ID compare, or pull deleted records separately.
2. Use `>=` with an upsert, so rows at the boundary are not missed.
3. Advance the watermark only after the load succeeds.

## 4. Check it

- Run the load twice. Row counts must match.
- Compare source and target counts before you sign off.
- Time your own full load vs incremental load. Do not quote numbers you have not measured.

Test on a sandbox first. Never paste keys or connection strings into any tool.
