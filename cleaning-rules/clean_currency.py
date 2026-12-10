"""Rule 2 — Currencies: one currency per row, converted with the FX rate on the record's own date; original kept."""
from pyspark.sql import DataFrame, SparkSession, functions as F


def apply(spark: SparkSession, df: DataFrame, fx_table: str = "ref.fx_daily") -> tuple[DataFrame, DataFrame]:
    fx = spark.table(fx_table).select("date", F.col("currency").alias("fx_currency"), "rate_to_usd")  # date, currency, rate_to_usd
    df = (df.withColumn("amount_orig", F.col("Amount"))
            .withColumn("currency", F.upper(F.trim(F.col("CurrencyIsoCode"))))
            .join(fx, (F.col("fx_currency") == F.col("currency")) & (fx.date == F.col("close_date")), "left")
            .withColumn("amount_usd", F.round(F.col("amount_orig") * F.col("rate_to_usd"), 2)))
    bad = F.col("currency").isNull() | F.col("rate_to_usd").isNull()
    return df.filter(~bad), df.filter(bad).withColumn("quarantine_reason", F.lit("rule2_currency"))
