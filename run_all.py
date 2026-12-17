"""Loads the raw files, builds the SDTM tables, runs every check and saves the results."""
import csv
import sqlite3
import sys
from pathlib import Path

HERE = Path(__file__).parent
CUTOFF = "2026-11-30"


def load_csv(db, path, table):
    with open(path, newline="") as f:
        rows = list(csv.reader(f))
    head, body = rows[0], rows[1:]
    # NUMERIC turns "15" into 15 but leaves text alone. Blank cells become NULL.
    db.execute(f"CREATE TABLE {table} ({', '.join(h + ' NUMERIC' for h in head)})")
    db.executemany(f"INSERT INTO {table} VALUES ({','.join('?' * len(head))})",
                   [[v if v != "" else None for v in r] for r in body])


def build(data=HERE / "data", where=":memory:"):
    db = sqlite3.connect(where)
    for f in sorted((data / "raw").glob("*.csv")):
        load_csv(db, f, f.stem)
    for name in ("visit_schedule", "ae_terms", "edit_checks"):
        load_csv(db, HERE / "data" / f"{name}.csv", name)
    db.execute("CREATE TABLE study_info AS SELECT ? AS cutoff_date", [CUTOFF])
    for f in sorted((HERE / "sql/1_map_to_sdtm").glob("*.sql")):
        db.executescript(f.read_text())

    db.execute("CREATE TABLE query_log (query_id INTEGER PRIMARY KEY, check_id, severity, site, subject, visit, finding, message_to_site)")
    for f in sorted((HERE / "sql/2_edit_checks").glob("*.sql")):
        check = f.name[:4]
        sev, msg = db.execute("SELECT severity, message_to_site FROM edit_checks WHERE check_id = ?", [check]).fetchone()
        for subject, visit, finding in db.execute(f.read_text()).fetchall():
            db.execute("INSERT INTO query_log (check_id, severity, site, subject, visit, finding, message_to_site) VALUES (?,?,?,?,?,?,?)",
                       [check, sev, subject.split("-")[1], subject, visit, finding, msg])
    db.commit()
    return db


def grade(db, data=HERE / "data"):
    """Compare what the checks found to what was planted."""
    with open(data / "planted_errors.csv", newline="") as f:
        planted = {(r["check_id"], r["SUBJID"], r["VISIT"]) for r in csv.DictReader(f)}
    found = {(c, s.split("-", 1)[1], v) for c, s, v in db.execute("SELECT check_id, subject, visit FROM query_log")}
    return planted, found


def save(db, sql, path):
    cur = db.execute(sql)
    with open(path, "w", newline="") as f:
        w = csv.writer(f)
        w.writerow([c[0] for c in cur.description])
        w.writerows(cur)


def main():
    path = HERE / "study.db"
    path.unlink(missing_ok=True)
    db = build(where=path)
    for t in ("dm", "ds", "sv", "vs", "lb", "ex", "ae"):
        save(db, f"SELECT * FROM {t} ORDER BY USUBJID, 4", HERE / f"data/sdtm/{t}.csv")
    save(db, "SELECT * FROM query_log", HERE / "results/query_log.csv")
    for f in sorted((HERE / "sql/3_reports").glob("*.sql")):
        save(db, f.read_text(), HERE / f"results/{f.stem[3:]}.csv")

    planted, found = grade(db)
    print(f"Planted: {len(planted)}   Caught: {len(planted & found)}   Missed: {len(planted - found)}   False alarms: {len(found - planted)}")
    for label, items in (("missed", planted - found), ("false alarm", found - planted)):
        for item in sorted(items):
            print(" ", label, *item)
    bad = [r for r in db.execute((HERE / "sql/3_reports/03_structure_checks.sql").read_text()) if r[1]]
    print("Structure checks:", "all passed" if not bad else bad)
    return 1 if planted != found or bad else 0


if __name__ == "__main__":
    sys.exit(main())
