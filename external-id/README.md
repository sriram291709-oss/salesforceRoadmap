# External ID: write back to Salesforce without creating duplicates

Inserting records back into Salesforce creates a new record every time. Mark one field as an **External ID** and **upsert** on it: Salesforce matches the existing record and updates it instead.

## Checklist

- [ ] Create a field on the object (e.g. `Source_Key__c`), type Text, tick **External ID** and **Unique**.
- [ ] Fill it with the key from your warehouse (the same key you `MERGE` on in Databricks).
- [ ] Backfill existing Salesforce records with that key before the first upsert.
- [ ] Use **upsert**, never insert, in every write-back job.
- [ ] Use the Bulk API 2.0 for large batches.
- [ ] Give the integration user the minimum permissions: read/edit on the object and the External ID field only.
- [ ] Log failed rows (duplicates, validation-rule errors) to a table and alert on them.
- [ ] Test on a sandbox: run the same file twice and confirm the record count doesn't change.

## Bulk API 2.0 upsert

```
POST /services/data/v61.0/jobs/ingest
{
  "object": "Account",
  "operation": "upsert",
  "externalIdFieldName": "Source_Key__c",
  "contentType": "CSV",
  "lineEnding": "LF"
}
```
Then upload the CSV (with a `Source_Key__c` column) and close the job.

## simple-salesforce (Python)

```python
sf.bulk.Account.upsert(records, "Source_Key__c", batch_size=10000)
```

## Azure Data Factory

Salesforce sink → **Write behavior: Upsert**, **External ID field: Source_Key__c**.

Data Kitchen Part 11 · Sharath Sriramoju
