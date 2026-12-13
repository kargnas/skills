"""Polish statistics and ranking shared by finder.py and repo_finder.py.

Polish day = distinct UTC date on which the target file was committed.
Same-day burst commits collapse to 1 polish day to avoid AI-generated
"30 commits in one hour" noise.

Active month = distinct UTC month holding at least one polish day. It rewards
small edits that keep coming back over a long time: a one-month burst of 30
polish days still counts 1 active month, and an old first commit followed by a
recent burst counts 2, however wide the first-to-last span is.
"""
from __future__ import annotations

from datetime import date

TIER_RANK = {"battle-tested": 3, "well-polished": 2, "iterated": 1, "drive-by": 0}


def polish_stats(commit_dates: list[str]) -> dict:
    """Stats for a non-empty list of ISO commit timestamps."""
    days = sorted({d[:10] for d in commit_dates})
    unique_days = len(days)
    active_months = len({d[:7] for d in days})
    if unique_days >= 16 and active_months >= 6:
        tier = "battle-tested"
    elif unique_days >= 6 and active_months >= 3:
        tier = "well-polished"
    elif unique_days >= 2:
        tier = "iterated"
    else:
        tier = "drive-by"
    return {
        "unique_days": unique_days,
        "active_months": active_months,
        "first_commit": days[0],
        "last_commit": days[-1],
        "days_span": (date.fromisoformat(days[-1]) - date.fromisoformat(days[0])).days,
        "tier": tier,
    }


def rank_key(c) -> tuple:
    return (TIER_RANK.get(c.tier, 0), c.active_months, c.unique_days, c.stars)
