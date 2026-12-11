# Gold table template: one table per business question

*Data Kitchen Part 8: "Your dashboard isn't slow because of Power BI."*

A slow dashboard is usually not a Power BI problem. It is a feeding problem: the report points at raw tables, so every visual does the joins, filters and aggregations on every click.

The fix is a **gold table**: one small, pre-joined, pre-aggregated table per business question. Power BI just reads it.

## The rule

| Raw tables (slow) | Gold table (fast) |
|---|---|
| 8M rows, every column | Only the rows and columns the question needs |
| 12 joins done in Power BI | Joins done once, in the pipeline |
| Measures recalculated on every click | Totals pre-computed per grain |
| `SELECT *` | Named, documented columns |

## How to build one

1. **Write the business question down.** For example: *"Pipeline value by stage, owner and month"*.
2. **Pick the grain.** One row = one stage × owner × month. Anything finer belongs in silver.
3. **Join and aggregate in the pipeline**, not in Power BI. See [`gold_table_template.sql`](gold_table_template.sql).
4. **Keep it small:** only the columns the visuals use, with friendly names.
5. **Refresh it after silver**, on the same schedule.
6. **Point Power BI at the gold table.** Use Import mode where you can, and Direct Lake or DirectQuery only for large, fresh data.

## Checklist before you ship

- [ ] One gold table answers exactly one business question
- [ ] The grain is written in the table comment
- [ ] No joins left in the Power BI model for this question
- [ ] Row count is in the thousands, not millions
- [ ] Columns have business names (`pipeline_value`, not `amt_c`)
- [ ] It refreshes after silver and has a reconciliation check
- [ ] The dashboard loads in seconds

## Files

- [`gold_table_template.sql`](gold_table_template.sql): a fill-in-the-blanks template (Databricks / Spark SQL), with a worked Salesforce example
