# Finding the errors the method cannot see

A prompt for auditing this addon's lore, written to be run by somebody with no
memory of previous runs.

`tools/prompt.md` is the contract for writing an entry. `tools/era-audit.md` is
the account of what went wrong before. This file is neither. It is for the next
error, which will not look like the last one.

## Why this exists, in one paragraph

The vanilla-era sweep read all 907 vanilla entries against the client's own data
across 37 runs, built a 2,480-row term ledger, and gated the build on it. A
player then found that five entries put a crater at Dalaran, which belongs to a
much later point in the story. The sweep had reviewed two of those five and
passed them. It passed them because every word in the sentence was genuinely
vanilla and because the entry was called `Dalaran Crater`, a real area name in a
later client, so the name read as corroboration. Nothing was wrong with the
method. The error was sitting in a place the method does not look.

## The governing idea

**Do not hunt for the last error. Hunt for the surfaces the checks do not
read.** Content in an unread surface has never been verified by anything, so
that is where error accumulates, silently, for as long as the surface stays
unread.

In this project the gate reads `hook`, `lore` and `didYouKnow` and nothing else.
Everything in this list is therefore unverified by construction:

| Surface | What it can assert without being checked |
|---|---|
| the entry `name` | a state, an owner, a shape, an era |
| `aliases` | that the client calls the place this, and that no other entry answers to it |
| `readMore` titles | that an article exists and is about this place |
| `parent` | which zone the place is in |
| `faction` | who holds it |
| `levels` | when a player meets it |
| `era` and `spoiler` | which game this belongs to |
| the absence of a paragraph | everything the sources say that the entry leaves out |

That table is the audit. Each row below is a probe for one of them.

### The same idea, applied to the checks themselves

A check that compares two of our own files to each other reads neither the
world nor the addon. Both files can go stale in the same direction at the same
time, and then they agree, and the check passes, and the passing check is what
stops anyone looking.

That is not hypothetical. `tools/check-gaps.py` held `tools/coverage.md` and
`tools/no-source.md` against each other for weeks while four places sat in both
as empty with nothing to write from. All four had been written. Three had full
lore from Forever quest text, and one of those three had a row in `no-source.md`
saying in as many words that no quest mentioned it. The CI step was even
labelled as catching this. It could not, because it never asked the addon what
it had.

So when a check passes, ask what it compared. If both sides are ours, it has
told you we are self-consistent, which is not the same as being right. Give it
a third input that neither side controls: the addon, the client, or a source.

## The probes

Run one probe per run. Each says what a hit means and, as importantly, what it
does not mean.

### P1. Does the client have this name at all?

**Mechanised: `tools/check-names.py`.** It takes both AreaTables, excludes the
categories the test cannot apply to, and prints what is left. Not in CI, because
it needs a download.

Every entry name and alias, matched against the AreaTable of the client that
entry belongs to. A miss means the client would never report that string, so the
entry can only be reached by looking it up by name.

A hit may be: a name imported from a later client, which is the Dalaran case; a
name the client spells differently, as with `Andorhal` against the client's
`Ruins of Andorhal`; a second entry sitting beside a correctly named one; or a
name nothing in the game uses.

Three categories the test cannot apply to, and the reason each is a category
rather than a hit. **Instances** are not subzone areas. **City interiors** are
not areas either: `wow_classic_era`'s `AreaTable` has no row containing the word
district or quarter anywhere in it, and Stormwind City has exactly one child
area, the Valley of Heroes. **Quest-named landmarks** are real places the client
never registers as areas, like the Un'Goro pylons and the Lion's Pride Inn; the
script lists them with the quest that names each, because an exclusion without a
reason rots into a place to hide a failure.

Match each entry against its **own** client. A `forever` entry lives in a client
that carries the vanilla areas plus Forever's, so testing it against our 68-row
new-zone worklist reports twelve places that are not missing at all.

The numbers from the first run are the argument for all of the above: 64 names
before the exclusions, 26 with the wrong Forever table, 15 with the right one,
9 once the quest-named landmarks were listed. Only then was any of it worth
reading.

### P2. Does the name claim more than the prose proves?

Cover the entry's name and read only the hook and the lore. Then ask what the
name is asserting, and whether the prose you just read supports it.

This is the Dalaran catch stated generally, and no script will do it. `Dalaran
Crater` asserts a crater. The prose never proved one, and nobody noticed,
because the name had already settled the question before the first sentence.

**Narrow it by naming claims, not by state words.** The obvious filter is names
containing a state: Ruins of, Crater, Abandoned, Lost, Sunken, Burning, Fallen.
That was tried first and produced 59 candidates and nothing at all. Three looked
like hits and all three were the filter catching a word that is simply part of a
real place name, as at Forlorn Rowe and the Forgotten Coast. A state word in a
name is usually just the name.

What produced every name error this project has actually had is an entry
**explaining its own name**. Staghelm Point, Gavin's Naze, Twilight Vale,
Vul'Gol and the Headland were all etymologies. So grep the prose for the claim
rather than the name for the word:

    lua tools/dump-prose.lua | grep -nEi \
      "named (for|after)|takes its name|gets its name|the name (is|comes|belongs)|is named"

That returns about 110 entries and 140 claims, which is a reading list for one
run. Work it in bands and record where you stopped. Most will be sound, and the
sound ones are worth seeing too: an entry that says "nothing in this period
explains the name" is doing exactly what it should.

### P3. Who else says this, and was it checked there too?

Find distinctive claims that appear in more than one entry. For each, establish
whether it was verified once and copied, or verified in each place.

Run 10 of the sweep found two of its own four findings were corrections that had
been applied to the entry the error was spotted in and never carried across.
**A correction is not finished when the entry it was found in is fixed.** The
same holds for an unverified claim: it spreads by being reused.

Run on 2026-11-30. The method that worked: dump the prose with
`tools/dump-prose.lua`, shingle it into eight-word runs, keep the runs that
appear in more than one entry, and then read the whole sentence from each side.
102,000 words gave 71 entry groups, which is a readable afternoon. Exact
repeated sentences were only 4, so paraphrase is where the work is.

**What it found is the shape to look for: a list copied and then extended in one
copy only.** Two Dalaran entries named the archmages who studied there. One said
Khadgar, Jaina Proudmoore, Antonidas and Kel'Thuzad; the other said the same
four with Medivh in front. Nothing supports Medivh in it. He held Karazhan as
Guardian of Tirisfal, Dalaran sent him apprentices rather than teaching him,
and he rebuked most of them. The shorter list was the verified one and the
longer had grown a name.

**Where it found nothing, and why that is worth knowing.** Reused background is
not an error here, because the addon is per-place and the same fact belongs
wherever it is relevant. The ogres being Gul'dan's leavings appears in four
entries and is consistent in all four. Counts looked like the best automatic
contradiction detector and produced four flags, every one a false positive: the
five dragon Aspects against the four scepter shards are both right, and dwarf
clans against centaur clans are different nouns. Checking the shards took
reading the quest chain to find that the bronze shard exists and is simply
never recovered.

**Do not trust a probe's own description of itself.** `check-names.py` said it
matched every entry name and alias against the client. Its test was one `any()`
over the name and the aliases together, so an entry whose own name matched was
never examined again and no alias was ever really checked. It had been passing
in that state for weeks. The name test is now its own, and aliases are held to a
weaker standard with every unconfirmable one listed with a reason.

### P4. What is this entry's only source?

For each claim, name the oracle. If the honest answer is "another of our
entries", the claim has never been verified at all; it has been agreed with.

The sweep found entries contradicting each other many times, because a
contradiction is visible. Two entries quietly agreeing on something false is
not, and nothing in the build can see it.

Run on 2026-12-02. **The claim-level version of this probe cannot be
mechanised, and saying why is part of the answer.** No claim in the corpus
carries its own source. `readMore` looks like one and is not: it is an optional
hint, 368 of 974 entries have none at all, and the sweep verified most of what
it verified against quest text that `readMore` was never going to cite. A
missing `readMore` is not evidence of anything.

**What does record sources is the ledger, and nothing read that column.**
`tools/era-terms.tsv` carries a source for all 2,493 terms, and until this run
`validate.lua` parsed columns 1, 2, 3 and 5 and skipped 4. The one place in the
project that says where evidence came from was the one place nothing checked.
Six rows had drifted to a shorter spelling, all six really citing cmangos. The
validator now requires every row to name a recognised oracle, and restricts the
two inward-pointing sources to the verdicts where pointing inward is the right
answer: "our prose" to `fragment`, where the claim is about our own
capitalisation, and "tools/" to `out-of-era`, where the row records a ban.

**For the prose, target the reading rather than reading everything.** The
claims most at risk are relational ones, X was Y's son or student or killer,
resting on a term whose only oracle is the wiki or a `history` verdict, because
a relation is easy to assume and nothing in the game text states it. Filtering
for that gave 10 sentences out of 102,000 words, which is an hour's work, and
one of them was wrong: Faol's Rest had Arthas Menethil as Alonsus Faol's own
best student. The wiki lists Faol's students and Arthas is not among them.
Uther was Faol's apprentice and the first paladin; Arthas was Uther's pupil.

That error could not have been caught by P3, because only one entry says
anything about it. **A claim made once is the hardest kind to check, and the
relational filter is the cheapest way found so far to pick those worth
reading.**

### P5. Does the linked article describe this place?

**Mechanised: `tools/check-refs.py`.** Fails on a dead reference, and reports
disambiguation landings, odd redirects and `(Classic)` candidates as leads. It
needs the network and is not in CI.

Every `readMore` title: does it exist, and is it about the same thing?

Both halves fail in practice. The validator checks only that a reference
produces a valid address. Six dead links shipped: four of them Forever entries
pointing at pages the wiki has not written, and two simply mistitled,
`Zzarc' Vul` for `Zzarc'Vul` and `Wasteland (quest)` for `Wasteland`.

A title can also exist and be wrong, in three ways the first run found:

- **A different place of the same name.** There is an article called Eastwind
  Shore and it is in the Grizzly Hills, while the Riverglades has its own.
- **A disambiguation page**, which hands the reader a menu instead of an
  article. Five shipped, including `Margoz`, where the right target is
  `Margoz (orc)` and the other option is a novel character.
- **The wrong kind of thing under the right name.** We cited `The Venture Co.`
  meaning the company; the bare page is a retail quest and the company is at
  `Venture Company`.

**Do not apply the (Classic) rule mechanically here.** It is the most reliable
tell in `era-audit.md` for prose, and for `readMore` it is right only sometimes.
The first run found 71 bare titles with a real `(Classic)` article and only 16
were switches. Classify the `(Classic)` page before touching anything:

| The (Classic) page is | Do |
|---|---|
| a quest | switch. The vanilla quest has different objectives, levels and text |
| a zone | leave. `Stranglethorn Vale (Classic)` sends you to the bare title "for lore and history", which is what this addon is |
| an instance | leave, same reasoning |
| a character | leave. `Kel'Thuzad (Classic)` is the raid encounter at 14k; the bare page is the character at 73k |

And five of the 21 quest-shaped hits were NPC or faction names where the
`(Classic)` page is a coincidentally-named quest. Check what the citing entry
meant before switching even those.

One limitation with nothing to fix: three vanilla names redirect to pages
titled for a later era and no vanilla-specific page exists. The reader lands on
the right subject under the wrong era's name: The People's Militia to
Westfall Brigade, Sandfury to Farraki tribe, Zandalar tribe to Zandalari
Empire.

### P6. Do the unread fields agree with the client?

Mechanised as `tools/check-fields.py`. Run on 2026-11-29.

**`parent` is not a metadata field, it is a switch.** `Detect.lua` resolves a
subzone through `ns.FindSubIn`, which requires the declared parent to equal the
zone the player is standing in and returns nothing otherwise. An entry whose
parent disagrees with the client never fires for anybody. The first run found
three: Lordamere Internment Camp and Corrahn's Dagger were grouped under
Hillsbrad Foothills while the client parents both to Alterac Mountains, and the
Gates of Ironforge inherited Ironforge while the client reports Dun Morogh at
the Gates. Corrahn's Dagger's own hook said "in the Alterac Mountains" the
whole time, which is the lesson: the prose was right and the field nobody reads
was wrong.

**`era` has to be compared on name and parent together.** On the name alone it
reports three leads and all three are correct entries. The Forbidding Sea is a
Forever subzone of Riverglades and also five vanilla coastlines; Ruins of
Lordaeron is a vanilla subzone of Tirisfal Glades and a top-level Forever area.
On the pair, zero.

**`faction` and `levels` are not testable from the client, and the oracles that
look right are worse than nothing.** `FactionGroupMask` is territory for the
map and for PvP, not who holds the ground, and our vocabulary has `Hostile`,
which the mask cannot express at all: it reports 15 disagreements and every one
is the probe being wrong. `ExplorationLevel` is where an area stops paying
exploration experience, which for Gnomeregan reads 10 against a real 24-34. Both
are written up in `check-fields.py` as dead ends so nobody wires them up.

**The thing worth carrying to every other probe.** Two findings in this run were
unreachable duplicate entries, and `Data/Index.lua` was already dropping them at
load, with a comment naming the exact two places. A new validator gate written
to catch them passed with one sitting in the data files, because by the time any
gate can walk the index the safety net has already removed the evidence. Only
breaking the gate on purpose revealed that. A gate downstream of a fallback
tests the fallback, not the data.

### P7. What do the sources say that we do not?

Invert the method. Instead of taking each claim and looking for support, take
the oracle's account of the place and diff it against the entry.

Every other probe finds a wrong sentence. This one finds a missing one, which no
check can ever fail on. Most of the sweep's best material came out of it: the
quest text that explains why a dome is there, the officer who cannot be bothered
to walk down the coast, the boy making mud dragons instead of watching sheep.

**Mechanised: `tools/check-roster.py`.** It prints the oracle side of the diff
for one zone. Not in CI, because it needs a download.

Run on 2026-12-03, on Redridge Mountains, one zone end to end. **The method is
one zone at a time, and the order to read the oracles in is the order they
rank.** `quest_template` sorted on `ZoneOrSort` gives every quest in the zone
with the whole of its text, which is the richest source in the project; then
every quest sorted elsewhere whose text names the zone or one of its child
areas, which is how a place gets described from the outside; then
`questgiver_greeting`, which is four lines per creature and had never been read
by anything here; then the spawn tables for who is on the ground. Only then the
entry. About three hours for seventeen entries, most of it reading.

**The shape of finding it produces is not the one it was built for.** Six
entries changed in Redridge and only four of the changes were additions. The
other two were claims that no forward pass would ever have questioned, because
the inversion reaches a place by asking who is standing there: Three Corners had
"the handful of guards posted here" where 1.12 has exactly one guard on a road
patrol and the watchtower is Cataclysm, and Render's Valley was put in the south
rather than the south-east and called the staging ground for the pressure on
Lakeshire, which is Render's Camp in the north and says so in quest 128.
**Asking what is missing is also the cheapest way found so far to catch what is
wrong in a place nobody has had a reason to re-read.**

**The additions that earned their place all came from somewhere a wiki article
would not go.** Three letters rather than one out of Lakeshire, with Westfall
and Duskwood both answering that Stormwind abandoned them too. Foreman Oslow
rebuilding the bridge under siege and defending his on-time-and-under-budget
record, out of a `questgiver_greeting` row. Dockmaster Baren noticing his
murlocs are a long way from the sea and wondering what they are running from.
A stone lion that has kept a lonely watch on the Tower of Ilgalar for decades,
described in passing by the quest that uses it.

**What it cannot see, and the two numbers that bound it.** The reading does not
compress: three hours a zone puts the vanilla corpus at roughly fifty runs,
more than the sweep itself took, so this is not a sweep and should not be run as
one. Pick the zone whose quest text is richest. And `creature` and `gameobject`
carry a point and a map id, never an area id, while the client decides which
subzone a point falls in from map data neither oracle carries. So a creature
near a boundary needs a third source before it goes in an entry, and skipping
that step files a true fact under the wrong place, which is error class 3. The
captured servant in Render's Valley took the wiki to place. Deriving a zone's
spawn footprint automatically is also harder than it looks, and the probe
deliberately stops short: it seeds a box from the quest-objective creatures,
reports every named thing outside it as `OUT`, and leaves `--box` to the reader.
Growing the box towards everything the quest text names was built and removed,
because that set includes everyone a zone sends you out of the zone to visit and
two rounds of it from Redridge reached Stormwind.

Run on 2026-12-04, on Western Plaguelands, nine entries changed in about four
hours. **Count before choosing the zone.** Run 1 left a shortlist picked by
impression and every zone on it was wrong: ranking all top-level areas by the
quest text `quest_template` sorts into them took under a minute and put Western
Plaguelands first at 88,267 characters over 17 entries, against Redridge's
24,784 over the same 17. Richest per entry is the number that matters, and the
ranking is the first thing to run.

**The oracles are not the same set in every zone, so a quiet one is news.**
`questgiver_greeting`, which produced Redridge's best single find, is empty for
all 67 creatures here and for the zone entire. What stood in for it was the
"sorted elsewhere" section: Caer Darrow's best fact is in an Eastern
Plaguelands quest, and Northridge's two claimants are in a Tirisfal quest and a
Western Plaguelands one that mirror each other. **A zone's material does not
have to be filed under the zone.** That emptiness is also now a gate: the probe
exits 1 if the greeting table yields nothing at all anywhere, because "0 of 67"
is what a broken join prints too, and zero in one zone is a result while zero in
the table is a probe that looked nowhere.

**The deletion shape from run 1 repeated, by a different route.** Run 1 caught
two wrong claims by asking who was standing in a place. Run 2 caught one by
asking whether a herb grew where the entry said it did: the Weeping Cave claimed
Plaguebloom at its mouth, and the nearest of its 191 spawns is 487 yards off.
Across two runs, twelve of fifteen changes were additions and three were
deletions of claims no forward pass would have questioned. **The inversion keeps
paying twice, and the second payment is always a detail nobody had a reason to
re-read.**

**The third oracle earned its rank again.** Lord Maldazzar spawns at z=31 where
the ground is z≈80, beside Uther's Tomb, exactly matching a quest's warning
about an adjacent Scourge-infested tomb. The wiki says he belongs to a
Cataclysm area and is known to spawn below ground. The coordinate was a bug, not
a cave, and nothing was written. **A point that fits the story too neatly is the
one to take to the wiki first.**

**On the footprint, the limitation above is worse in a spread-out zone.** The
derived box covered 13 of 17 child areas and missed Hearthglen, Caer Darrow, the
Bulwark and the Weeping Cave, because the kill objectives all sit in the middle.
Four extra `--box` runs were needed. Budget five probe runs for a zone shaped
like this one, and read `60 of 92 named things have no spawn inside the
footprint` as the warning it is.

Run on 2026-12-04, on Eastern Plaguelands, four hours. **Run the coverage
section first and take it seriously.** It found more than the 109 quests did:
six of 34 child areas had no entry and four of those were in no register at
all, so `tools/coverage.md` reported the zone 100% complete with nothing empty
and `tools/check-gaps.py` passed. One of the four, The Scarlet Basilica, is a
real vanilla place with a named 1.12 occupant and now has an entry; the rest are
adjudicated and written down.

**The cause is worth knowing, because it is a shape rather than a typo.** The
subzone sweep binned 396 entry-less areas by category and one bin read "Wrath
death-knight content inside Eastern Plaguelands: 6". Only one such area is Wrath
content. The label absorbed four real places, the total stayed plausible, and
**nothing downstream can tell a mislabelled place from an absent one.** A first
guess that the two AreaTable products disagreed was tested by downloading both
and comparing: identical, 34 children each. **Test the explanation that gets you
off the hook before accepting it.**

So the gate: `tools/check-roster.py` exits 1 on a child area that is neither
entried nor named in `coverage.md`, `no-source.md`, `area-sweep.md` or
`area-gaps.tsv`. `check-gaps.py` already catches a gap whose row went stale.
**A gap never written down has nothing to go stale against, so cross-checking
hand-written files can never see it**; the missing input was the client's own
area list, which this probe already holds.

**The prose side came back clean, and that is a result too.** Five entries
gained a paragraph, nothing was deleted, and the directional claims that
produced run 2's deletion were checked by coordinate and all held. Three runs
in: twenty changes, seventeen additions, three deletions, and the deletion rate
falls as the zones improve rather than as the probe tires. Eastern Plaguelands
was the best-developed zone of the three before this run and still gave up
Stratholme's restless spirits, Pamela Redpath's whole situation, Lord Maxwell
Tyrosus and the locked Argent Hold, Smokey LaRue, and what Tirion Fordring
lives on.

**One trap for whoever writes the new entry a run like this produces.** The
first draft of The Scarlet Basilica cited Tyr's Hand Abbey from the wiki; the
Abbey has zero hits in 1.12 and the claim was deleted. A new entry is held to
the same standard as the old ones it was written beside.

Run on 2026-12-04 and 2026-12-05, on Darkshore, in two sittings because a
release interrupted it. **Check that the probe is looking at the right
continent before reading anything it prints.** It was not. The spawn tables hold
every map in one file and the filter was the literal `"0"`, the Eastern
Kingdoms, written into the source. Darkshore is map 1, so the probe loaded no
spawns whatever and printed sections 4 through 8 empty while exiting 0, which is
exactly what a zone with nobody in it looks like. Three runs had not caught it
because all three zones were on map 0. Passing `--box` by hand does not rescue
it, because the rows were dropped before the box was applied.

**The fix is a map derived from the AreaTable's own `ContinentID`, and the gate
is that an empty spawn load is now fatal: no continent is empty.** The old runs
lost nothing, and proving that is part of the fix, so re-run all three and check
the counts still match. **A filter that is right for every case you have tried
is the hardest kind of wrong to see.**

**Then stop trusting coordinates for placement.** Darkshore is an L-shaped
coastal strip with Felwood inland of its southern half, so the derived footprint
swallowed Jaedenar and Bloodvenom Post and no rectangle can separate them. Two
placements were wrong from coordinates alone before the rule changed: every
placement in the run came from what the quest text says or what the wiki states
outright, and none from a point falling inside a box. The probe says this about
itself in section 4. Believe it.

**The oracle order earns its keep when the third one is wrong.** The wiki's
infobox puts Anaya Dawnrunner at Bashal'Aran; her quest says Ameth'Aran twice
and her spawn sits among the Ameth'Aran tablets. The first two agreed, so the
wiki lost. It was right about three other things the same day, which is the
point of ranking them rather than choosing one.

**Watch for a new term breaking an entry you never opened.** Writing "Arch
Druid" made `Druid` a mid-sentence capitalised word for the first time, which
legitimised it as a proper noun everywhere and failed the validator on Moonglade
and the Deepwater Tavern. Prove and file those too, or reword; do not work
around them.

Nine entries gained a paragraph and nothing was deleted, the second clean-prose
zone running. The find of the run is in a Teldrassil quest rather than a
Darkshore one: the Circle of Ancients that meets at the Grove of the Ancients is
the body that approved growing Teldrassil. **Section 3, the quests sorted
elsewhere, has now produced the single best fact in two of four runs.**

Measured afterwards over all 47 zones that have an entry, because a bug that
hid half the world is worth costing. It hid nothing that was ever used: the four
runs to date were three Eastern Kingdoms zones and Darkshore, and the only
Kalimdor zones named earlier in the log come from the quest-text ranking, which
never read a spawn. What it cost was availability. **Check the footprint's width
before reading a roster off it.** Over 39 zones the median longest axis is 2,261
yards and no Eastern Kingdoms zone passes 3,534; Azshara's came out 10,275 by
6,421 and reported 1,667 creatures, because its quests send the player to Tanaris
and Winterspring. The probe now warns above 4,000 yards. It warns rather than
fails, because Tanaris spans 5,095 yards with 150 creatures in it and is simply
an empty desert: width and density mean something only together.

**Fix a gate's false positive rate as seriously as its misses.** Run over all 47
zones, the register gate stopped on nine and named 26 areas, of which 24 were dev
leftovers whose `UNUSED` the test missed because it looked only at the start of
the name. The client writes `Orgrimmar UNUSED`, `Elder RiseUNUSED` and
`TESTAzshara`. After the predicate was widened the gate stops on two zones and
names the two real ones, which is what run 3 had said was left. **A gate that
cries wolf on seven zones out of twenty-two teaches the next person to skip its
message**, and that costs more than the misses it was written to catch.

### P8. Can two entries answer for one string?

Now gated: `tools/validate.lua` fails on an alias colliding with another entry's
name. Keep the probe anyway and re-run it after any schema change, because the
gate only knows about the collision shape it was written for.

## Turning a lead into a finding

Every probe produces leads. A lead is not a finding, and this is where an audit
earns or loses its credibility.

- **Verify each lead against the oracle precedence before writing it down.**
  cmangos 1.12.1 first, then wago.tools, then the wiki. Never the other way
  round.
- **Suspect the probe before the data.** P1's first run here reported 64 names
  with no client area. One was a bad read of my own, about twenty were city
  districts, a category the test does not apply to, and several were instances.
  Had that list been reported as 64 findings it would have been worse than
  useless. If a probe is mostly noise, fix the probe.
- **Record what a lead turned out to be, including nothing.** A lead chased to a
  dead end and not written down gets chased again. The sweep kept a list of
  names with no wiki article for eleven runs for exactly this reason.
- **Prefer a gate to a fix.** Run 32 of the sweep found the alias collision at
  Dalaran, wrote it down, and left it, and it stayed live until a player hit it.
  Recording a structural problem is not the same as having a check for it. When
  a confirmed finding has a shape, spend the time on the check, break it
  deliberately, confirm the expected failure, and restore it.
- **Delete what cannot be supported.** Do not reword it into something vaguer
  and keep it. A softened sentence reads as though it has been checked.

## How to run it

One probe per run, as the sweep ran one batch per run, and for the same reason:
a run that tries to do everything finishes none of it and leaves no record of
where it got to.

Each run ends by appending to the log in `tools/era-sweep.md`, below the
SWEEP COMPLETE marker and under its own heading, with: which probe, what it
reported, how many leads survived verification, what each turned out to be, and
what is next. Work on dev. Never tag and never publish: releases are Martin's
call.

## Out of scope

This audit is about whether entries are true, not whether they read well.
`tools/lint-prose.py` owns the prose. Do not restyle an entry you are auditing;
a diff that mixes a correction with a rewrite cannot be reviewed.
