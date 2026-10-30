#!/usr/bin/env python3
"""Build charpick data files.

Outputs (next to this script):
  latin.tsv   accented Latin letters + Greek + Vietnamese/pinyin (offline, unicodedata)
  emoji.tsv   every fully-qualified Unicode emoji with CLDR search keywords (network)
  static.tsv  hand-curated symbols; this script only APPENDS the codepoint
              column -- hand edits to char/tags are preserved on re-run

Usage:
  build.py            build latin.tsv + emoji.tsv (downloads with on-disk cache)
  build.py --offline  latin.tsv only; keeps existing emoji.tsv
  build.py --check    validate all *.tsv (char column matches codepoint column)
"""
import json
import os
import re
import sys
import unicodedata as ud
import urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
LATIN = os.path.join(HERE, "latin.tsv")
STATIC = os.path.join(HERE, "static.tsv")
EMOJI = os.path.join(HERE, "emoji.tsv")
EMOJI_TEST_URL = "https://unicode.org/Public/emoji/latest/emoji-test.txt"
EMOJILIB_URL = "https://raw.githubusercontent.com/muan/emojilib/main/dist/emoji-en-US.json"


def cps(s: str) -> str:
    return " ".join(f"U+{ord(c):04X}" for c in s)


# Letter-derived symbols whose NFKD form does not decompose to plain letters.
# Maps the casefolded post-NFKD form to its intuitive base letters, so the
# ranker can hard-match them ("e" -> €, "ss" -> ß, "tm" -> ™ via NFKD).
BASE_MAP = {
    "ß": "ss", "ø": "o", "đ": "d", "ł": "l", "þ": "th", "ð": "d",
    "€": "e", "¢": "c", "¥": "y", "₩": "w", "₽": "r", "µ": "u",
}


def base(s: str) -> str:
    """Searchable base form: NFKD (é->e, æ->ae, ²->2, ™->TM), combining marks
    stripped, ligature/symbol extras remapped. Case preserved for T1a."""
    d = "".join(c for c in ud.normalize("NFKD", s) if not ud.combining(c))
    return BASE_MAP.get(d.casefold(), d)


def emit(path, rows):
    with open(path, "w", encoding="utf-8") as f:
        for ch, tags in rows:
            f.write(f"{ch}\t{tags}\t{cps(ch)}\t{base(ch)}\n")
    print(f"{os.path.basename(path)}: {len(rows)} entries")


# ---------------------------------------------------------------------------
# Latin: base letter x diacritic, precomposed only (what an en-US keyboard
# user types when spelling foreign words). Ordered by base letter so fzf's
# index tiebreak surfaces "e"-variants first when you type "e".
# ---------------------------------------------------------------------------
ACCENTS = [
    ("ACUTE", 0x0301, "acute aigu"),
    ("GRAVE", 0x0300, "grave"),
    ("CIRCUMFLEX", 0x0302, "circumflex hat roof caret"),
    ("DIAERESIS", 0x0308, "umlaut diaeresis dieresis trema dots"),
    ("TILDE", 0x0303, "tilde squiggle enye"),
    ("MACRON", 0x0304, "macron bar long"),
    ("BREVE", 0x0306, "breve"),
    ("CARON", 0x030C, "caron hacek wedge"),
    ("RING", 0x030A, "ring circle"),
    ("CEDILLA", 0x0327, "cedilla cedille"),
    ("OGONEK", 0x0328, "ogonek hook nasal"),
    ("DOUBLE ACUTE", 0x030B, "double acute hungarumlaut hungarian"),
    ("DOT ABOVE", 0x0307, "dot above dotted"),
    ("STROKE", 0x0338, "stroke slash barred"),
]
LANGS = {
    "ACUTE": "french spanish italian polish",
    "GRAVE": "french italian",
    "CIRCUMFLEX": "french romanian welsh",
    "DIAERESIS": "german french",
    "TILDE": "spanish portuguese filipino",
    "MACRON": "maori hawaiian latvian japanese romaji",
    "BREVE": "romanian pinyin",
    "CARON": "czech slovak slovenian",
    "RING": "swedish danish norwegian czech",
    "CEDILLA": "french turkish albanian",
    "OGONEK": "polish lithuanian",
    "DOUBLE ACUTE": "hungarian",
    "DOT ABOVE": "polish turkish maltese",
    "STROKE": "danish norwegian icelandic polish maltese",
}
BASES = "aeiouycnstzldtrghjkw"


def latin_rows():
    rows = []
    for base in BASES:
        for b in (base, base.upper()):
            cap = "capital " if b.isupper() else ""
            for frag, mark, words in ACCENTS:
                comp = ud.normalize("NFC", b + chr(mark))
                if len(comp) == 1 and comp != b:
                    rows.append((comp, f"{b.lower()} {words} accent {cap}{LANGS[frag]}"))
    for ch, tags in [
        ("ß", "ss eszett sharp s german"),
        ("ẞ", "capital ss eszett sharp s german"),
        ("æ", "ae ligature ash icelandic danish norwegian"),
        ("Æ", "capital ae ligature ash icelandic danish"),
        ("œ", "oe ligature french"),
        ("Œ", "capital oe ligature french"),
        ("ð", "eth edh th icelandic old english"),
        ("Ð", "capital eth edh icelandic"),
        ("þ", "thorn th icelandic old english"),
        ("Þ", "capital thorn icelandic"),
        ("ı", "dotless i turkish"),
        ("İ", "dotted capital i turkish"),
    ]:
        rows.append((ch, tags))
    # Vietnamese tone letters (Latin Extended Additional): all precomposed,
    # tagged straight from their Unicode names.
    for cp in range(0x1EA0, 0x1EFA):
        ch = chr(cp)
        try:
            name = ud.name(ch)
        except ValueError:
            continue
        rows.append((ch, name.lower().replace("latin ", "") + " vietnamese"))
    # Pinyin u-umlaut tones (ǖ ǘ ǚ ǜ + capitals)
    for cp in range(0x01D6, 0x01DD):
        ch = chr(cp)
        try:
            name = ud.name(ch)
        except ValueError:
            continue
        rows.append((ch, name.lower().replace("latin ", "") + " pinyin chinese"))
    # Greek alphabet: every GREEK ... LETTER codepoint, name-derived tags.
    for cp in range(0x0370, 0x0400):
        ch = chr(cp)
        try:
            name = ud.name(ch)
        except ValueError:
            continue
        if not (name.startswith("GREEK") and "LETTER" in name):
            continue
        t = (
            name.lower()
            .replace("small letter", "small lower")
            .replace("capital letter", "capital upper")
        )
        rows.append((ch, t))
    return rows


# ---------------------------------------------------------------------------
# Emoji: emoji-test.txt fully-qualified entries (skin-tone variants skipped --
# base emoji only), searchable by name + subgroup + group + CLDR keywords.
# ---------------------------------------------------------------------------
def fetch(url, cache):
    if os.path.exists(cache):
        return open(cache, encoding="utf-8").read()
    with urllib.request.urlopen(url, timeout=60) as r:
        data = r.read().decode("utf-8")
    open(cache, "w", encoding="utf-8").write(data)
    return data


def emoji_rows():
    text = fetch(EMOJI_TEST_URL, os.path.join(HERE, "emoji-test.txt"))
    kw = {}
    try:
        lib = json.loads(fetch(EMOJILIB_URL, os.path.join(HERE, "emoji-keywords.json")))
        kw = {k: " ".join(v) if isinstance(v, list) else v for k, v in lib.items()}
        kw = {k: v.replace("_", " ") for k, v in kw.items()}
    except Exception as e:  # noqa: BLE001
        print(f"warn: CLDR keywords unavailable ({e}); using names+subgroups", file=sys.stderr)
    rows, group, subgroup = [], "", ""
    for line in text.splitlines():
        if line.startswith("# group:"):
            group = line.split(":", 1)[1].strip()
        elif line.startswith("# subgroup:"):
            subgroup = line.split(":", 1)[1].strip()
        elif ";" in line:
            cpf, rest = line.split(";", 1)
            if rest.split("#", 1)[0].strip() != "fully-qualified":
                continue
            cps_ = [int(x, 16) for x in cpf.split()]
            if any(0x1F3FB <= c <= 0x1F3FF for c in cps_):  # skin tones
                continue
            ch = "".join(map(chr, cps_))
            name = re.sub(r"^\S+\s+E[\d.]+\s+", "", rest.split("#", 1)[1].strip())
            tags = f"{name} {subgroup.replace('-', ' ')} {group.replace('&', ' ')}"
            for probe in (ch, ch.replace("\ufe0f", "")):
                if probe in kw:
                    tags += f" {kw[probe]}"
                    break
            rows.append((ch, re.sub(r"\s+", " ", tags.lower())))
    return rows


def enrich_static():
    """Append codepoint + base-form columns to short static.tsv lines."""
    if not os.path.exists(STATIC):
        return
    out, n = [], 0
    for line in open(STATIC, encoding="utf-8").read().splitlines():
        cols = line.split("\t")
        if len(cols) == 2:
            out.append(f"{cols[0]}\t{cols[1]}\t{cps(cols[0])}\t{base(cols[0])}")
            n += 1
        elif len(cols) == 3:
            out.append(f"{line}\t{base(cols[0])}")
            n += 1
        else:
            out.append(line)
    open(STATIC, "w", encoding="utf-8").write("\n".join(out) + "\n")
    if n:
        print(f"static.tsv: enriched {n} lines")


def check():
    bad = 0
    for fn in ("latin.tsv", "static.tsv", "emoji.tsv"):
        p = os.path.join(HERE, fn)
        if not os.path.exists(p):
            continue
        for i, line in enumerate(open(p, encoding="utf-8"), 1):
            cols = line.rstrip("\n").split("\t")
            if len(cols) < 2 or not cols[0]:
                print(f"{fn}:{i}: malformed ({cols[:1]!r})")
                bad += 1
                continue
            if len(cols) >= 3:
                want = "".join(chr(int(h.replace("U+", ""), 16)) for h in cols[2].split())
                if want != cols[0]:
                    print(f"{fn}:{i}: char {cols[0]!r} != {cols[2]}")
                    bad += 1
            if len(cols) >= 4 and cols[3] != base(cols[0]):
                print(f"{fn}:{i}: base {cols[3]!r} != {base(cols[0])!r}")
                bad += 1
    print("check: OK" if not bad else f"check: {bad} problems")
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    if "--check" in sys.argv:
        check()
    enrich_static()
    emit(LATIN, latin_rows())
    if "--offline" not in sys.argv:
        emit(EMOJI, emoji_rows())
