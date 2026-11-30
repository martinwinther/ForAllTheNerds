#!/usr/bin/env python3
"""P1 of tools/audit-prompt.md: does the client have this name at all?

Every entry name and alias, matched against the AreaTable of the client that
entry belongs to. A miss means the client would never report that string, so
the entry can only ever be reached by looking it up by name.

This is the probe that would have caught the Dalaran crater on day one. The
entry was called Dalaran Crater, which is the area's name from Wrath onward;
the vanilla client's one area here is called Dalaran.

Run from the repository root. The tables are never committed, so pass them:

    python3 -I tools/check-names.py --vanilla AreaTable.csv --forever AreaTable-wowf.csv

    curl -sS -o AreaTable.csv      'https://wago.tools/db2/AreaTable/csv?product=wow_classic_era'
    curl -sS -o AreaTable-wowf.csv 'https://wago.tools/db2/AreaTable/csv?product=wowf'

Exit status is 0 when every testable entry matches and 1 when any does not. It
is not in CI, for the same reason check-era.py is not: it needs a download.

WHAT THIS CANNOT TEST, and why saying so matters more than the hits do. The
first run of this probe reported 64 names before these exclusions and 15 after.
Reporting the 64 would have buried the real finding in its own noise.

  instances      not subzone areas; resolved by instance name
  city interiors wow_classic_era's AreaTable has no row containing "district"
                 or "quarter" anywhere in it, and Stormwind City has exactly
                 one child area, the Valley of Heroes
  removed areas  a match proves the client's AreaTable carries the name, not
                 that the client will ever report it. Row 323, O'Breen's Camp,
                 is a planned Arathi subzone the wiki records as removed. This
                 probe passes it and a player may never see the string.
  quest-named    a place can be named in quest text without being an area:
   landmarks     the Un'Goro pylons, the Gates of Uldum, the Lion's Pride Inn.
                 Those are listed in ALLOWED below with the quest that names
                 them, because an exclusion without a reason rots.
"""

import argparse
import csv
import os
import re
import sys
import unicodedata

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import addon_entries  # noqa: E402

CITY_PARENTS = {
    "stormwind city", "ironforge", "orgrimmar", "darnassus",
    "undercity", "thunder bluff",
}

# Named in 1.12 game text but carrying no AreaTable row. Each needs a source,
# so that this list cannot quietly become a place to hide a failure.
ALLOWED = {
    "Eastern Pylon":    "quest 4288's siblings; run 32 settled the pylon names",
    "Northern Pylon":   "quest 4288's siblings; run 32 settled the pylon names",
    "Western Pylon":    "quest 4288, title 'The Western Pylon'",
    "Gates of Uldum":   "named in quest 2946",
    "Lion's Pride Inn": "named in quest 69",
    "Stormwind Gates":  "named in quest 1861",
    # A second Scarlet tower, inside the Scarlet Palisade in western Tirisfal.
    # The wiki carries it at its own title and distinguishes it from Crusader
    # Outpost, Captain Vachon's tower in the east. Neither the palisade nor this
    # tower has an AreaTable row. P1's first run nearly merged the two.
    "Crusader's Outpost": "warcraft.wiki.gg, distinguished from Crusader Outpost",
    # The tree, not a subzone. Neither client registers an area for it, and the
    # only subzone of that name belongs to the Burning Crusade's Hyjal Summit
    # instance and is out of era. The entry is about the tree's history.
    "Nordrassil": "warcraft.wiki.gg; the only Nordrassil subzone is out of era",
}


def norm(s):
    s = unicodedata.normalize("NFKD", s).lower()
    return re.sub(r"[^a-z0-9]+", "", s)


# Aliases that no client AreaTable carries and that are not an article or
# punctuation variant of a name that one does. Each needs a reason it exists.
ALLOWED_ALIAS = {
    # The two halves players name. The client reports "Blackrock Spire" inside
    # both and has no row for either half.
    ("Blackrock Spire", "Lower Blackrock Spire"): "player name for the lower half",
    ("Blackrock Spire", "Upper Blackrock Spire"): "player name for the upper half",
    # The area's name from Wrath onward. Kept so anyone who knows it by that
    # name finds the entry; 1.2.22 took the crater out of the prose.
    ("Dalaran", "Dalaran Crater"): "the later name for this ground, prose corrected in 1.2.22",
    # Natural phrasings of the same place. No client row, and no article under
    # the alias either, so they are lookup help and nothing more.
    ("Darrowshire", "Ruins of Darrowshire"): "natural phrasing of the ruin; no row, no article",
    ("O'Breen's Camp", "O'Breen's Encampment"): "natural phrasing of the camp; no row, no article",
    # The wall the gates stand in. This entry covers both and the wall has no
    # area row of its own.
    ("Gates of Ahn'Qiraj", "Scarab Wall"): "the wall the gates stand in, covered by this entry",
    # The wiki's own title for the camp, sourced to the flight map point;
    # Gunstan's Post redirects to it.
    ("Gunstan's Post", "Gunstan's Dig"): "the wiki's title for this camp, Post redirects to Dig",
    # The correct spelling, kept beside the client's misspelling. "The Cemetary"
    # is the alias that actually matches what the client reports.
    ("Raven Hill Cemetery", "The Cemetery"): "correct spelling beside the client's own The Cemetary",
    # The town's name. The client's row is "Ruins of Andorhal".
    ("Ruins of Andorhal", "Andorhal"): "the town's name; the client's row is the ruins",
    # Both names players use for The Stockade. The client has neither.
    ("The Stockade", "Stormwind Stockade"): "player name; the client has neither spelling",
    ("The Stockade", "The Stockades"): "player name; the client has neither spelling",
}


def bare(s):
    """Drop a leading article and all punctuation, so "The Dream Bough" and
    "Dream Bough" collapse and an apostrophe difference does not matter."""
    s = unicodedata.normalize("NFKD", s).lower().strip()
    s = re.sub(r"^(the|a|an)\s+", "", s)
    return re.sub(r"[^a-z0-9]+", "", s)


def areas(path):
    out = {}
    with open(path, encoding="utf-8") as fh:
        for row in csv.DictReader(fh):
            name = (row.get("AreaName_lang") or "").strip().strip('"')
            if name:
                out.setdefault(norm(name), name)
    return out


def entries():
    """Every entry with its aliases, from the addon itself.

    The Lua that does this used to be duplicated here. It lives in
    tools/addon_entries.py now, because two copies of a loader drift and this
    file's whole purpose is catching things that drifted.
    """
    return addon_entries.load()


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--vanilla", required=True, help="AreaTable csv, product wow_classic_era")
    ap.add_argument("--forever", required=True, help="AreaTable csv, product wowf")
    args = ap.parse_args()

    tables = {"vanilla": areas(args.vanilla), "forever": areas(args.forever)}
    print("client area names: %d vanilla, %d forever"
          % (len(tables["vanilla"]), len(tables["forever"])))

    rows = entries()
    skipped = {"instance": 0, "city interior": 0, "allowed": 0}
    leads = []
    for e in rows:
        if e["kind"] == "instance":
            skipped["instance"] += 1
            continue
        if norm(e["parent"]) in {norm(p) for p in CITY_PARENTS}:
            skipped["city interior"] += 1
            continue
        if e["name"] in ALLOWED:
            skipped["allowed"] += 1
            continue
        table = tables.get(e["era"], tables["vanilla"])
        if norm(e["name"]) not in table:
            leads.append(e)

    # Aliases, to the weaker standard the docstring describes. Fine if any
    # client carries the string, or if it collapses onto a name that one does.
    anywhere = set(tables["vanilla"]) | set(tables["forever"])
    unexplained = []
    for e in rows:
        rooted = {bare(e["name"])}
        for a in e["aliases"]:
            if norm(a) in anywhere:
                rooted.add(bare(a))
        for a in e["aliases"]:
            if norm(a) in anywhere or bare(a) in rooted:
                continue
            if (e["name"], a) in ALLOWED_ALIAS:
                continue
            unexplained.append((e, a))

    print("%d entries, %d not testable %s" % (len(rows), sum(skipped.values()), skipped))
    print("%d aliases, %d listed in ALLOWED_ALIAS with a reason, %d unexplained"
          % (sum(len(e["aliases"]) for e in rows), len(ALLOWED_ALIAS), len(unexplained)))
    for e, a in unexplained:
        print("  UNEXPLAINED ALIAS  %r on %s: no client carries it and it is not a"
              " variant of a matched name. Give it a row in ALLOWED_ALIAS or drop it."
              % (a, e["name"]))
    if not leads and not unexplained:
        print("\nevery testable entry matches an area its client knows, and every"
              " alias is accounted for")
        return 0
    if not leads:
        return 1

    print("\n%d entries whose name and aliases match no area in their own client:\n"
          % len(leads))
    for e in sorted(leads, key=lambda e: (e["era"], e["name"])):
        print("  %-26s %-8s %-22s %s"
              % (e["name"], e["era"], e["parent"] or "-",
                 "aliases: " + ", ".join(e["aliases"]) if e["aliases"] else "no alias"))
    print("\nEach of these is a LEAD. Before writing any of them up, feed the")
    print("client's own string through ns.FindSubIn and see what answers: the")
    print("first run found seven of them were a second entry sitting beside a")
    print("correctly named one, which is not what the raw list looked like.")
    return 1


if __name__ == "__main__":
    sys.exit(main())
