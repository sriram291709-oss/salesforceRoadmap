"""Quarantine pattern in PySpark (Databricks). Data Kitchen Part 9.

Every failed row goes to quarantine with the rules it broke. Nothing is dropped.
"""
from pyspark.sql import functions as F

# One place for every rule: name -> condition that is TRUE when the row BREAKS the rule
RULES = {
    "missing_id":       F.col("Id").isNull(),
    "missing_account":  F.col("AccountId").isNull(),
    "bad_close_date":   F.expr("try_to_date(CloseDate)").isNull(),
    "bad_amount":       F.col("Amount").isNotNull()
                        & F.expr("try_cast(regexp_replace(Amount, '[^0-9.\\\\-]', '') AS DECIMAL(18,2))").isNull(),
    "missing_stage":    F.col("StageName").isNull(),
}


def split_clean_and_quarantine(df, batch_id: str):
    checks = [F.when(cond, F.lit(name)) for name, cond in RULES.items()]
    checked = df.withColumn("failed_rules", F.filter(F.array(*checks), lambda r: r.isNotNull()))

    clean = checked.filter(F.size("failed_rules") == 0).drop("failed_rules")
    quarantine = (checked.filter(F.size("failed_rules") > 0)
                  .select("Id",
                          F.to_json(F.struct(*df.columns)).alias("raw_record"),
                          "failed_rules",
                          F.lit(batch_id).alias("batch_id"),
                          F.current_timestamp().alias("quarantined_at"),
                          F.lit(None).cast("timestamp").alias("resolved_at")))

    # Reconciliation: clean + quarantine = raw, or stop the load
    raw_n, clean_n, q_n = df.count(), clean.count(), quarantine.count()
    if raw_n != clean_n + q_n:
        raise ValueError(f"Rows vanished: raw={raw_n} clean={clean_n} quarantine={q_n}")
    return clean, quarantine


# Usage
# bronze = spark.table("bronze.opportunity").filter(F.col("batch_id") == batch_id)
# clean, quarantine = split_clean_and_quarantine(bronze, batch_id)
# quarantine.write.mode("append").saveAsTable("quarantine.opportunity")
# clean -> MERGE into silver.opportunity (see quarantine_template.sql, step 3a)
