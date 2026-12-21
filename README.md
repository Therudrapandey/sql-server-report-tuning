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

Average of five warm runs per scenario.

| Scenario | Before (ms) | After (ms) | Speedup |
|---|---|---|---|
| All statuses, page 1 | 1,164 | 17 | 68x |
| All statuses, page 2000 | 1,239 | 26 | 48x |
| Pending only, page 1 | 361 | 25 | 14x |

Both versions returned identical rows in the two cases checked by `04_compare.sql`
(100 rows, 0 differences).

Measured on SQL Server 2022 Developer Edition on a GitHub-hosted runner:
[see the run](https://github.com/Therudrapandey/sql-server-report-tuning/actions/runs/50756629844).
Timings vary between machines and runs. To repeat it, fork the repository and run
the **SQL Server benchmark** workflow from the Actions tab.
