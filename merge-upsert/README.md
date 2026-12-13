# MERGE: rerun your pipeline 100 times, get zero duplicates

`INSERT` adds a new row every run, so run it twice and every customer appears twice. `MERGE` matches on a stable key first: update if the row exists, insert if it's new. Rerun it as often as you like and the table stays correct.

## Databricks / Delta (Spark SQL)

```sql
MERGE INTO silver.account AS t
USING (
  -- one row per key from this batch (latest change wins)
  SELECT * FROM (
    SELECT s.*, row_number() OVER (PARTITION BY Id ORDER BY SystemModstamp DESC) AS rn
    FROM bronze.account s
    WHERE s.batch_id = :batch_id
  ) WHERE rn = 1
) AS s
ON t.Id = s.Id                      -- the stable key: Salesforce Id or an External ID
WHEN MATCHED AND s.SystemModstamp > t.SystemModstamp THEN UPDATE SET *
WHEN NOT MATCHED THEN INSERT *;
```

## PySpark

```python
from delta.tables import DeltaTable
from pyspark.sql import functions as F, Window

w = Window.partitionBy("Id").orderBy(F.col("SystemModstamp").desc())
latest = (spark.table("bronze.account").filter(F.col("batch_id") == batch_id)
          .withColumn("rn", F.row_number().over(w)).filter("rn = 1").drop("rn"))

(DeltaTable.forName(spark, "silver.account").alias("t")
   .merge(latest.alias("s"), "t.Id = s.Id")
   .whenMatchedUpdateAll(condition="s.SystemModstamp > t.SystemModstamp")
   .whenNotMatchedInsertAll()
   .execute())
```

## Check it's rerun-safe

```sql
SELECT Id, count(*) AS copies FROM silver.account GROUP BY Id HAVING count(*) > 1;  -- must return 0 rows
```

Rules of thumb:
- Deduplicate the source batch first (the `row_number()` step); MERGE fails if two source rows match one target row.
- Pick a key that never changes. Names and emails change; Ids don't.

Data Kitchen Part 10 · Sharath Sriramoju
