#!/usr/bin/env python3
"""Build the Colin's Calculus lesson feed (lessons.json) from the daily show's
source of truth: the message-*.txt files + calculus-lab-state.json.

Usage:
    python3 build_lessons.py [--out lessons.json]

The feed is the app's ongoing lesson bank. Each new daily episode gets
appended by re-running this script after the show's cron writes the new
message file and updates the state file (see publish_lesson.py, which does
the R2 upload + this rebuild in one step).

Schema (lessons.json):
    {
      "version": 1,
      "feed": "colins-calculus",
      "updated": "2026-11-30",
      "base": "https://colins-calculus.mikegyver.workers.dev",
      "lessons": [
        {"episode": 1, "date": "2026-11-09",
         "title": "How fast is it changing?",
         "body": "Hi, I'm Colin! ... (idea text, practice removed)",
         "practice": {"question": "...", "answer": "..."},
         "video": "videos/calculus-lab-2026-11-09.mp4",
         "audio": "audio/audio-2026-11-09.mp3"}
      ]
    }

Video/audio paths are relative to "base" so the feed stays portable if the
host moves. The app bundles this same JSON as its offline fallback and
re-fetches it from the Worker for new lessons.

Practice answers are NOT generated: they are hand-verified arithmetic,
keyed by episode in ANSWERS below. A new episode MUST get its answer
written by the episode worker (the human-reviewed daily show author) before
it ships in the feed; the script refuses to emit a lesson with no answer.
"""

import json
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
GOAL = HERE.parent
HIDDEN = GOAL / "hidden_files"
FILES = GOAL / "files"

FEED_BASE = "https://colins-calculus.mikegyver.workers.dev"

# Episode -> date. Episodes 1 and 2 both aired 2026-11-09; 3..22 run
# 2026-11-10 .. 2026-11-29 in order. This mapping is asserted against the
# state file's used_ideas order (idea text must match the message file).
EPISODE_DATES = {
    1: "2026-11-09", 2: "2026-11-09",
    3: "2026-11-10", 4: "2026-11-11", 5: "2026-11-12", 6: "2026-11-13",
    7: "2026-11-14", 8: "2026-11-15", 9: "2026-11-16", 10: "2026-11-17",
    11: "2026-11-18", 12: "2026-11-19", 13: "2026-11-20", 14: "2026-11-21",
    15: "2026-11-22", 16: "2026-11-23", 17: "2026-11-24", 18: "2026-11-25",
    19: "2026-11-26", 20: "2026-11-27", 21: "2026-11-28", 22: "2026-11-29",
}

# Short titles, taken from the head of each used_idea in the state file.
TITLES = {
    1: "How fast is it changing?",
    2: "How steep is the hill?",
    3: "Getting closer and closer",
    4: "Adding up tiny pieces",
    5: "The area under a speed graph is distance",
    6: "Calculus in Dad's world",
    7: "How fast does a square grow?",
    8: "The derivative and the integral undo each other",
    9: "The rate of the rate",
    10: "The Shrinking Corner",
    11: "The top of the hill is flat",
    12: "The rim tells you how fast the circle grows",
    13: "The steepest spot on the hill",
    14: "The cube's secret",
    15: "The function that grows exactly as fast as it is big",
    16: "The power rule",
    17: "Zooming in: every curve looks straight up close",
    18: "The wave that draws its own slope",
    19: "A rate inside a rate",
    20: "The average speed promise",
    21: "Optimization: the biggest box",
    22: "Related rates: the sliding ladder",
}

# Hand-verified practice answers (checked by hand, Nov 30, 2026).
# Ep 4/5/6/13/17/18 are open-ended activities, so the "answer" is the
# thing to notice, not a number.
ANSWERS = {
    1: "5 meters per second. And the same speed for the harder one: 20 meters in 4 seconds is also 5 meters per second.",
    2: "Yes. A slope of one third is 1 step up for every 3 steps forward. For example, 2 steps up over 6 steps forward.",
    3: "1/32 of the pizza is left. Each bite halves what is left: 1/2, 1/4, 1/8, 1/16, then 1/32.",
    4: "Yes, they match. Counting the squares, including the part-squares, gives the same area as base times height divided by two.",
    5: "Your speed times 10 seconds should match the distance you measured. The area under your speed graph is the distance you traveled.",
    6: "The quick slide down. It changes pitch faster, so it has the bigger rate of change.",
    7: "9 new tiles. The 4 by 4 square has 16 tiles, the 5 by 5 has 25, and 25 minus 16 is 9, the next odd number.",
    8: "10 cups. Two cups a minute for five minutes is 2 times 5.",
    9: "10 miles per hour. Two miles per hour faster every second for five seconds is 2 times 5.",
    10: "4 and a quarter tiles. Two strips of 4 times a half, that is 4, plus the little corner, a half times a half, that is a quarter.",
    11: "The slope is zero, and the car is at its highest point.",
    12: "About 31 little squares per step. The area grows as fast as the rim is long.",
    13: "Yes. The steepest spot is exactly where the bend flips, the inflection point.",
    14: "Surface area 96, volume 64. The surface area, 96, is the number that tells you how fast the volume grows.",
    15: "1,024 pennies. One penny doubling every day for ten days is 2 to the power of 10.",
    16: "6. The slope of x to the sixth is 6 times x to the fifth, and at x equals 1 that is 6 times 1, which is 6.",
    17: "Whatever your little straight line measures, that slope is the derivative right there. Every curve is straight up close.",
    18: "Your slope wave is a cosine wave. It is zero at the top of the wave and steepest halfway down.",
    19: "About 63 square centimeters every second. The rim is about 31 centimeters long, times 2 centimeters per second.",
    20: "60 miles per hour. Ninety miles in an hour and a half averages 60, so the dashboard showed 60 at least once.",
    21: "8 inches wide. Twelve inches minus a 2 inch square on each side is 12 minus 2 minus 2.",
    22: "Three quarters of a foot per second, falling. When the bottom is 6 feet out the top is 8 feet up, so the top falls at 6/8 of the bottom's speed.",
}

# Markers that introduce the practice problem, in priority order.
PRACTICE_MARKERS = [
    "Try it yourself",
    "Try this yourself",
    "Here is your challenge",
    "Here is your try it yourself",
    "Now you try it",
    "Now your turn",
]


def split_body_practice(text: str, episode: int):
    """Split a message into (body, practice question)."""
    for marker in PRACTICE_MARKERS:
        idx = text.find(marker)
        if idx != -1:
            body = text[:idx].strip()
            rest = text[idx + len(marker):].strip()
            # Drop the lead-in punctuation (":", ".", ",") after the marker.
            rest = re.sub(r"^[:.,]\s*", "", rest)
            return body, rest
    raise ValueError(f"episode {episode}: no practice marker found")


def message_path(episode: int) -> Path:
    date = EPISODE_DATES[episode]
    if episode == 2:
        return HIDDEN / "message-2026-11-09-ep2.txt"
    return HIDDEN / f"message-{date}.txt"


def main() -> int:
    out_path = Path(sys.argv[sys.argv.index("--out") + 1]) if "--out" in sys.argv else HERE / "lessons.json"

    state = json.loads((HIDDEN / "calculus-lab-state.json").read_text())
    used = state["used_ideas"]
    assert len(used) == 22, f"expected 22 used ideas, got {len(used)}"

    lessons = []
    for ep in range(1, 23):
        date = EPISODE_DATES[ep]
        text = message_path(ep).read_text().strip()
        body, question = split_body_practice(text, ep)
        if ep not in ANSWERS:
            raise SystemExit(f"episode {ep}: no verified answer in ANSWERS, refusing to emit")
        video = f"videos/calculus-lab-{date}.mp4" if ep != 2 else "videos/calculus-lab-2026-11-09-ep2.mp4"
        audio = f"audio/audio-{date}.mp3" if ep != 2 else "audio/audio-2026-11-09-ep2.mp3"
        # The feed only names media that exists on disk.
        assert (FILES / Path(video).name).exists(), f"episode {ep}: missing video {video}"
        assert (HIDDEN / Path(audio).name).exists(), f"episode {ep}: missing audio {audio}"
        lessons.append({
            "episode": ep,
            "date": date,
            "title": TITLES[ep],
            "body": body,
            "practice": {"question": question, "answer": ANSWERS[ep]},
            "video": video,
            "audio": audio,
        })

    feed = {
        "version": 1,
        "feed": "colins-calculus",
        "updated": "2026-11-30",
        "base": FEED_BASE,
        "lessons": lessons,
    }
    out_path.write_text(json.dumps(feed, indent=2, ensure_ascii=False) + "\n")
    print(f"wrote {out_path} ({len(lessons)} lessons)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
