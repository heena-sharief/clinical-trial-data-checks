"""Runs the checks on studies they have never seen.

1. 50 new studies with errors planted in different places. Every error should be caught.
2. 50 new studies with no errors. Nothing should be flagged.
"""
import tempfile
from pathlib import Path

from generate_data import generate
from run_all import build, grade

missed = false_alarms = planted_total = flagged_when_clean = 0
for plant in (True, False):
    for seed in range(1000, 1050):
        with tempfile.TemporaryDirectory() as tmp:
            generate(seed, plant, Path(tmp))
            planted, found = grade(build(Path(tmp)), Path(tmp))
        if plant:
            planted_total += len(planted)
            missed += len(planted - found)
            false_alarms += len(found - planted)
            for x in sorted(planted ^ found):
                print("  seed", seed, "missed" if x in planted else "false alarm", *x)
        else:
            flagged_when_clean += len(found)
            for x in sorted(found):
                print("  clean seed", seed, "false alarm", *x)

print(f"With errors: {planted_total} planted, {missed} missed, {false_alarms} false alarms")
print(f"Without errors: {flagged_when_clean} false alarms")
assert missed == false_alarms == flagged_when_clean == 0
