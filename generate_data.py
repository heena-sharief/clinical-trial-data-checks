"""Makes the fictional study data in data/raw.

Every subject, site and result is made up. Known errors are planted on purpose
and written to data/planted_errors.csv, so the edit checks can be graded.
"""
import csv
import random
from datetime import date, timedelta
from pathlib import Path

STUDY = "PSO201"
CUTOFF = date(2026, 11, 30)          # the day the data was pulled
WINDOW = 3                           # visits may be 3 days early or late
VISITS = [(1, "SCREENING", None), (2, "BASELINE", 1), (3, "WEEK 2", 15), (4, "WEEK 4", 29),
          (5, "WEEK 8", 57), (6, "WEEK 12", 85), (7, "WEEK 16", 113)]
SITES = {"101": 26, "102": 18, "103": 22, "104": 14, "105": 20,
         "106": 24, "107": 12, "108": 16, "109": 10, "110": 18}
METRIC_SITES = {"104", "109"}        # these sites record kg, cm and Celsius
DOSE = {"LOW": 15, "HIGH": 30}
LABS = {"ALT": ("U/L", 7, 40, 22, 6), "AST": ("U/L", 8, 40, 21, 5), "BILI": ("mg/dL", 0.2, 1.2, 0.6, 0.15),
        "CREAT": ("mg/dL", 0.6, 1.3, 0.9, 0.12), "HGB": ("g/dL", 12.0, 17.5, 14.4, 0.8)}
AE_TERMS = ["Headache", "headache", "Common cold", "Nasopharyngitis", "Nausea", "Feeling sick to stomach",
            "Fatigue", "Tiredness", "Diarrhea", "Back pain", "Acne", "Cough"]

# How many of each error to plant. The check that should catch it has the same name.
PLANTED = {"EC01": 3, "EC02": 2, "EC03": 2, "EC04": 9, "EC05": 7, "EC06": 3, "EC07": 4, "EC08": 6, "EC09": 3,
           "EC10": 5, "EC11": 8, "EC12": 4, "EC13": 5, "EC14": 4, "EC15": 5, "EC16": 2, "EC17": 3, "EC18": 6}


def crf_date(d, hide_day=False):
    """Sites type dates like 14-FEB-2026. An unknown day is typed as UN."""
    if d is None:
        return ""
    text = d.strftime("%d-%b-%Y").upper()
    return "UN" + text[2:] if hide_day else text


def weekday_near(rng, day, spread):
    """A random weekday within `spread` days of `day`."""
    options = [day + timedelta(days=n) for n in range(-spread, spread + 1)]
    return rng.choice([d for d in options if d.weekday() < 5])


def make_subjects(rng):
    subjects = []
    for site, n in SITES.items():
        for i in range(1, n + 1):
            screen = weekday_near(rng, date(2026, 1, 15) + timedelta(days=rng.randrange(0, 256)), 3)
            s = {"id": f"{site}-{i:03d}", "site": site, "screen": screen,
                 "consent": screen - timedelta(days=rng.choice([0, 0, 0, 1, 2])),
                 "age": rng.randint(18, 75), "sex": rng.choice("MF"),
                 "race": rng.choices(["WHITE", "BLACK OR AFRICAN AMERICAN", "ASIAN"], [68, 17, 15])[0],
                 "ethnic": rng.choices(["NOT HISPANIC OR LATINO", "HISPANIC OR LATINO"], [80, 20])[0],
                 "weight": rng.gauss(84, 13), "height": rng.gauss(170, 9), "errors": set(),
                 "fail": rng.random() < 0.15, "arm": rng.choice(["LOW", "HIGH"])}
            s["weight"] = min(max(s["weight"], 52), 125)
            s["base"] = weekday_near(rng, screen + timedelta(days=21), 7)
            s["stop"] = None
            s["visits"] = {1: screen}
            if not s["fail"] and s["base"] <= CUTOFF:
                if rng.random() < 0.13:
                    s["stop"] = s["base"] + timedelta(days=rng.randint(20, 105))
                    s["reason"] = rng.choice(["ADVERSE EVENT", "WITHDRAWAL BY SUBJECT", "LOST TO FOLLOW-UP",
                                              "LACK OF EFFICACY"])
                    if s["stop"] > CUTOFF:
                        s["stop"] = None
                s["visits"][2] = s["base"]
                for num, _, day in VISITS[2:]:
                    due = s["base"] + timedelta(days=day - 1)
                    seen = weekday_near(rng, due, WINDOW)
                    # Someone who stops can skip a visit due right around that day.
                    if s["stop"] and due + timedelta(days=WINDOW) >= s["stop"]:
                        break
                    if seen <= CUTOFF:
                        s["visits"][num] = seen
            s["random"] = not s["fail"] and 2 in s["visits"]
            s["done"] = 7 in s["visits"]
            subjects.append(s)
    return subjects


def plan_errors(rng, subjects):
    """Choose who gets which error. Nobody gets more than one, so grading stays clear."""
    plan = {}

    def pick(code, fits):
        pool = [s for s in subjects if not s["errors"] and s["random"] and fits(s)]
        if not pool:          # a small study may have nobody this error could happen to
            return
        # Two sites are made messier than the rest, which is what a monitor would look for.
        weights = [6 if s["site"] == "106" else 3 if s["site"] == "103" else 1 for s in pool]
        s = rng.choices(pool, weights)[0]
        s["errors"].add(code)
        plan.setdefault(code, []).append(s)

    fits = {"EC04": lambda s: 5 in s["visits"] and s["visits"][5] + timedelta(days=9) <= CUTOFF,
            "EC05": lambda s: 6 in s["visits"], "EC06": lambda s: 5 in s["visits"],
            "EC11": lambda s: 5 in s["visits"] and s["site"] not in METRIC_SITES,
            "EC16": lambda s: s["stop"] and s["reason"] == "ADVERSE EVENT", "EC17": lambda s: s["stop"] and s["stop"] + timedelta(days=10) <= CUTOFF,
            "EC14": lambda s: 5 in s["visits"]}
    for code in sorted(PLANTED, key=lambda c: c not in ("EC16", "EC17")):   # scarcest first
        for _ in range(PLANTED[code]):
            pick(code, fits.get(code, lambda s: 4 in s["visits"]))
    return plan


def generate(seed=201, plant=True, out=Path("data")):
    rng = random.Random(seed)
    subjects = make_subjects(rng)
    if plant:
        plan_errors(rng, subjects)
    t = {k: [] for k in ("dm", "sv", "vs", "lb", "ex", "ae", "ds", "irt")}
    key = []

    def log(s, code, visit, what):
        key.append({"error_id": f"{s['id']}", "check_id": code, "SUBJID": s["id"], "VISIT": visit, "what_was_planted": what})

    names = {n: v for n, v, _ in VISITS}
    for s in subjects:
        e, sid, site = s["errors"], s["id"], s["site"]
        visits = dict(s["visits"])
        rand_day = irt_day = s["base"] if s["random"] else None
        irt_arm = s["arm"]

        if "EC01" in e:
            s["consent"] = s["screen"] + timedelta(days=rng.randint(1, 5))
            log(s, "EC01", "", "Consent dated after screening")
        if "EC02" in e:
            s["age"] = rng.choice([17, 76, 78])
            log(s, "EC02", "", "Age outside 18 to 75")
        if "EC03" in e:
            rand_day = irt_day = s["base"] + timedelta(days=2)
            log(s, "EC03", "", "First dose before randomization")
        if "EC04" in e:
            visits[5] = s["base"] + timedelta(days=56 + rng.randint(5, 9))
            log(s, "EC04", "WEEK 8", "Visit outside its window")
        if "EC05" in e:
            gone = rng.choice([4, 5])
            del visits[gone]
            log(s, "EC05", names[gone], "Visit missing")
        real_visits = dict(visits)
        if "EC06" in e:
            visits[5] = visits[4] - timedelta(days=rng.randint(4, 8))
            log(s, "EC06", "WEEK 8", "Visit date typed too early")
            log(s, "EC04", "WEEK 8", "Same typo also breaks the visit window")
            log(s, "EC13", "WEEK 8", "Same typo also breaks the lab date match")
        if "EC15" in e:
            if rng.random() < 0.5:
                irt_day = s["base"] - timedelta(days=rng.randint(1, 3))
                log(s, "EC15", "", "Randomization date differs between systems")
            else:
                irt_arm = "LOW" if s["arm"] == "HIGH" else "HIGH"
                log(s, "EC15", "", "Dose given is not the dose assigned")

        t["dm"].append([STUDY, site, sid, s["age"], s["sex"], s["race"], s["ethnic"]])
        t["ds"].append([STUDY, site, sid, "INFORMED CONSENT OBTAINED", crf_date(s["consent"])])
        if s["random"]:
            t["ds"].append([STUDY, site, sid, "RANDOMIZED", crf_date(rand_day)])
            t["irt"].append([STUDY, site, sid, f"R{len(t['irt']) + 1001}", irt_day.isoformat(), irt_arm])
        elif s["fail"]:
            t["ds"].append([STUDY, site, sid, "SCREEN FAILURE", crf_date(s["screen"] + timedelta(days=9))])
        if s["done"]:
            t["ds"].append([STUDY, site, sid, "COMPLETED", crf_date(s["visits"][7])])
        elif s["stop"]:
            t["ds"].append([STUDY, site, sid, s["reason"], crf_date(s["stop"])])

        # High liver result. Half the time the site reported it properly, so it must not be flagged.
        liver_visit = liver_reported = None
        if "EC14" in e:
            liver_visit, liver_reported = 5, False
            log(s, "EC14", "WEEK 8", "High ALT with no adverse event")
        elif 5 in visits and not e and rng.random() < 0.05:
            liver_visit, liver_reported = 5, True
        unscheduled = real_visits[5] + timedelta(days=6) if liver_visit else None
        if unscheduled and (unscheduled > CUTOFF or (s["stop"] and unscheduled >= s["stop"])):
            unscheduled = None

        metric = site in METRIC_SITES
        swap = rng.choice([v for v in visits]) if "EC10" in e else None
        unit_slip = rng.choice([4, 5]) if "EC11" in e else None
        no_lab = rng.choice([v for v in visits if v > 2]) if "EC18" in e else None
        late_lab = rng.choice([v for v in visits if v > 2]) if "EC13" in e else None
        double_lab = rng.choice([v for v in visits if v > 2]) if "EC12" in e else None
        all_visits = [(float(n), names[n], visits[n], real_visits[n]) for n in visits]
        if unscheduled:
            all_visits.append((5.1, "UNSCHEDULED 5.1", unscheduled, unscheduled))

        for num, name, day, real_day in sorted(all_visits):
            t["sv"].append([STUDY, site, sid, num, name, crf_date(day)])
            sbp, dbp = round(rng.gauss(124, 10)), round(rng.gauss(77, 7))
            dbp = min(dbp, sbp - 15)
            kg = s["weight"] * rng.uniform(0.98, 1.02)
            if num == swap:
                sbp, dbp = dbp, sbp
                log(s, "EC10", name, "Systolic and diastolic swapped")
            weight, weight_unit = (round(kg, 1), "kg") if metric else (round(kg / 0.45359237, 1), "lb")
            if num == unit_slip:
                weight_unit = "kg"
                log(s, "EC11", name, "Pounds entered as kilograms")
            temp_c = rng.gauss(36.7, 0.25)
            height = s["height"] if metric else s["height"] / 2.54
            t["vs"].append([STUDY, site, sid, num, name, crf_date(day), sbp, dbp, round(rng.gauss(72, 8)),
                            round(temp_c, 1) if metric else round(temp_c * 9 / 5 + 32, 1), "C" if metric else "F",
                            weight, weight_unit, round(height, 1) if num == 1 else "",
                            ("cm" if metric else "in") if num == 1 else ""])
            if num == no_lab:
                log(s, "EC18", name, "No lab results received")
                continue
            lab_day = real_day
            if num == late_lab:
                lab_day = real_day + timedelta(days=rng.randint(1, 3))
                log(s, "EC13", name, "Lab date differs from visit date")
            for test, (unit, lo, hi, mean, sd) in LABS.items():
                value = min(max(rng.gauss(mean, sd), lo * 1.05), hi * 0.98)
                if test == "ALT" and liver_visit and num == 5:
                    value = rng.uniform(3.3, 5.5) * hi
                if test == "ALT" and num == 5.1:
                    value = rng.uniform(1.2, 2.2) * hi
                value = round(value, 2 if unit == "mg/dL" else 1 if unit == "g/dL" else 0)
                value = int(value) if unit == "U/L" else value
                t["lb"].append([STUDY, site, sid, num, name, lab_day.isoformat(), test, value, unit, lo, hi])
                if num == double_lab and test == "HGB":
                    t["lb"].append([STUDY, site, sid, num, name, lab_day.isoformat(), test, round(value - 0.6, 1), unit, lo, hi])
                    log(s, "EC12", name, "Two results for one test")

        # Dosing: one row for each stretch between visits.
        if s["random"]:
            days = [d for n, d in sorted(real_visits.items()) if n >= 2]
            last = s["visits"][7] if s["done"] else s["stop"]
            if s["done"]:
                days = days[:-1]
            for i, d in enumerate(days):
                end = days[i + 1] - timedelta(days=1) if i + 1 < len(days) else last
                if "EC17" in e and i + 1 == len(days):
                    end = last + timedelta(days=rng.randint(4, 10))
                    log(s, "EC17", "", "Dosing recorded after the subject left")
                t["ex"].append([STUDY, site, sid, "STUDY DRUG", DOSE[s["arm"]], "mg", crf_date(d), crf_date(end)])

        # Adverse events
        events = []
        if s["random"]:
            latest = min(filter(None, [s["stop"], CUTOFF, s["visits"].get(7)]))
            room = max((latest - s["base"]).days - 12, 1)
            for _ in range(rng.choices([0, 1, 2, 3], [30, 38, 22, 10])[0]):
                start = s["base"] + timedelta(days=rng.randrange(room))
                end = start + timedelta(days=rng.randint(1, 11))
                events.append({"term": rng.choice(AE_TERMS), "start": start, "end": end,
                               "sev": rng.choices(["MILD", "MODERATE", "SEVERE"], [64, 30, 6])[0], "ser": "N",
                               "rel": rng.choice(["RELATED", "NOT RELATED"]), "act": "DOSE NOT CHANGED",
                               "out": "RECOVERED/RESOLVED", "hide": rng.random() < 0.15})
            for ev in events:
                if ev["end"] > CUTOFF or rng.random() < 0.15:      # still going, so no end date is correct
                    ev["end"], ev["out"] = None, "NOT RECOVERED/NOT RESOLVED"
            if s["stop"] and s["reason"] == "ADVERSE EVENT" and "EC16" not in e:
                events.append({"term": "Rash", "start": s["stop"] - timedelta(days=6), "end": None, "sev": "SEVERE",
                               "ser": "N", "rel": "RELATED", "act": "DRUG WITHDRAWN",
                               "out": "NOT RECOVERED/NOT RESOLVED", "hide": False})
            if "EC16" in e:
                log(s, "EC16", "", "Left for an adverse event that was never recorded")
            if liver_reported:
                events.append({"term": "Increased liver enzymes", "start": real_visits[5], "end": None, "sev": "MODERATE",
                               "ser": "N", "rel": "RELATED", "act": "DOSE NOT CHANGED",
                               "out": "NOT RECOVERED/NOT RESOLVED", "hide": False})
            if (not e and 4 in visits and rng.random() < 0.03) or "EC09" in e:
                start = s["base"] + timedelta(days=min(10, room))
                events.append({"term": "Pneumonia", "start": start, "end": start + timedelta(days=9), "sev": "SEVERE",
                               "ser": "Y", "rel": "" if "EC09" in e else "NOT RELATED", "act": "DRUG INTERRUPTED",
                               "out": "RECOVERED/RESOLVED", "hide": False})
                if "EC09" in e:
                    log(s, "EC09", "", "Serious event with no causality")
            if e & {"EC07", "EC08"}:
                start = s["base"] + timedelta(days=12)
                ev = {"term": "Headache", "start": start, "end": start + timedelta(days=3), "sev": "MILD", "ser": "N",
                      "rel": "NOT RELATED", "act": "DOSE NOT CHANGED", "out": "RECOVERED/RESOLVED", "hide": False}
                if "EC07" in e:
                    ev["end"] = start - timedelta(days=rng.randint(2, 9))
                    log(s, "EC07", "", "Event ends before it starts")
                elif rng.random() < 0.5:
                    ev["end"] = None
                    log(s, "EC08", "", "Marked recovered with no end date")
                else:
                    ev["out"] = "NOT RECOVERED/NOT RESOLVED"
                    log(s, "EC08", "", "Marked not recovered but has an end date")
                events.append(ev)
        for i, ev in enumerate(sorted(events, key=lambda x: x["start"]), 1):
            # Some patients only remember the month an event ended.
            t["ae"].append([STUDY, site, sid, i, ev["term"], crf_date(ev["start"]), crf_date(ev["end"], ev["hide"]),
                            ev["sev"], ev["ser"], ev["rel"], ev["act"], ev["out"]])

    heads = {"dm": "STUDYID SITEID SUBJID AGE SEX RACE ETHNIC", "ds": "STUDYID SITEID SUBJID DSDECOD DSSTDAT",
             "irt": "STUDYID SITEID SUBJID RANDNUM RANDDT ARMCD", "sv": "STUDYID SITEID SUBJID VISITNUM VISIT VISDAT",
             "vs": "STUDYID SITEID SUBJID VISITNUM VISIT VSDAT SYSBP DIABP PULSE TEMP TEMPU WEIGHT WEIGHTU HEIGHT HEIGHTU",
             "lb": "STUDYID SITEID SUBJID VISITNUM VISIT LBDT LBTESTCD LBORRES LBORRESU LBORNRLO LBORNRHI",
             "ex": "STUDYID SITEID SUBJID EXTRT EXDSTXT EXDOSU EXSTDAT EXENDAT",
             "ae": "STUDYID SITEID SUBJID AESPID AETERM AESTDAT AEENDAT AESEV AESER AEREL AEACN AEOUT"}
    source = {"irt": "irt_randomization", "lb": "lab_results"}
    (out / "raw").mkdir(parents=True, exist_ok=True)
    for name, rows in t.items():
        with open(out / "raw" / f"{source.get(name, 'edc_' + name)}.csv", "w", newline="") as f:
            w = csv.writer(f)
            w.writerow(heads[name].split())
            w.writerows(rows)
    with open(out / "planted_errors.csv", "w", newline="") as f:
        w = csv.DictWriter(f, ["error_id", "check_id", "SUBJID", "VISIT", "what_was_planted"])
        w.writeheader()
        w.writerows(key)
    return {k: len(v) for k, v in t.items()}, len({k["error_id"] for k in key}), len(key)


if __name__ == "__main__":
    print(generate())
