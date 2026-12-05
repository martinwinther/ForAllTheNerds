#!/usr/bin/env python3
"""Audit probe P7, mechanised: the oracle's account of a zone, before you read ours.

Every other probe in `tools/audit-prompt.md` starts from one of our claims and
looks for support. P7 runs the other way: it builds what the 1.12 sources say
about a place and diffs that against the entry. No check can fail on an absence,
so this script does not try to. It prints the oracle side of the diff, in the
order the oracles rank, and leaves the reading to a person.

What it prints, for one zone:

  1. Coverage. Every child area the client gives the zone, and whether the addon
     has an entry answering to it, plus any subzone entry of ours the client does
     not carry. Three inputs, two of them not ours.
  2. Every quest sorted into the zone, with the whole of its text: Objectives,
     Details, RequestItemsText, OfferRewardText, EndText and the objective lines.
     This is where the material a wiki article will never have lives.
  3. Every quest sorted somewhere else whose text names the zone or one of its
     child areas, which is how a place gets described from the outside.
  4. Everything the zone's quest text names, creature or object, with where it
     stands. No geometry involved, so nothing in it depends on the footprint.
  5. The questgiver greetings of the creatures standing in the zone. Short,
     easy to miss, and the best single source of character in the corpus.
  6. The creature and gameobject roster inside the zone's spawn footprint: who
     and what is actually on the ground, against who our prose says is.

`npc_text` and `page_text` are deliberately not read. They carry rows that are
not in the 1.12 game at all, draenei and Exodar lines among them, so a hit in
either proves nothing. `creature_ai_texts` is empty in the Full_DB dump.

Run from the repository root:

    curl -sS -o AreaTable.csv 'https://wago.tools/db2/AreaTable/csv?product=wow_classic_era'
    python3 -I tools/check-roster.py --zone "Redridge Mountains" --areas AreaTable.csv --download

The dump is GPL-3.0 and this addon is MIT, and the wago CSVs are not ours
either. Neither is ever committed, nor any bulk extract of one: download to a
temporary directory, read it, leave it there. That is also why this is not in CI.

Exit status is 0 when the probe ran over real data and 1 when it did not. There
are three ways it does not, and all three exist because a probe that looked
nowhere and a zone with nothing to find are indistinguishable in the output:

  * a column this script needs is missing from the dump's own CREATE TABLE. The
    column offsets are read out of the schema rather than hard-coded, because an
    off-by-one in them is silent: the first draft of this extraction printed
    Details under the heading Title for a whole zone and looked perfectly fine.
  * the zone name has no row in the AreaTable. A typo there returns zero quests,
    zero areas and zero creatures, which reads exactly like a clean zone.
  * the spawn tables yield nothing on the zone's own continent. The map filter
    was hard-coded to 0 for three runs and nobody noticed, because the first
    three zones probed were all in the Eastern Kingdoms. Pointed at Darkshore it
    read no spawns at all and exited 0, with sections 4 to 8 empty.
"""

import argparse
import csv
import gzip
import os
import re
import sys
import tempfile
import urllib.request

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import addon_entries  # noqa: E402

DB_URL = (
    "https://raw.githubusercontent.com/cmangos/classic-db/master/"
    "Full_DB/ClassicDB_1_12_1_z2815.sql.gz"
)

# Only the tables whose text is authoritative for 1.12, plus the two spawn
# tables. The columns named here are resolved against the dump's own schema.
NEEDED = {
    "quest_template": (
        "entry", "ZoneOrSort", "QuestLevel", "Title", "Details", "Objectives",
        "OfferRewardText", "RequestItemsText", "EndText",
        "ObjectiveText1", "ObjectiveText2", "ObjectiveText3", "ObjectiveText4",
        "ReqCreatureOrGOId1", "ReqCreatureOrGOId2",
        "ReqCreatureOrGOId3", "ReqCreatureOrGOId4",
    ),
    "creature_template": ("Entry", "Name", "SubName"),
    "gameobject_template": ("entry", "name"),
    "creature": ("id", "map", "position_x", "position_y", "position_z"),
    "gameobject": ("id", "map", "position_x", "position_y"),
    "questgiver_greeting": ("Entry", "Type", "Text"),
}

QUEST_TEXT = ("Objectives", "Details", "RequestItemsText", "OfferRewardText",
              "EndText", "ObjectiveText1", "ObjectiveText2", "ObjectiveText3",
              "ObjectiveText4")

# Spawns of these clutter the footprint without saying anything about the place.
NOISE = re.compile(r"^(Rabbit|Chicken|Cow|Sheep|Squirrel|Deer|Spirit Healer|"
                   r"Winter Reveler|Winter's Veil|Meeting Stone|Campfire|Cozy Fire|"
                   r"Warm Fire|Blazing Fire|Bench|Chair|Cauldron|Anvil|Forge|"
                   r"Mailbox|Standing,|Hanging,|G_)", re.I)


def schema(path):
    """Column name -> index, per table, read out of the dump's CREATE TABLE."""
    cols, table = {}, None
    with gzip.open(path, "rt", encoding="utf8", errors="replace") as fh:
        for line in fh:
            head = re.match(r"^CREATE TABLE `([^`]+)`", line)
            if head:
                table = head.group(1) if head.group(1) in NEEDED else None
                if table:
                    cols[table] = []
                continue
            if table is None:
                continue
            col = re.match(r"^\s+`([^`]+)`\s", line)
            if col:
                cols[table].append(col.group(1))
            elif line.startswith(")") or re.match(r"^\s+(PRIMARY|KEY|UNIQUE|CONSTRAINT)", line):
                table = None
            if len(cols) == len(NEEDED) and table is None and all(cols.values()):
                if set(cols) == set(NEEDED):
                    break
    missing = []
    index = {}
    for table, wanted in NEEDED.items():
        if table not in cols:
            missing.append("%s (no CREATE TABLE in the dump)" % table)
            continue
        index[table] = {}
        for name in wanted:
            if name not in cols[table]:
                missing.append("%s.%s" % (table, name))
            else:
                index[table][name] = cols[table].index(name)
    if missing:
        sys.exit("SCHEMA DRIFT: the dump does not carry " + ", ".join(missing) +
                 "\nThe column offsets this probe reads are taken from the dump's"
                 " own schema. Fix the names in NEEDED before trusting any output.")
    return index


def fields(row):
    """Split one mysqldump VALUES group into its fields, honouring quotes."""
    out, buf, inq, esc = [], [], False, False
    for ch in row:
        if inq:
            if esc:
                buf.append(ch)
                esc = False
            elif ch == "\\":
                esc = True
            elif ch == "'":
                inq = False
            else:
                buf.append(ch)
            continue
        if ch == "'":
            inq = True
        elif ch == ",":
            out.append("".join(buf))
            buf = []
        else:
            buf.append(ch)
    out.append("".join(buf))
    return out


def groups(payload):
    """Top-level (...) groups of a VALUES payload, honouring quotes."""
    depth, inq, esc, start = 0, False, False, None
    for i, ch in enumerate(payload):
        if inq:
            if esc:
                esc = False
            elif ch == "\\":
                esc = True
            elif ch == "'":
                inq = False
            continue
        if ch == "'":
            inq = True
        elif ch == "(":
            if depth == 0:
                start = i
            depth += 1
        elif ch == ")":
            depth -= 1
            if depth == 0 and start is not None:
                yield payload[start + 1:i]
                start = None


def rows(path, tables):
    """Yield (table, fields) for every INSERT row of the tables asked for."""
    pat = re.compile(r"^INSERT INTO `([^`]+)` VALUES ")
    with gzip.open(path, "rt", encoding="utf8", errors="replace") as fh:
        for line in fh:
            m = pat.match(line)
            if not m or m.group(1) not in tables:
                continue
            payload = line[m.end():].rstrip().rstrip(";")
            for g in groups(payload):
                yield m.group(1), fields(g)


def clean(s):
    return re.sub(r"\s+", " ", s.replace("\\n", " ").replace("\\r", " ")).strip()


def areas(path, zone):
    """(zone id, {child id: name}, continent id) from the client's AreaTable.

    The continent is returned because the spawn tables carry every map in one
    file and have to be filtered to the zone's own. Hard-coding that filter to
    map 0 made the probe read no spawns whatever for all of Kalimdor, and the
    run still exited 0: sections 4 to 8 printed nothing, which is exactly what a
    zone with nobody in it would print.
    """
    rows_ = list(csv.DictReader(open(path, encoding="utf8")))
    hit = [r for r in rows_ if r["AreaName_lang"] == zone and r["ParentAreaID"] == "0"]
    if not hit:
        named = [r for r in rows_ if r["AreaName_lang"] == zone]
        extra = (" It is in the table as a child of area %s, so it is a subzone"
                 " rather than a zone." % named[0]["ParentAreaID"]) if named else ""
        sys.exit("NO SUCH ZONE: the AreaTable has no top-level area named %r.%s\n"
                 "A zone this probe cannot find returns no quests, no areas and no"
                 " creatures, which reads exactly like a zone with nothing to"
                 " find. Check the spelling against the client." % (zone, extra))
    zid = hit[0]["ID"]
    kids = {r["ID"]: r["AreaName_lang"] for r in rows_ if r["ParentAreaID"] == zid}
    return zid, kids, hit[0]["ContinentID"]


# The dev-leftover rule `tools/area-sweep.md` states, as a predicate. The first
# version of this test was `name.startswith(("UNUSED", "Unused"))`, and the
# client does not put the marker at the front: it writes "Orgrimmar UNUSED",
# "Hunter Rise UNUSED", "Elder RiseUNUSED" with no space, "TESTAzshara" and
# "Delete ME". Measured across all 47 zones with an entry, that spelling missed
# 24 leftovers and stopped the gate on nine zones, of which only two held a real
# unrecorded place. A gate that cries wolf on seven zones out of twenty-two
# teaches whoever runs it next to skip the message.
LEFTOVER = re.compile(r"UNUSED|\bUnused\b|^TEST|^Delete ME$|\*\*\*|DELETE ME"
                      r"|Designer Island|Programmer Isle|GM Island|Prototype")


def leftover(name):
    """True for a name the client never meant a player to read."""
    return bool(LEFTOVER.search(name))


def registers():
    """Every area name written down anywhere, whatever the verdict was.

    A gap that is recorded can go stale, and `tools/check-gaps.py` fails when it
    does. A gap that was never recorded cannot go stale, so nothing downstream
    could see it: the subzone sweep binned four Eastern Plaguelands areas under
    "Wrath death-knight content" and `tools/coverage.md` then reported the zone
    100% complete. This reads the registers as one set and does not care which
    file a name is in or what it says, only that somebody adjudicated it.
    """
    names = set()
    for path in ("tools/coverage.md", "tools/no-source.md", "tools/area-sweep.md",
                 "tools/area-gaps.tsv"):
        try:
            text = open(path, encoding="utf8").read()
        except OSError:
            continue
        names.update(m.group(1).strip() for m in re.finditer(r"^- \[[ x]\] (.+)$", text, re.M))
        for line in text.split("\n"):
            if line.startswith("| ") and not line.startswith(("| Place", "|---", "| parent")):
                names.add(line.split("|")[1].strip())
            elif line.count("\t") >= 3 and not line.startswith(("#", "parent")):
                names.add(line.split("\t")[2].strip())
    return names


def trimmed_box(points, pad, trim):
    """A bounding box over the middle of the spawns, so one stray does not widen it."""
    xs = sorted(p[0] for p in points)
    ys = sorted(p[1] for p in points)
    lo = int(len(xs) * trim)
    hi = max(lo, len(xs) - lo - 1)
    return (xs[lo] - pad, xs[hi] + pad, ys[lo] - pad, ys[hi] + pad)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--zone", required=True, help='zone name, e.g. "Redridge Mountains"')
    ap.add_argument("--areas", required=True, help="AreaTable csv, product wow_classic_era")
    ap.add_argument("--db", help="path to the ClassicDB .sql.gz")
    ap.add_argument("--download", action="store_true", help="fetch the dump to a temp dir")
    ap.add_argument("--pad", type=float, default=80.0, help="footprint padding, yards")
    ap.add_argument("--span", type=float, default=2500.0,
                    help="widest a named thing's spawns may spread before it is"
                         " treated as scenery rather than a landmark, yards")
    ap.add_argument("--trim", type=float, default=0.02,
                    help="fraction of spawns dropped from each end of each axis")
    ap.add_argument("--box", nargs=4, type=float, metavar=("X0", "X1", "Y0", "Y1"),
                    help="give the footprint explicitly instead of deriving it")
    args = ap.parse_args()

    zid, kids, cmap = areas(args.areas, args.zone)

    tmp = None
    path = args.db
    if args.download:
        tmp = tempfile.mkdtemp(prefix="ftn-classicdb-")
        path = os.path.join(tmp, "classicdb.sql.gz")
        sys.stderr.write("downloading the 1.12.1 world database to %s\n" % tmp)
        urllib.request.urlretrieve(DB_URL, path)
    elif not path:
        ap.error("pass --db with a path, or --download to fetch it")

    col = schema(path)
    q, ct, gt = col["quest_template"], col["creature_template"], col["gameobject_template"]
    cs, gs, gr = col["creature"], col["gameobject"], col["questgiver_greeting"]

    quests, elsewhere_rows, creatures, objects = [], [], {}, {}
    spawns, go_spawns, greetings = [], [], {}
    for table, f in rows(path, set(NEEDED)):
        if table == "quest_template":
            quests.append(f) if f[q["ZoneOrSort"]] == zid else elsewhere_rows.append(f)
        elif table == "creature_template":
            creatures[f[ct["Entry"]]] = (f[ct["Name"]], f[ct["SubName"]])
        elif table == "gameobject_template":
            objects[f[gt["entry"]]] = f[gt["name"]]
        elif table == "creature" and f[cs["map"]] == cmap:
            spawns.append((f[cs["id"]], float(f[cs["position_x"]]),
                           float(f[cs["position_y"]]), float(f[cs["position_z"]])))
        elif table == "gameobject" and f[gs["map"]] == cmap:
            go_spawns.append((f[gs["id"]], float(f[gs["position_x"]]),
                              float(f[gs["position_y"]])))
        elif table == "questgiver_greeting" and f[gr["Type"]] == "0":
            greetings[f[gr["Entry"]]] = f[gr["Text"]]

    # Sections 4 through 8 all read the spawn tables, so a filter that matches
    # nothing empties every one of them at once and leaves the run exiting 0.
    # That is how the hard-coded map 0 survived three runs: Redridge, Western
    # Plaguelands and Eastern Plaguelands are all on it, and Darkshore is the
    # first Kalimdor zone this probe was pointed at. A continent with no spawns
    # at all does not exist, so this cannot be a true result for any real zone.
    if not spawns:
        sys.exit("NO SPAWNS LOADED: the creature table yielded no rows on map %s,"
                 " the continent the AreaTable gives for %s.\n"
                 "Sections 4 to 8 all read that table, so every one of them would"
                 " print nothing and the run would still exit 0, which is what a"
                 " zone with nobody standing in it looks like. Either the map id"
                 " is wrong or the column moved. No continent is empty."
                 % (cmap, args.zone))

    # A zone where nobody has a greeting is a finding: Redridge's greetings were
    # the best source in it and Western Plaguelands has none at all. A greeting
    # table that came back empty is a broken probe. Section 6 prints "0 of N"
    # for both, so the difference has to be caught here or not at all.
    if not greetings:
        sys.exit("NO GREETINGS LOADED: questgiver_greeting yielded no rows of"
                 " Type 0 anywhere in the dump, so section 6 can only ever"
                 " print zero and would do so for a zone full of them.\n"
                 "Either the table is absent from this dump or the Type"
                 " filter no longer matches it. Check it before trusting a"
                 " run; zero greetings in one zone is a result, zero in the"
                 " table is not.")

    print("=" * 72)
    print("P7 roster: %s (area %s), %d child areas in the client" %
          (args.zone, zid, len(kids)))
    print("=" * 72)

    index = addon_entries.by_name()
    entries = addon_entries.load()
    written_down = registers()
    unrecorded = []
    print("\n-- 1. Coverage ------------------------------------------------------")
    for aid, name in sorted(kids.items(), key=lambda kv: kv[1]):
        hits = index.get(addon_entries.norm(name), [])
        if hits:
            mark = "ok      "
        elif name in written_down or leftover(name):
            mark = "gap, logged"
        else:
            mark = "UNRECORDED"
            unrecorded.append((name, aid))
        print("  %-11s %-28s [%s]" % (mark, name, aid))
    client_names = {addon_entries.norm(n) for n in kids.values()}
    ours = [e for e in entries if e["kind"] == "sub" and e["parent"] == args.zone]
    for e in ours:
        if addon_entries.norm(e["name"]) not in client_names:
            print("  NOT A CHILD AREA  %s" % e["name"])
    print("  %d of %d child areas have an entry; we carry %d subzone entries here"
          % (sum(1 for n in kids.values() if index.get(addon_entries.norm(n))),
             len(kids), len(ours)))

    def show(f, head):
        print("\n%s [%s] level %s :: %s" % (head, f[q["entry"]], f[q["QuestLevel"]],
                                            clean(f[q["Title"]])))
        for k in QUEST_TEXT:
            v = clean(f[q[k]])
            if v and v != "NULL":
                print("    %-17s %s" % (k + ":", v))

    quests.sort(key=lambda f: int(f[q["QuestLevel"]] or 0))
    print("\n-- 2. Quests sorted into the zone (%d) ------------------------------"
          % len(quests))
    for f in quests:
        show(f, "  ---")

    names = re.compile("|".join(re.escape(n) for n in
                                [args.zone] + sorted(kids.values())), re.I)
    outside = [f for f in elsewhere_rows
               if names.search(" ".join(f[q[k]] for k in ("Title",) + QUEST_TEXT))]
    print("\n-- 3. Quests sorted elsewhere that name the zone (%d) ---------------"
          % len(outside))
    for f in outside:
        show(f, "  --- zone %s" % f[q["ZoneOrSort"]])

    # Everything the zone's own quest text names, wherever it stands. This is
    # the section that earns the probe: Gath'Ilzogg, Morganth, Tharil'zun and
    # the captured servant in Render's Valley are all here, and none of them
    # needs any geometry to find. A gameobject is matched on its name with a
    # leading word optionally dropped, because quest 94 says "Lion Statue" while
    # the object is called "Old Lion Statue".
    useful = lambda cid: not NOISE.match(creatures.get(cid, ("", ""))[0])  # noqa: E731
    quest_text = " ".join(clean(f[q[k]]) for f in quests for k in ("Title",) + QUEST_TEXT)

    def mentioned(name):
        """Is this template name in the quest text, as whole words?

        Word boundaries matter more than they look. Plain substring matching put
        every Meeting Stone in the game on the Redridge list, because "Stone"
        falls inside "Stonewatch". So does the leading-word rule that catches
        "Old Lion Statue" from quest 94's "Lion Statue": allowed only when what
        is left is still two words, or every Food Crate in the world arrives on
        the back of "the Crate of Horseshoes".
        """
        if len(name) <= 4 or NOISE.match(name):
            return False
        forms = [name]
        rest = name.split(" ", 1)[1] if " " in name else ""
        if rest.count(" ") >= 1:
            forms.append(rest)
        return any(re.search(r"\b%s\b" % re.escape(f), quest_text) for f in forms)

    def local(span):
        """Spawned tightly enough to be about one place rather than scenery."""
        (xa, xb, ya, yb) = span
        return max(xb - xa, yb - ya) <= args.span

    named_c = {cid for cid, (nm, _) in creatures.items()
               if mentioned(nm) and useful(cid)}
    named_g = {gid for gid, nm in objects.items() if mentioned(nm)}

    # The footprint, for the creatures the quest text does NOT name: who else is
    # standing on this ground. Seeded from the creatures the zone's quests
    # require to be killed, because those are in the zone by construction.
    #
    # It is a seed and it is not the zone. Most quests in a vanilla zone are item
    # turn-ins carrying no creature objective at all, so the seed can sit over
    # one part of the zone and miss the rest: Redridge's 36 quests name five
    # creatures between them, all gnolls in the west, and the box stops short of
    # the whole eastern half. Growing it towards the creatures the quest text
    # names was tried and abandoned, because that set includes the ones a zone
    # sends you out of the zone to visit, and two rounds of it from Redridge
    # reached Stormwind. Section 5 reports what fell outside, and --box is how
    # the next pass covers it.
    wanted = set()
    for f in quests:
        for i in (1, 2, 3, 4):
            cid = f[q["ReqCreatureOrGOId%d" % i]]
            if cid and cid.lstrip("-").isdigit() and int(cid) > 0:
                wanted.add(cid)
    seed = [(x, y) for cid, x, y, _ in spawns if cid in wanted and useful(cid)]

    print("\n-- 4. Footprint ----------------------------------------------------")
    if args.box:
        x0, x1, y0, y1 = args.box
        print("  x [%.0f, %.0f]  y [%.0f, %.0f], given on the command line"
              % (x0, x1, y0, y1))
    elif len(seed) >= 8:
        x0, x1, y0, y1 = trimmed_box(seed, args.pad, args.trim)
        print("  x [%.0f, %.0f]  y [%.0f, %.0f]" % (x0, x1, y0, y1))
        print("  seeded from %d spawns of %d quest-objective creatures, padded"
              " %.0f, trimmed %.0f%%" % (len(seed), len(wanted), args.pad,
                                         args.trim * 100))
        # A derived box is only about one zone while the quests that seeded it
        # stay in it. Azshara's send the player to Tanaris and Winterspring, so
        # its box came out 10,275 by 6,421 and section 7 reported 1,667
        # creatures. Measured over the 39 zones with an entry and a box, the
        # median longest axis is 2,261 yards and no Eastern Kingdoms zone passes
        # 3,534, so 4,000 is a line nothing legitimate sat above.
        longest = max(x1 - x0, y1 - y0)
        if longest > 4000:
            print("  WARNING: the longest axis is %.0f yards against a median of"
                  " 2,261 for\n  all zones measured. A box this wide is not"
                  " about one zone, so sections 5\n  to 8 below are likely to"
                  " include a neighbour's ground. Pass --box to\n  cut it down"
                  " before reading a roster off it." % longest)
    else:
        x0 = x1 = y0 = y1 = None
        print("  Only %d usable seed spawns, too few to place a box. Everything"
              " below\n  comes from the quest text alone until --box is given."
              % len(seed))
    print("  This is the ground the zone's kill objectives sit on, not the zone."
          "\n  Positions are points, not areas: the client decides which subzone a"
          "\n  point falls in from map data neither oracle carries, so a creature"
          "\n  near a boundary needs a third source before it goes in an entry.")

    def placed(x, y):
        return x0 is not None and x0 <= x <= x1 and y0 <= y <= y1

    extent = {}
    for cid, x, y, z in spawns:
        if cid in named_c:
            a = extent.setdefault(("c", cid), [0, x, x, y, y, z, z, 0])
            a[0] += 1
            a[1], a[2] = min(a[1], x), max(a[2], x)
            a[3], a[4] = min(a[3], y), max(a[4], y)
            a[5], a[6] = min(a[5], z), max(a[6], z)
            a[7] += 1 if placed(x, y) else 0
    for gid, x, y in go_spawns:
        if gid in named_g:
            a = extent.setdefault(("g", gid), [0, x, x, y, y, 0, 0, 0])
            a[0] += 1
            a[1], a[2] = min(a[1], x), max(a[2], x)
            a[3], a[4] = min(a[3], y), max(a[4], y)
            a[7] += 1 if placed(x, y) else 0

    scenery = [k for k, a in extent.items()
               if not local((a[1], a[2], a[3], a[4]))]
    for k in scenery:
        del extent[k]

    print("\n-- 5. Named in the zone's own quest text (%d of them placed) --------"
          % len(extent))
    print("  OUT means no spawn of it falls inside the footprint above, which is"
          "\n  either a thing the quest sends you out of the zone for or a part of"
          "\n  the zone the footprint does not cover. Both want reading."
          "\n  %d more were dropped as scenery, spawned over more than %.0f yards:"
          "\n  a Meeting Stone is named in every zone and is about none of them."
          % (len(scenery), args.span))
    unplaced = 0
    def label(k):
        kind, i = k
        if kind == "c":
            nm, sub = creatures[i]
            return nm + (" <%s>" % sub if sub and sub != "NULL" else "")
        return objects[i] + " (object)"
    for k in sorted(extent, key=label):
        n, xa, xb, ya, yb, za, zb, inb = extent[k]
        if not inb:
            unplaced += 1
        print("  %-4s %4d  %-44s x[%.0f,%.0f] y[%.0f,%.0f]"
              % ("" if inb else "OUT", n, label(k)[:44], xa, xb, ya, yb))
    print("  %d of %d named things have no spawn inside the footprint"
          % (unplaced, len(extent)))

    inside = {}
    for cid, x, y, z in spawns:
        if placed(x, y):
            nm, sub = creatures.get(cid, ("(not in creature_template)", ""))
            if NOISE.match(nm):
                continue
            a = inside.setdefault(nm, [0, sub, x, x, y, y, z, z, cid])
            a[0] += 1
            a[2], a[3] = min(a[2], x), max(a[3], x)
            a[4], a[5] = min(a[4], y), max(a[5], y)
            a[6], a[7] = min(a[6], z), max(a[7], z)

    print("\n-- 6. Questgiver greetings of creatures in the footprint -----------")
    said = 0
    for nm in sorted(inside):
        cid = inside[nm][8]
        if cid in greetings:
            said += 1
            print("  %s: %s" % (nm, clean(greetings[cid])))
    print("  %d of %d creatures here carry a greeting" % (said, len(inside)))

    print("\n-- 7. Creature roster inside the footprint (%d distinct) ------------"
          % len(inside))
    for nm in sorted(inside):
        n, sub, xa, xb, ya, yb, za, zb, cid = inside[nm]
        tag = " <%s>" % sub if sub and sub != "NULL" else ""
        print("  %4d  %s%s [%s]  x[%.0f,%.0f] y[%.0f,%.0f] z[%.0f,%.0f]"
              % (n, nm, tag, cid, xa, xb, ya, yb, za, zb))

    go_inside = {}
    for gid, x, y in go_spawns:
        if placed(x, y):
            nm = objects.get(gid, "(not in gameobject_template)")
            if NOISE.match(nm):
                continue
            a = go_inside.setdefault(nm, [0, x, y, gid])
            a[0] += 1
    print("\n-- 8. Gameobject roster inside the footprint (%d distinct) ----------"
          % len(go_inside))
    for nm in sorted(go_inside):
        n, x, y, gid = go_inside[nm]
        print("  %4d  %s [%s] near x=%.0f y=%.0f" % (n, nm, gid, x, y))

    if tmp:
        print("\nThe database is in %s and is not to be committed." % tmp)

    if unrecorded:
        sys.stderr.write(
            "\nUNRECORDED AREAS: %d child area(s) of %s have no entry and no row in"
            " tools/coverage.md, tools/no-source.md, tools/area-sweep.md or"
            " tools/area-gaps.tsv:\n" % (len(unrecorded), args.zone))
        for name, aid in unrecorded:
            sys.stderr.write("  %s [%s]\n" % (name, aid))
        sys.stderr.write(
            "Decide each one and write the decision down: an entry, or a row saying"
            " why there is none. An unrecorded gap is the one kind no other check can"
            " see, because it has nothing to go stale against.\n")
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
