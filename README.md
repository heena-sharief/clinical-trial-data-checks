# Clinical Trial Data Checks

Clinical trial data comes from several systems, and mistakes in it can hide a safety problem or delay a study. This project takes messy data from a made-up trial, converts it to the standard format used for FDA submissions, finds the errors, and shows which ones to fix first.

All data in this project is made up. There are no real patients, sites or drugs.

![Dashboard](docs/dashboard.png)

[View the live dashboard](https://heena-sharief.github.io/clinical-trial-data-checks/)

## The study

180 people screened at 10 sites for a 16 week psoriasis study. 154 were randomized to one of two doses. The data was pulled on November 30, 2026, while 46 people were still in the study, so the checks have to tell a missed visit from one that hasn't happened yet.

Data comes from three systems that don't always agree: the sites' forms, the randomization system and the central lab.

## How it works

| Step | What happens | Where |
| --- | --- | --- |
| 1. Design | Visit schedule, data sources, mapping rules and check list, written as a spec | [`docs/design_spec.xlsx`](docs/design_spec.xlsx) |
| 2. Map | SQL turns the raw files into 7 SDTM tables | [`sql/1_map_to_sdtm`](sql/1_map_to_sdtm) |
| 3. Check | 18 SQL edit checks look for errors and write a question for the site | [`sql/2_edit_checks`](sql/2_edit_checks) |
| 4. Report | Site summary, database lock readiness and the dashboard | [`sql/3_reports`](sql/3_reports) |

SDTM is the CDISC standard for organizing trial data. The tables here are demographics, disposition, visits, vital signs, labs, dosing and adverse events.

## What it found

| | |
| --- | --- |
| Open queries | 87 |
| Critical queries about consent, dosing or safety | 21 |
| Finished subjects ready for database lock | 79 of 134 |
| Site with the most queries | Site 106, with 16.5 per 100 visits. The study average is 8.7 |

I would start with the 21 critical queries, because they involve consent, dosing and safety. After that, site 106 needs a call, since fixing how one site enters data stops the same errors from coming back.

## How I know the checks work

I planted 81 errors in the data and kept an answer key. Some errors break more than one rule, so they should set off 87 queries. All 87 were found, with no false alarms.

That only proves the checks work on data they were built around, so I also ran them on 100 new studies they had never seen.

| Test | Result |
| --- | --- |
| 50 new studies with errors | 4,344 expected queries, 0 missed, 0 false alarms |
| 50 new studies with no errors | 0 false alarms |

**The second test found a bug the first one missed.** The weight check flagged normal patients. When both weights were whole numbers, SQLite did whole number division, so 77 / 79 became 0 and looked like a huge weight loss. The main dataset never set it off. The fix is in [`EC11_weight_jump.sql`](sql/2_edit_checks/EC11_weight_jump.sql).

## Three checks that were harder than they look

| Check | The simple version | Why it fails | Result |
| --- | --- | --- | --- |
| Adverse event ends before it starts | Is the end date before the start date? | Some end dates only have a month. `2026-03` sorts before `2026-03-10`, so correct records get flagged | 20 flagged, only 4 real |
| Expected visit missing | Is there a visit with no data? | It also counts visits that aren't due yet and people who left the study | 109 flagged, only 7 real |
| Pounds entered as kilograms | Is the weight in a normal range? | 171 is a believable weight in either unit | Compare each weight to the patient's own middle value instead |

## How to run it

You need Python 3 and nothing else.

```
python generate_data.py      # makes the raw data
python run_all.py            # builds the tables, runs the checks, grades them
python test_checks.py        # tests on 100 new studies
python build_dashboard.py    # updates the dashboard
```

To look around without Python, open `study.db` in [DB Browser for SQLite](https://sqlitebrowser.org) and paste in any file from `sql/2_edit_checks`.

## What this doesn't do

- The test studies come from the same generator as the main one. Real data will have errors I didn't think of.
- The tables follow the layout of the SDTM guide, version 3.4, but I haven't run them through CDISC's own validation tool yet. That's the next step.
- Adverse event terms use a small list I made up. Real studies use MedDRA, which needs a license.
- It leaves out the trial design tables and Define-XML, so it is not a full submission package.

## What I learned

I learned that a flagged record isn't always a wrong one. I wanted to find side effects that ended before they started. The simple version flagged 20, but 16 were fine because the patient remembered the month and not the day. The fix was to compare only the part both dates have, which left the 4 real mistakes.

## Tools

SQL (SQLite), Python, Excel, HTML

I used Claude to write most of the code and generate the data. I ran the adverse event check two ways in DB Browser and confirmed which of the 20 flags were real mistakes.
