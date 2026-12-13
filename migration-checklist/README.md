# 3 Salesforce → Azure migration mistakes (and the fix for each)

## 1. Full reloads every night
**Why it hurts:** slow, expensive, hits Salesforce API limits, and history is overwritten.
**Fix:** load incrementally on `SystemModstamp` with a watermark, and `MERGE` into silver.
- [ ] Watermark table per object (last `SystemModstamp` loaded)
- [ ] Extract only `SystemModstamp > watermark` (minus a small overlap)
- [ ] `MERGE` on the record Id (Part 10)
- [ ] Capture deletes (`IsDeleted`, queryAll) so removed records don't linger

## 2. No raw layer to replay
**Why it hurts:** when a transformation bug is found, you can't rebuild; you re-extract and the source has already changed.
**Fix:** land every extract untouched in a bronze/raw layer, partitioned by load date.
- [ ] Bronze is append-only, never edited
- [ ] Keep at least 30–90 days of raw loads
- [ ] Silver/gold can be rebuilt from bronze with one job

## 3. No reconciliation check before go-live (the expensive one)
**Why it hurts:** missing rows are found by the client, in a meeting.
**Fix:** row counts and totals must match before anyone sees a dashboard (Part 12).
- [ ] Salesforce count = silver + quarantine, per object
- [ ] Amount totals match a Salesforce report
- [ ] The check fails the job, and it alerts (Part 13)

Data Kitchen Part 14 · Sharath Sriramoju
