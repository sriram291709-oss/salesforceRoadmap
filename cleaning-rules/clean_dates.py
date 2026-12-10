"""Rule 1 — Dates: every date to ISO 8601, timestamps to UTC; unparseable or out-of-range rows go to quarantine."""
from pyspark.sql import DataFrame, functions as F

FORMATS = ["yyyy-MM-dd'T'HH:mm:ss.SSSZ", "yyyy-MM-dd", "M/d/yyyy", "d-MMM-yy"]  # most specific first; set by the source org's locale


def clean_date(col: str):
    # try_to_timestamp returns NULL instead of failing, even with ANSI mode on
    return F.coalesce(*[F.to_date(F.expr(f"try_to_timestamp({col}, '{f}')")) for f in FORMATS])


def apply(df: DataFrame, src: str = "CloseDate", dst: str = "close_date") -> tuple[DataFrame, DataFrame]:
    df = df.withColumn(f"{dst}_raw", F.col(src)).withColumn(dst, clean_date(src))
    bad = (F.col(dst).isNull() | (F.col(dst) < "2000-01-01") | (F.col(dst) > F.current_date()))
    return df.filter(~bad), df.filter(bad).withColumn("quarantine_reason", F.lit(f"rule1_date:{src}"))
