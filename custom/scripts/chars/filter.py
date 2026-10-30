#!/usr/bin/env python3
"""charpick ranking filter. fzf runs this on every keystroke (--disabled +
change:reload), so this module fully owns matching and ranking.

Input lines (from *.tsv in this dir):  char \t tags \t codepoints \t base-form

Tiers, each stable in file order; a line joins its highest tier only:
  T1a  case-sensitive hard match: query in base-form or in the raw char
       ("e"->é/è/ë..., "E"->É/È/Ê, "2"->²/½/②, "tm"->™ via NFKD base)
  T1b  case-insensitive hard match on base-form / raw char ("E" also finds é)
  T2   substring in tags (case-insensitive), earliest match position first
  T2b  substring in the codepoint column ("u+2014", "1f600")
  T3   subsequence across tags+codepoints+base (classic fuzzy, last resort)

user.tsv, if present, is loaded FIRST so custom entries outrank everything.
"""
import os
import signal
import sys

signal.signal(signal.SIGPIPE, signal.SIG_DFL)

HERE = os.path.dirname(os.path.abspath(__file__))
FILES = ("user.tsv", "latin.tsv", "static.tsv", "emoji.tsv")


def load_hist():
    """Selection counts from the history file charpick appends to."""
    p = os.path.join(
        os.environ.get("XDG_CACHE_HOME", os.path.expanduser("~/.cache")),
        "charpick", "history",
    )
    try:
        with open(p, encoding="utf-8") as fh:
            rows = fh.read().splitlines()[-1000:]
    except OSError:
        return {}, {}
    counts, last = {}, {}
    for i, ch in enumerate(rows):
        counts[ch] = counts.get(ch, 0) + 1
        last[ch] = i
    return counts, last


def load():
    lines, emoji_start = [], -1
    for f in FILES:
        p = os.path.join(HERE, f)
        if os.path.exists(p):
            if f == "emoji.tsv":
                emoji_start = len(lines)
            with open(p, encoding="utf-8") as fh:
                for ln in fh.read().splitlines():
                    if ln and not ln.startswith("#"):
                        lines.append(ln)
    return lines, emoji_start


def is_subseq(q, hay):
    it = iter(hay)
    return all(c in it for c in q)


def rank(q, lines, emoji_start, counts, last):
    def use(ln):  # usage-first within a section; file order breaks ties
        ch = ln.split("\t", 1)[0]
        return (-counts.get(ch, 0), -last.get(ch, 0))

    if not q:
        # Empty query: personal palette first (usage, recency), then file order.
        return sorted(lines, key=use)
    qc = q.casefold()
    t1a, t1b, t2, t2b, t3p, t3e = [], [], [], [], [], []
    for i, ln in enumerate(lines):
        emo = 1 if (emoji_start >= 0 and i >= emoji_start) else 0
        cols = ln.split("\t")
        ch, tags = cols[0], cols[1] if len(cols) > 1 else ""
        cp = cols[2] if len(cols) > 2 else ""
        b = cols[3] if len(cols) > 3 else ch
        if q in b or q in ch:
            t1a.append((emo, ln))
        elif qc in b.casefold() or qc in ch.casefold():
            t1b.append((emo, ln))
        elif qc in tags.casefold():
            t2.append((emo, tags.casefold().index(qc), ln))
        elif qc in cp:
            t2b.append((emo, ln))
        elif is_subseq(qc, (tags + " " + cp + " " + b).casefold()):
            (t3e if emo else t3p).append(ln)
    pick = lambda ts: [ln for _, ln in sorted(ts, key=lambda t: (t[0],) + use(t[1]))]  # noqa: E731
    t2 = [ln for _, _, ln in sorted(t2, key=lambda t: (t[0],) + use(t[2]) + (t[1],))]
    t3p.sort(key=use)
    t3e.sort(key=use)
    return pick(t1a) + pick(t1b) + t2 + pick(t2b) + t3p + t3e


def main():
    q = sys.argv[1] if len(sys.argv) > 1 else ""
    lines, emoji_start = load()
    counts, last = load_hist()
    try:
        out = rank(q, lines, emoji_start, counts, last)
        if out:
            sys.stdout.write("\n".join(out) + "\n")
        sys.stdout.flush()
    except BrokenPipeError:
        pass


if __name__ == "__main__":
    main()
