"""Turns the results into one web page, docs/index.html. Run run_all.py first."""
import csv
import json
from pathlib import Path

HERE = Path(__file__).parent


def read(path):
    with open(HERE / path, newline="") as f:
        return list(csv.DictReader(f))


data = {
    "sites": read("results/site_summary.csv"),
    "subjects": [{"site": r["site"], "lock": r["lock_status"]} for r in read("results/lock_readiness.csv")],
    "queries": [{k: r[k] for k in ("check_id", "severity", "site", "subject", "visit", "finding")} for r in read("results/query_log.csv")],
    "checks": {r["check_id"]: r["title"] for r in read("data/edit_checks.csv")},
}
page = (HERE / "dashboard_template.html").read_text()
(HERE / "docs/index.html").write_text(page.replace("/*DATA*/null", json.dumps(data)))
print("Wrote docs/index.html")
