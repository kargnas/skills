"""Checks that steady long-term polish outranks a burst: python3 scripts/test_polish.py"""
import unittest
from types import SimpleNamespace

from polish import polish_stats, rank_key

# 16 polish days inside one month.
BURST = [f"2026-03-{d:02d}T09:00:00Z" for d in range(1, 17)]
# One commit three years ago, then 15 polish days last month.
OLD_THEN_BURST = ["2023-11-20T09:00:00Z"] + [f"2026-11-{d:02d}T09:00:00Z" for d in range(1, 16)]
# 12 polish days, one in each month of a year.
STEADY = [f"2025-{m:02d}-10T09:00:00Z" for m in range(1, 13)]
# 24 polish days, three in each of 8 months.
LONG_RUNNING = [f"2025-{m:02d}-{d:02d}T09:00:00Z" for m in range(1, 9) for d in (3, 13, 23)]


def candidate(name, dates, stars=0):
    return SimpleNamespace(name=name, stars=stars, **polish_stats(dates))


class SustainedPolish(unittest.TestCase):
    def test_same_day_commits_collapse(self):
        stats = polish_stats(["2026-01-01T01:00:00Z", "2026-01-01T23:00:00Z"])
        self.assertEqual((stats["unique_days"], stats["active_months"], stats["tier"]), (1, 1, "drive-by"))

    def test_tiers(self):
        self.assertEqual(polish_stats(BURST)["tier"], "iterated")
        self.assertEqual(polish_stats(OLD_THEN_BURST)["tier"], "iterated")
        self.assertEqual(polish_stats(STEADY)["tier"], "well-polished")
        self.assertEqual(polish_stats(LONG_RUNNING)["tier"], "battle-tested")

    def test_steady_outranks_bursts_even_with_more_stars(self):
        cands = [
            candidate("burst", BURST, stars=50_000),
            candidate("old-then-burst", OLD_THEN_BURST, stars=20_000),
            candidate("steady", STEADY),
            candidate("long-running", LONG_RUNNING),
        ]
        ranked = [c.name for c in sorted(cands, key=rank_key, reverse=True)]
        self.assertEqual(ranked[:2], ["long-running", "steady"])


if __name__ == "__main__":
    unittest.main()
