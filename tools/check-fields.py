#!/usr/bin/env python3
"""P6 of tools/audit-prompt.md: do the unread fields agree with the client?

The gate reads hook, lore and didYouKnow. It never reads parent, faction,
levels or era, so a wrong one has never been contradicted by anything.

Of those four, this probe only tests the two the client can settle:

  parent   AreaTable.ParentAreaID, walked up to the top of the chain. This is
           not cosmetic. Detect.lua resolves a subzone through ns.FindSubIn,
           which requires the declared parent to equal the zone the player is
           standing in, so an entry whose parent disagrees with the client
           never fires at all.
  era      which product's AreaTable carries the name AND the parent. The name
           alone is useless here: The Forbidding Sea is a Forever subzone of
           Riverglades and also five vanilla coastlines, and Ruins of Lordaeron
           is both a vanilla subzone of Tirisfal Glades and a top-level Forever
           area. Compared on the pair, both are correct and neither is flagged.

Run from the repository root. The tables are never committed, so pass them:

    python3 -I tools/check-fields.py --vanilla AreaTable.csv --forever AreaTable-wowf.csv

    curl -sS -o AreaTable.csv      'https://wago.tools/db2/AreaTable/csv?product=wow_classic_era'
    curl -sS -o AreaTable-wowf.csv 'https://wago.tools/db2/AreaTable/csv?product=wowf'

Exit status is 0 when every testable entry agrees and 1 when any does not. Not
in CI, for the same reason check-names.py is not: it needs a download.

WHAT THIS CANNOT TEST, and the two oracles that looked right and were not.

  faction  AreaTable.FactionGroupMask is set on 65 of 1212 rows and means
           territory for the map and for PvP, not who is standing on the
           ground. Our faction field means who holds the place, and Hostile has
           no equivalent in the mask at all. Compared anyway it reports 15
           disagreements and every one of them is the probe being wrong: the
           Deadmines sits in Alliance territory and is held by the Defias, so
           the client says Alliance and the entry says Hostile and both are
           right. Do not wire this up.
  levels   AreaTable.ExplorationLevel is the level the area stops paying
           exploration experience at, which is not a level range and for an
           instance is not even close: Gnomeregan reads 10 against a real 24-34,
           Shadowfang Keep 16 against 22-30. The oracle for levels is the level
           of the creatures standing there, which needs the creature dump bound
           to subzone geometry, and that binding does not exist.

  Instances and the capitals are excluded from the parent comparison. An
  instance row is top level in the client while the entry declares the zone it
  sits in, and that is deliberate: Detect.lua resolves an instance through the
  lax ns.FindSub for exactly this reason, naming the Deadmines and Wailing
  Caverns in its comment. A subzone copy of a capital is caught by
  tools/validate.lua instead, from the counter Data/Index.lua now records.
"""

import argparse
import csv
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import addon_entries  # noqa: E402

norm = addon_entries.norm

# Entries whose declared parent is deliberately not the client's parent. Each
# needs a reason, so that this cannot quietly become a place to hide a failure.
ALLOWED_PARENT = {
    # Instances registered as subzones of the zone they sit in. Detect.lua
    # resolves these through FindSub, which does not require the parent to
    # match, and its comment names several of them.
    "The Temple of Atal'Hakkar": "instance, resolved through FindSub",
    "Ahn'Qiraj":                 "instance, resolved through FindSub",
    "The Deadmines":             "instance, resolved through FindSub",
    "Scarlet Monastery":         "instance, resolved through FindSub",
    "Wailing Caverns":           "instance, resolved through FindSub",
    "Maraudon":                  "instance, resolved through FindSub",
    "Onyxia's Lair":             "instance, resolved through FindSub",
}


def table(path):
    rows = list(csv.DictReader(open(path)))
    byid = {int(r["ID"]): r for r in rows}
    byname = {}
    for r in rows:
        n = norm(r["AreaName_lang"])
        if n:
            byname.setdefault(n, []).append(r)
    return byid, byname


def chain(byid, row, limit=8):
    """Every ancestor name of a row, nearest first."""
    out, cur = [], row
    for _ in range(limit):
        pid = int(cur["ParentAreaID"] or 0)
        if not pid or pid not in byid:
            break
        cur = byid[pid]
        out.append(norm(cur["AreaName_lang"]))
    return out


def parent_of(byid, row):
    pid = int(row["ParentAreaID"] or 0)
    return norm(byid[pid]["AreaName_lang"]) if pid in byid else ""


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--vanilla", required=True, help="AreaTable csv, product wow_classic_era")
    ap.add_argument("--forever", required=True, help="AreaTable csv, product wowf")
    args = ap.parse_args()

    vid, vname = table(args.vanilla)
    fid, fname = table(args.forever)
    entries = addon_entries.load()

    bad = 0

    # parent
    untestable = 0
    for e in entries:
        if e["kind"] != "sub":
            continue
        if e["name"] in ALLOWED_PARENT:
            continue
        byid, byname = (fid, fname) if e["era"] == "forever" else (vid, vname)
        rows = byname.get(norm(e["name"]), [])
        if not rows:
            untestable += 1   # check-names.py's business, not this one
            continue
        want = norm(e["parent"])
        if not any(want in chain(byid, r) for r in rows):
            bad += 1
            got = sorted({c for r in rows for c in chain(byid, r)[:1]}) or ["(top level)"]
            print(f"  PARENT  {e['name']} declares {e['parent']!r}, "
                  f"the client puts it under {', '.join(got)}. The entry cannot fire.")

    # era
    for e in entries:
        if e["era"] != "forever":
            continue
        want = norm(e["parent"])
        if any(parent_of(vid, r) == want for r in vname.get(norm(e["name"]), [])):
            bad += 1
            print(f"  ERA     {e['name']} under {e['parent']!r} is marked forever, "
                  f"but the vanilla table carries that same name and parent.")

    subs = sum(1 for e in entries if e["kind"] == "sub")
    print(f"\n{subs} subzone entries, {len(ALLOWED_PARENT)} excluded with a reason, "
          f"{untestable} with no row for the name at all")
    print(f"{bad} disagreement(s)")
    if bad:
        print("CHECK FAILED")
        return 1
    print("CHECK PASSED")
    return 0


if __name__ == "__main__":
    sys.exit(main())
