# CRM Cleaning Rules

Fix dates, currencies and picklists once, in one clean layer between raw and reporting, and every dashboard reads the same numbers.

These rules are for teams moving Salesforce data into Azure and Databricks. Raw stays untouched. The clean (silver) layer applies the three rule sets below, and any row a rule can't fix goes to a quarantine table instead of being dropped. The code is PySpark on Databricks; the same logic works in SQL or Data Factory data flows.

| File | Rule |
|---|---|
| [`clean_dates.py`](clean_dates.py) | 1. Dates → ISO 8601, timestamps in UTC |
| [`clean_currency.py`](clean_currency.py) | 2. Currencies → one reporting currency with a dated FX rate |
| [`clean_picklists.py`](clean_picklists.py) + [`picklist_map.csv`](picklist_map.csv) | 3. Picklists → allowed values through a mapping table |

## Rule 1: Dates
Store every date as ISO 8601 (`2024-04-03`) and every timestamp in UTC, whatever format arrived.
1. Try a fixed, ordered list of formats, most specific first.
2. Decide `03/04/24` by the source org's locale (US = month first), never by guessing per row.
3. Convert timestamps to UTC and keep the original value in a `_raw` column.
4. Anything that still doesn't parse, or lands outside a sane range (before 2000 or in the future), goes to quarantine with the reason.

## Rule 2: Currencies
Never add amounts until every row says which currency it's in and has been converted to one reporting currency.
1. Split amount and currency: use `CurrencyIsoCode` when multi-currency is on; otherwise parse symbols (`$`, `€`, `₹`) and codes.
2. Normalise number formats: `1.100,50` (EU) and `1,100.50` (US) become `1100.50`.
3. Convert with a dated FX table: use the rate on the record's close date, not today's rate.
4. Keep the original amount, the original currency and the converted amount. Rows with no currency or no rate go to quarantine.

## Rule 3: Picklists
Map every typed variant to one allowed value through a mapping table that the business owns, not through code.
1. Normalise first: trim, lowercase, strip punctuation (`CLOSED WON `, `closed-won`, `Won!!`).
2. Look the normalised value up in the mapping table for each picklist field.
3. Unknown values go to a review list; once someone adds them to the map, they clean automatically on the next run.
4. Pull the allowed values from Salesforce metadata (the Describe API), so the clean layer stays in step when admins change a picklist.

## Where the clean layer sits
1. **Raw (bronze):** Salesforce data lands exactly as extracted. It's never edited, so you can always replay it.
2. **Clean (silver):** the three rules run here. Rows a rule can't fix go to `quarantine.<object>` with the rule name and reason.
3. **Gold:** reporting tables and Power BI read only from clean data.

## Checklist before every load
- [ ] Date formats list matches the source org's locale
- [ ] FX table has a rate for every currency and date in the batch
- [ ] Picklist mapping table refreshed from Salesforce metadata
- [ ] Quarantine row count checked, with an alert if it jumps
- [ ] Clean row count + quarantine row count = raw row count

---
From **Data Kitchen Part 7**, by Sharath Sriramoju ([@sharath_data_ai](https://instagram.com/sharath_data_ai))
