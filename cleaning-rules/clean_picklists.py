"""Rule 3 — Picklists: normalise typed variants, map them to allowed values via a business-owned mapping table;
unknown values go to a review list (they clean automatically once added to the map)."""
from pyspark.sql import DataFrame, SparkSession, functions as F


def apply(spark: SparkSession, df: DataFrame, field: str = "StageName", map_table: str = "ref.picklist_map") -> tuple[DataFrame, DataFrame]:
    m = spark.table(map_table).filter(F.col("field") == field).select("raw_value", "allowed_value")
    norm = F.trim(F.regexp_replace(F.lower(F.col(field)), r"[^a-z0-9 ]", " "))
    df = (df.withColumn(f"{field}_norm", F.regexp_replace(norm, r"\s+", " "))
            .join(m, F.col(f"{field}_norm") == m.raw_value, "left")
            .withColumn(f"{field}_clean", F.col("allowed_value"))
            .drop("raw_value", "allowed_value"))
    review = df.filter(F.col(f"{field}_clean").isNull()).select(field).distinct()
    return df.filter(F.col(f"{field}_clean").isNotNull()), review
