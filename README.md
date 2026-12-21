# SQL Server report tuning: before and after

A paged order report over 2,000,000 generated orders, first written with common
performance problems and then fixed. All data is synthetic.

## What was slow and what changed

| Problem | Fix |
|---|---|
| Date column wrapped in `CONVERT`, so no index seek | Plain date range (`>=` and `<`) |
| `ISNULL(@Status, Status)` forces one plan for every filter | Optional filter with `OPTION (RECOMPILE)` |
| Sorts wide rows just to return 50 | Finds the 50 keys first, then reads their details |
| Row count carried on every wide row | Separate count on a narrow index |
| No useful index | Two narrow indexes |

**Trade-offs:** each index adds storage and some cost to every insert, and
`RECOMPILE` spends a little CPU on each call. Very deep pages still read past
earlier keys; keyset pagination is the next step if users go that deep.

## Run it

Needs SQL Server 2016 SP1 or later (Developer Edition is free).
Run the scripts in order in SSMS, Azure Data Studio or `sqlcmd`:

1. `01_setup.sql` creates the `ReportTuningDemo` database and its data
2. `02_before.sql` creates the slow report and times it
3. `03_after.sql` adds the indexes and the fixed report, and times it
4. `04_compare.sql` shows the timings and checks that both return the same rows

To repeat the test, start again from step 1 so the slow report runs without the new indexes.

## Results

Average of five warm runs. Add your own numbers from `04_compare.sql`.

| Scenario | Before (ms) | After (ms) |
|---|---|---|
| All statuses, page 1 | | |
| All statuses, page 2000 | | |
| Pending only, page 1 | | |

Tested on: _SQL Server version, CPU, RAM_
