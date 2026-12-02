#!/usr/bin/env lua
-- ===========================================================================
-- tools/validate.lua
--
-- Loads the whole addon outside WoW against tools/mock_wow.lua, then:
--   1. checks every data file actually registered without error
--   2. runs data-quality rules over every lore entry
--   3. walks a list of real locations and asserts the right entry resolves
--   4. smoke-tests every slash command
--
-- Run:  lua tools/validate.lua            (from the repo root)
--       FTN_VERBOSE=1 lua tools/validate.lua      to see the addon's output
--       FTN_NO_TEMPLATES=1 lua tools/validate.lua to exercise UI fallbacks
--       FTN_NO_SETTINGS=1 lua tools/validate.lua  to exercise legacy options
-- ===========================================================================

local ADDON_NAME = "ForAllTheNerds"

-- Allow running from either the repo root or tools/.
local function exists(path)
	local fh = io.open(path, "r")
	if fh then fh:close() return true end
	return false
end

-- The addon files sit at the repository root, which is what the BigWigs
-- packager expects when it builds a release.
local root = ""
if not exists(ADDON_NAME .. ".toc") then
	if exists("../" .. ADDON_NAME .. ".toc") then
		root = "../"
	else
		io.stderr:write("cannot find " .. ADDON_NAME .. ".toc\n")
		os.exit(2)
	end
end

package.path = root .. "tools/?.lua;" .. package.path
local mock = require("mock_wow")
mock.install()

-- ---------------------------------------------------------------------------
-- Reporting
-- ---------------------------------------------------------------------------

local errors, warnings, notes = {}, {}, {}
local function fail(fmt, ...) errors[#errors + 1] = string.format(fmt, ...) end
local function warn(fmt, ...) warnings[#warnings + 1] = string.format(fmt, ...) end
local function note(fmt, ...) notes[#notes + 1] = string.format(fmt, ...) end

local out = mock.realPrint
local function section(title)
	out("")
	out("== " .. title .. " " .. string.rep("=", math.max(0, 62 - #title)))
end

-- ---------------------------------------------------------------------------
-- 1. Load the addon in TOC order
-- ---------------------------------------------------------------------------

section("Loading")

local tocPath = root .. ADDON_NAME .. ".toc"
local files, interfaceLine, savedVars = {}, nil, nil
local tocVersion, curseID, website = nil, nil, nil

for rawLine in io.lines(tocPath) do
	local line = rawLine:gsub("\r", ""):gsub("^%s+", ""):gsub("%s+$", "")
	if line:match("^##%s*Interface:") then
		interfaceLine = line:match("^##%s*Interface:%s*(.+)$")
	elseif line:match("^##%s*SavedVariables:") then
		savedVars = line:match("^##%s*SavedVariables:%s*(.+)$")
	elseif line:match("^##%s*Version:") then
		tocVersion = line:match("^##%s*Version:%s*(.+)$")
	elseif line:match("^##%s*X%-Curse%-Project%-ID:") then
		curseID = line:match("^##%s*X%-Curse%-Project%-ID:%s*(.+)$")
	elseif line:match("^##%s*X%-Website:") then
		website = line:match("^##%s*X%-Website:%s*(.+)$")
	elseif line ~= "" and not line:match("^#") then
		files[#files + 1] = line
	end
end

out(string.format("TOC lists %d files, Interface: %s", #files, tostring(interfaceLine)))

-- Forever's interface version. 16001 must be present or the addon loads
-- flagged out-of-date on the client it is written for.
if not (interfaceLine and interfaceLine:find("16001", 1, true)) then
	fail("TOC Interface line does not include 16001 (WoW: Forever): %s", tostring(interfaceLine))
end
if not savedVars or not savedVars:find("ForAllTheNerdsDB", 1, true) then
	fail("TOC does not declare SavedVariables: ForAllTheNerdsDB")
end

-- Publishing fields. These only matter when a release is built, and that is
-- exactly when nobody is looking at them, so a placeholder left in here would
-- ship. The project id is what tells the packager where to upload; without it
-- the build succeeds and quietly uploads nowhere.
if curseID then
	if not curseID:match("^%d+$") then
		fail("TOC X-Curse-Project-ID is %q; the packager wants the bare number", curseID)
	elseif curseID:match("^0+$") then
		fail("TOC X-Curse-Project-ID is still the %s placeholder", curseID)
	else
		out("CurseForge project id: " .. curseID)
	end
else
	warn("TOC has no X-Curse-Project-ID, so a tagged build will not reach CurseForge")
end

if website and not website:match("^https://[%w%.%-]+/[%w%.%-_/]+") then
	fail("TOC X-Website is %q, which is a placeholder rather than a page", website)
end

if tocVersion then out("TOC version: " .. tocVersion) end

local ns = {}
local loaded = 0

for i = 1, #files do
	local rel = files[i]:gsub("\\", "/")
	local path = root .. rel
	if not exists(path) then
		fail("TOC lists a file that does not exist: %s", rel)
	else
		local chunk, loadErr = loadfile(path)
		if not chunk then
			fail("%s failed to parse: %s", rel, tostring(loadErr))
		else
			local ok, runErr = pcall(chunk, ADDON_NAME, ns)
			if not ok then
				fail("%s failed to run: %s", rel, tostring(runErr))
			else
				loaded = loaded + 1
			end
		end
	end
end

out(string.format("Loaded %d/%d files", loaded, #files))

if #errors > 0 then
	section("Load errors")
	for i = 1, #errors do out("  FAIL  " .. errors[i]) end
	os.exit(1)
end

-- ---------------------------------------------------------------------------
-- 2. Boot: ADDON_LOADED then PLAYER_LOGIN
-- ---------------------------------------------------------------------------

section("Boot")

_G.ForAllTheNerdsDB = {}
local firedA = mock.fire("ADDON_LOADED", ADDON_NAME)
if not ns.db then
	fail("ns.db was not created by ADDON_LOADED (%d handlers fired)", firedA)
	section("Errors")
	for i = 1, #errors do out("  FAIL  " .. errors[i]) end
	os.exit(1)
end

local firedL = mock.fire("PLAYER_LOGIN")
mock.advance(3)

out(string.format("ADDON_LOADED -> %d handlers, PLAYER_LOGIN -> %d handlers", firedA, firedL))
out(string.format("Detected flavour: %s", tostring(ns.flavour)))
-- What flavour SHOULD we have detected, given how the mock was configured?
local expectFlavour = "forever"
local pid = tonumber(os.getenv("FTN_PROJECT_ID") or "") or 18
local toc = tonumber(os.getenv("FTN_TOC") or "") or 16001
if pid == 2 then
	expectFlavour = "classic"
elseif pid == 1 then
	expectFlavour = (toc >= 16000 and toc < 17000) and "forever" or "retail"
elseif pid ~= 18 then
	expectFlavour = "unknown"
end
if ns.flavour ~= expectFlavour then
	fail("flavour detected as %s, expected %s for PROJECT_ID %d / interface %d",
		tostring(ns.flavour), expectFlavour, pid, toc)
else
	out(string.format("  (correct for PROJECT_ID %d / interface %d)", pid, toc))
end

if not ns.ready then fail("ns.ready was never set; OnReady callbacks did not run") end
if not ns.Index or ns.Index.total == 0 then fail("the lore index is empty") end

out(string.format("Index: %d entries total (%d zones, %d locales, %d instances)",
	ns.Index.total, ns.Index.zones, ns.Index.subs, ns.Index.instances))

for _, cap in ipairs({ "timer", "map", "settings", "secrets", "backdrop" }) do
	out(string.format("  capability %-10s %s", cap, tostring(ns.has[cap])))
end

-- ---------------------------------------------------------------------------
-- 3. Data quality
-- ---------------------------------------------------------------------------

section("Data quality")

local HOOK_MAX = 120     -- the toast is one line; longer than this wraps badly
local PARA_MIN = 60      -- a paragraph shorter than this is a stub
local PARA_MAX = 900
local LORE_MAX_PARAS = 5

local seenNames = {}
local counts = { zone = 0, sub = 0, instance = 0 }
local foreverCount, spoilerCount = 0, 0
local hookTotal, paraTotal = 0, 0

ns.EachEntry(function(e)
	counts[e.kind] = (counts[e.kind] or 0) + 1

	-- name / key
	if not e.key then fail("%s has no key", tostring(e.name)) end
	local nameKey = (e.kind or "?") .. "|" .. tostring(e.key) .. "|" .. tostring(e.parent or "")
	if seenNames[nameKey] then
		fail("duplicate entry: %s (%s) registered twice with the same parent", e.name, e.kind)
	end
	seenNames[nameKey] = true

	-- hook
	if #e.hook > HOOK_MAX then
		warn("hook is %d chars (max %d) for %s: %s", #e.hook, HOOK_MAX, e.name, e.hook:sub(1, 50) .. "...")
	end
	if e.hook:sub(-1) == "." or e.hook:sub(-1) == "!" or e.hook:sub(-1) == "?" then
		-- fine, just noting style consistency
	end
	hookTotal = hookTotal + #e.hook

	-- lore
	if #e.lore > LORE_MAX_PARAS then
		warn("%s has %d lore paragraphs (max %d)", e.name, #e.lore, LORE_MAX_PARAS)
	end
	for i = 1, #e.lore do
		local p = e.lore[i]
		paraTotal = paraTotal + #p
		if #p < PARA_MIN then
			warn("%s lore[%d] is only %d chars: %q", e.name, i, #p, p)
		end
		if #p > PARA_MAX then
			warn("%s lore[%d] is %d chars (max %d), consider splitting", e.name, i, #p, PARA_MAX)
		end
	end

	-- structural
	if e.kind == "zone" and not e.continent then
		warn("zone %s has no continent", e.name)
	end
	if e.kind == "sub" then
		local pk = ns.U.Key(e.parent)
		if not (pk and (ns.Zones[pk] or ns.Instances[pk])) then
			warn("%s has parent %q which is not a registered zone", e.name, tostring(e.parent))
		end
	end
	if e.readMore then
		for i = 1, #e.readMore do
			if type(e.readMore[i]) ~= "string" then
				fail("%s readMore[%d] is not a string", e.name, i)
			end
		end
	end
	if e.didYouKnow and #e.didYouKnow > 500 then
		warn("%s didYouKnow is %d chars", e.name, #e.didYouKnow)
	end

	-- the spoiler contract: everything from Forever must be gated
	if e.era == "forever" then
		foreverCount = foreverCount + 1
		if not e.spoiler then
			fail("%s is era 'forever' but spoiler is not true, so it would show by default", e.name)
		end
	end
	if e.spoiler then spoilerCount = spoilerCount + 1 end
end)

local total = ns.Index.total
out(string.format("Checked %d entries: %d zones, %d locales, %d instances",
	total, counts.zone or 0, counts.sub or 0, counts.instance or 0))
out(string.format("Average hook %d chars, average lore paragraph %d chars",
	math.floor(hookTotal / math.max(total, 1)),
	math.floor(paraTotal / math.max(total, 1))))
out(string.format("Forever entries: %d (all spoiler-gated: %s)",
	foreverCount, foreverCount == spoilerCount and "yes" or "NO"))

-- Spoiler gating must actually hide them while the option is off.
ns.db.showForeverContent = false
local leaked = 0
ns.EachEntry(function(e)
	if e.spoiler and ns.IsVisible(e) then leaked = leaked + 1 end
end)
if leaked > 0 then fail("%d spoiler entries are visible with showForeverContent off", leaked) end

ns.db.showForeverContent = true
local gatedVisible = 0
ns.EachEntry(function(e) if e.spoiler and ns.IsVisible(e) then gatedVisible = gatedVisible + 1 end end)
if gatedVisible ~= spoilerCount then
	fail("only %d/%d spoiler entries become visible when opted in", gatedVisible, spoilerCount)
end
ns.db.showForeverContent = false
out("Spoiler gating: hides " .. spoilerCount .. " entries off, reveals them on")

-- ---------------------------------------------------------------------------
-- 3b. Prose style
--
-- These are the phrasings this database was deliberately edited to get rid of.
-- Keeping the check in the validator means a later batch of entries, written by
-- hand or generated, cannot quietly reintroduce them. BANNED patterns fail the
-- build; RATE patterns are allowed up to a budget per 10,000 words, because a
-- couple of uses is voice and twenty is a tic.
-- ---------------------------------------------------------------------------

-- Two entries for one place, an article apart
--
-- Separate from the alias check below, and found the same way: by asking what
-- the client calls a place rather than what we call it. Audit probe P1 turned
-- up six pairs where we carried two entries for one piece of ground, one named
-- the way the client names it and one not. The Oracle Glade against Oracle
-- Glade, The Mor'shan Rampart against Mor'shan Rampart, Dream Bough against
-- The Dream Bough, and so on. U.Key lowercases and tidies whitespace and quote
-- characters and nothing else, so to the resolver those are unrelated strings
-- and both entries sat in the build for months.
--
-- The test is a harder normalisation than U.Key: drop a leading article and
-- every non-alphanumeric character. Two entries under the same parent that
-- collide on THAT are the same place written up twice.
--
-- Deliberately narrow. Crusader Outpost and Crusader's Outpost are two real
-- Scarlet towers at opposite ends of Tirisfal, and this check must not fire on
-- them, which is why an apostrophe-s is not stripped. The wider shape, a name
-- the client has no area for at all, is tools/check-names.py, which needs a
-- download and cannot live in CI.
do
	local function hardKey(s)
		s = string.lower(s or "")
		s = string.gsub(s, "^the ", "")
		s = string.gsub(s, "[^%w]", "")
		return s
	end
	local byPlace = {}
	ns.EachEntry(function(e)
		local k = hardKey(e.name) .. "|" .. hardKey(e.parent or "")
		byPlace[k] = byPlace[k] or {}
		table.insert(byPlace[k], e.name)
	end)
	local dupes = 0
	for _, k in ipairs(ns.U.Keys(byPlace, true)) do
		local names = byPlace[k]
		if #names > 1 then
			-- Same name AND same parent is already a failure above; this is for
			-- the ones that differ only by an article or by punctuation.
			local distinct = {}
			for i = 1, #names do distinct[names[i]] = true end
			local n = 0
			for _ in pairs(distinct) do n = n + 1 end
			if n > 1 then
				dupes = dupes + 1
				local list = {}
				for name in pairs(distinct) do list[#list + 1] = string.format("%q", name) end
				table.sort(list)
				fail("two entries for one place, an article or a punctuation mark apart: %s",
					table.concat(list, " and "))
			end
		end
	end
	if dupes == 0 then
		out("no two entries differ only by a leading article")
	end
end

-- Two entries claiming one name
--
-- Duplicate entry NAMES are legitimate and the corpus has several: the client
-- really does have two areas called South Gate Pass, one per side of the pass.
-- An ALIAS colliding with another entry's name is not legitimate. The resolver
-- then answers from whichever file loaded first rather than from intent, and
-- the player standing in the place gets the write-up for somewhere else.
--
-- Run 32 of the era sweep found this shape at Dalaran and recorded it rather
-- than fixing it, and it stayed live until a player reported the entry that
-- came out on top. Two more were found with it: Hillsbrad claimed Hillsbrad
-- Fields, which is a separate area in the client's own AreaTable, and the
-- City of Dalaran claimed Dalaran, which is the ground outside it.
--
-- An alias that matches its own entry's name is exempt. That is how an entry
-- tolerates a missing apostrophe, as Champions' Hall does.
do
	local claims = {}
	ns.EachEntry(function(e)
		local nameKey = ns.U.Key(e.name)
		if nameKey then
			claims[nameKey] = claims[nameKey] or {}
			table.insert(claims[nameKey], { entry = e.name, how = "its name" })
		end
		for i = 1, #(e.aliases or {}) do
			local aliasKey = ns.U.Key(e.aliases[i])
			-- An entry is allowed to alias a spelling of itself.
			if aliasKey and aliasKey ~= nameKey then
				claims[aliasKey] = claims[aliasKey] or {}
				table.insert(claims[aliasKey], { entry = e.name, how = string.format("the alias %q", e.aliases[i]) })
			end
		end
	end)

	local clashes = 0
	for _, key in ipairs(ns.U.Keys(claims, true)) do
		local who = claims[key]
		if #who > 1 then
			-- Only an alias makes this a clash; two entries sharing a real name
			-- are two real places.
			local hasAlias = false
			for i = 1, #who do
				if who[i].how ~= "its name" then hasAlias = true end
			end
			if hasAlias then
				clashes = clashes + 1
				local parts = {}
				for i = 1, #who do
					parts[#parts + 1] = string.format("%s by %s", who[i].entry, who[i].how)
				end
				fail("%q is claimed by %d entries, so the resolver picks by file order: %s",
					key, #who, table.concat(parts, ", "))
			end
		end
	end
	if clashes == 0 then
		out("no alias collides with another entry's name")
	end
end

-- A subzone entry duplicating a zone entry
--
-- Data/Index.lua drops these at load, and its comment names Thunder Bluff and
-- Darnassus as the cases it was written for. The drop is a runtime safety net
-- and it works, so this was never visible to a player. What it hid is a second
-- write-up of the same place that nothing can reach: the Darnassus copy under
-- Teldrassil had drifted into a different account of the city, and because it
-- was unreachable nothing was ever going to contradict it.
--
-- So the net stays and this insists it has nothing to do. P6 found two such
-- copies on 2026-11-29 and both are gone.
--
-- Checking the live index instead of this counter does not work: by the time a
-- gate can walk ns.Subzones the copy has already been dropped, which is how
-- the first version of this check came to pass while a copy was sitting in
-- Data/Kalimdor.lua. Breaking a new check is the only way to learn that.
do
	local dropped = ns.Index and ns.Index.droppedSubzoneCopies
	if dropped == nil then
		fail("Data/Index.lua did not record droppedSubzoneCopies, so this check is blind")
	elseif dropped > 0 then
		local subject = dropped == 1 and "1 subzone entry duplicates a zone entry's name and was"
			or string.format("%d subzone entries duplicate a zone entry's name and were", dropped)
		fail("%s dropped at load; remove the duplicate from the data files, "
			.. "folding in anything the zone entry lacks first", subject)
	else
		out("no subzone entry duplicates a zone entry's name")
	end
end

section("Prose style")

-- Lua patterns, not regexes: no alternation, so each phrasing is listed.
local BANNED = {
	{ "fair summary",            "the 'is a fair summary/indicator/...' verdict clause" },
	{ "fair indicator",          "same family" },
	{ "fair comment",            "same family" },
	{ "fair measure",            "same family" },
	{ "fair picture",            "same family" },
	{ "fair illustration",       "same family" },
	{ "which is the point",      "'...,  which is the point'" },
	{ "that is the point",       "'...,  that is the point'" },
	{ "in miniature",            "'X is Y in miniature'" },
	{ "which tells you",         "'which tells you how/what...'" },
	{ "not a coincidence",       "'which is not a coincidence'" },
	{ "not accidental",          "same" },
	{ "not incidental",          "same" },
	{ "nobody is winning",       "'a fight nobody is winning'" },
	{ "most literal sense",      "'in the most literal sense'" },
	{ "fullest sense",           "'in the fullest sense'" },
	{ "by a wide margin",        "'by a wide margin'" },
	{ "grim reminder",           "'a grim reminder'" },
	{ "testament to",            "'a testament to'" },
	{ "speaks to",               "'speaks to'" },
	{ "hallmark",                "'hallmark of'" },
	{ "tapestry",                "'rich tapestry'" },
	{ "nestled",                 "'nestled in'" },
	{ "veritable",               "'a veritable'" },
	{ "myriad",                  "'myriad'" },
	{ "\226\128\148",            "em dash (use a comma, colon or full stop)" },
}

-- { pattern, label, max per 10k words }
local RATE = {
	{ ",%s+and it is",     "', and it is'",                 4 },
	{ ",%s+and it was",    "', and it was'",                4 },
	{ ",%s+and they are",  "', and they are'",              4 },
	{ ",%s+and they were", "', and they were'",             4 },
	{ ",%s+which",         "', which' clause",             12 },
	{ ",%s+so%s",          "', so' clause",                 8 },
	{ "simply",            "'simply'",                      6 },
	{ "genuine",           "'genuine' / 'genuinely'",       3 },
	{ "entirely",          "'entirely'",                    3 },
	{ "effectively",       "'effectively'",                 3 },
	{ "considerably",      "'considerably'",                3 },
	{ "largely",           "'largely'",                     3 },
	{ "a great deal",      "'a great deal'",                3 },
	{ "a reminder",        "'a reminder'",                  3 },
	{ "the usual",         "'the usual X'",                 3 },
}

-- Gather the prose: hooks, lore paragraphs and curiosities only. Reading the
-- entries rather than the files means code comments cannot pollute the counts.
local proseParts = {}
ns.EachEntry(function(e)
	proseParts[#proseParts + 1] = e.hook
	for i = 1, #e.lore do proseParts[#proseParts + 1] = e.lore[i] end
	if e.didYouKnow then proseParts[#proseParts + 1] = e.didYouKnow end
end)
local prose = table.concat(proseParts, " ")

local words = 0
for _ in string.gmatch(prose, "%S+") do words = words + 1 end
local per10k = words / 10000

local function countPattern(p)
	local n = 0
	for _ in string.gmatch(prose, p) do n = n + 1 end
	return n
end

local lower = string.lower(prose)
local bannedHits = 0
for i = 1, #BANNED do
	local phrase, why = BANNED[i][1], BANNED[i][2]
	local n = 0
	for _ in string.gmatch(lower, phrase) do n = n + 1 end
	if n > 0 then
		bannedHits = bannedHits + n
		fail("banned phrasing %q appears %d time(s): %s", phrase, n, why)
	end
end

out(string.format("%d words of prose checked against %d banned phrasings (%d hits)",
	words, #BANNED, bannedHits))

local overBudget = 0
for i = 1, #RATE do
	local p, label, budget = RATE[i][1], RATE[i][2], RATE[i][3]
	local n = countPattern(p)
	local rate = n / per10k
	if rate > budget then
		overBudget = overBudget + 1
		warn("%s used %d times (%.1f per 10k words, budget %d) -- becoming a tic",
			label, n, rate, budget)
	end
end
out(string.format("%d rate-limited phrasings checked, %d over budget", #RATE, overBudget))

-- A run of three or more sentences in one paragraph all opening "The " is the
-- rhythm that makes generated prose recognisable. Catch it per paragraph.
local runOffenders = 0
ns.EachEntry(function(e)
	for i = 1, #e.lore do
		local run, worst = 0, 0
		for sentence in string.gmatch(e.lore[i], "[^%.!?]+[%.!?]") do
			local trimmed = string.gsub(sentence, "^%s+", "")
			if string.sub(trimmed, 1, 4) == "The " then
				run = run + 1
				if run > worst then worst = run end
			else
				run = 0
			end
		end
		if worst >= 3 then
			runOffenders = runOffenders + 1
			warn("%s lore[%d] has %d consecutive sentences opening 'The '", e.name, i, worst)
		end
	end
end)
out(string.format("sentence-opening runs: %d paragraphs with 3+ consecutive 'The '", runOffenders))

-- ---------------------------------------------------------------------------
-- 3c. Era scope
--
-- This addon covers patch 1.12 and earlier, plus Forever's own content, and
-- nothing in between or after. The failure this check exists for is a real one:
-- the Southern Barrens and Gold Road entries both described the Great Divide,
-- a lava chasm the Cataclysm opened years after the period covered here. It got
-- in because the entries were written from a retail wiki page, where every
-- expansion's version of a place sits on one page under separate headings, and
-- nothing in the build caught it.
--
-- This was a blacklist of terms somebody had thought of, and a blacklist can
-- only fail on what is already known to be wrong. That is why Auberdine kept a
-- boat on "the Azuremyst route" through several releases: nothing in the list
-- said Azuremyst. It is now a whitelist, tools/era-terms.tsv, with a row for
-- every proper noun the prose uses, each carrying a verdict and the evidence
-- for it. A proper noun the ledger does not carry fails the build, so anything
-- new is rejected until somebody files it.
--
-- Entry names and readMore are exempt, and only hook, lore and didYouKnow are
-- read. An entry may legitimately be called the Southern Barrens, because the
-- 1.12 client has an area by that name; it may not tell the player about the
-- chasm that is not there yet. readMore is exempt because the right article to
-- link is sometimes titled for the later state of a place.
-- ---------------------------------------------------------------------------

section("Era scope")

-- The ledger: term, verdict, evidence, source, match. Verdicts are vanilla,
-- forever, history (real before WoW, absent from the game's own text and still
-- in scope), fragment (capitalised without being a name) and out-of-era.
--
-- Terms taken out of the prose are matched case sensitively, which is what
-- separates a proper noun from the same words as ordinary English: "the
-- northern Barrens" is a direction and passes, "the Northern Barrens" is a
-- zone the Cataclysm made and does not. The `match` column exists for the
-- out-of-era rows alone, where a lower-cased mention is usually just as wrong:
-- "ci" scans the prose for the term in any case, and "cs" is for the two whose
-- lower-cased form is ordinary English.
local LEDGER, OOE_CI, ledgerRows = {}, {}, 0
local SOURCES = {}
do
	local path = root .. "tools/era-terms.tsv"
	local fh = io.open(path, "r")
	if not fh then
		fail("cannot open %s, which the era check reads", path)
	else
		local lineNo = 0
		for line in fh:lines() do
			lineNo = lineNo + 1
			if lineNo > 1 and line ~= "" then
				local col = {}
				for field in (line .. "\t"):gmatch("([^\t]*)\t") do col[#col + 1] = field end
				local term, verdict = col[1] or "", col[2] or ""
				local evidence, match = col[3] or "", col[5] or "cs"
				local source = col[4] or ""
				if term == "" or verdict == "" then
					fail("tools/era-terms.tsv line %d has no term or no verdict", lineNo)
				elseif LEDGER[term] then
					fail("tools/era-terms.tsv carries %q twice", term)
				else
					ledgerRows = ledgerRows + 1
					LEDGER[term] = { verdict = verdict, evidence = evidence }
					SOURCES[#SOURCES + 1] = { term = term, verdict = verdict,
						source = source, lineNo = lineNo }
					if verdict == "out-of-era" and match == "ci" then
						OOE_CI[#OOE_CI + 1] = { term = term, evidence = evidence }
					end
				end
			end
		end
		fh:close()
	end
end

-- Every row has to name an oracle
--
-- P4 asks what a claim's only source is, and the honest answer for a term is
-- whatever the ledger's fourth column says. Nothing read that column until
-- 2026-12-02, so it was the one record in the project that recorded where
-- evidence came from and was itself unchecked. Six rows had drifted to a
-- shorter spelling by then, all six really citing cmangos.
--
-- The vocabulary is deliberately short. An oracle prefix means a source
-- outside this project: the 1.12.1 dump, a client AreaTable, Forever, or the
-- wiki. Two prefixes point inward and are restricted to the verdicts where
-- pointing inward is the right answer. "our prose" and "prose grammar" belong
-- only to `fragment`, where the claim really is about our own writing: that
-- "Tuesday" or "Water" was capitalised at the start of a sentence and is not a
-- name. "tools/" belongs only to `out-of-era`, where the row records a ban and
-- the evidence column carries the expansion that justifies it.
do
	local ORACLE = {
		"cmangos 1.12.1", "wow_classic_era", "wowf", "Forever",
		"warcraft.wiki.gg", "https://warcraft.wiki.gg/",
	}
	local INWARD = {
		["our prose"] = "fragment", ["prose grammar"] = "fragment",
		["tools/"] = "out-of-era",
	}
	local function startsWith(s, prefix)
		return s:sub(1, #prefix) == prefix
	end

	local offenders = 0
	for i = 1, #SOURCES do
		local row = SOURCES[i]
		local src = row.source
		if src == "" then
			offenders = offenders + 1
			fail("tools/era-terms.tsv line %d, %q, names no source", row.lineNo, row.term)
		else
			local inwardFor = nil
			for prefix, verdict in pairs(INWARD) do
				if startsWith(src, prefix) then inwardFor = verdict end
			end
			if inwardFor then
				if row.verdict ~= inwardFor then
					offenders = offenders + 1
					fail("tools/era-terms.tsv line %d, %q, cites this project (%q) on a %s row; "
						.. "only %s may do that", row.lineNo, row.term, src, row.verdict, inwardFor)
				end
			else
				local ok = false
				for j = 1, #ORACLE do
					if startsWith(src, ORACLE[j]) then ok = true end
				end
				if not ok then
					offenders = offenders + 1
					fail("tools/era-terms.tsv line %d, %q, names %q, which is not an oracle this "
						.. "project recognises", row.lineNo, row.term, src)
				end
			end
		end
	end
	if offenders == 0 then
		-- out is mock.realPrint, a plain print and not a formatter.
		out(string.format("all %d ledger rows name a source this project recognises", #SOURCES))
	end
end

-- Taking the proper nouns out of a paragraph.
--
-- A term is a run of capitalised words joined by single spaces, and it may
-- cross "of" or "of the" so that the Valley of Heroes stays one term. Any
-- punctuation between two words ends the run, which is what stops a
-- comma-separated list of names becoming one long term. A leading article is
-- dropped and so is a trailing possessive.
--
-- A word is only evidence of a name if it is capitalised somewhere other than
-- the start of a sentence. "Nobody knows who put them there" opens with a
-- capital and names nothing, so a word that is never capitalised mid-sentence
-- anywhere in the addon, and is seen lower-cased somewhere, is thrown out.
local ALWAYS_CAPS = { ["I"] = true, ["I'm"] = true, ["I'll"] = true, ["I've"] = true }
local ARTICLES = { ["the"] = true, ["a"] = true, ["an"] = true }
local CONNECTORS = { ["of"] = true, ["the"] = true }

local function tokenize(text)
	local toks = {}
	local pos, lastEnd, initial = 1, 1, true
	while true do
		local s, e = string.find(text, "[A-Za-z][A-Za-z']*", pos)
		if not s then break end
		toks[#toks + 1] = {
			word = string.sub(text, s, e),
			initial = initial,
			gap = string.sub(text, lastEnd, s - 1),
		}
		initial = false
		lastEnd = e + 1
		pos = e + 1
		local nxt = string.find(text, "[A-Za-z]", pos)
		local between = nxt and string.sub(text, pos, nxt - 1) or string.sub(text, pos)
		if string.find(between, "[%.!%?:]") then initial = true end
	end
	return toks
end

local function isCap(w)
	return not ALWAYS_CAPS[w] and string.match(w, "^%u") ~= nil
end

local function stripPossessive(w)
	return (string.gsub(w, "'s?$", ""))
end

local function cleanTerm(parts)
	local first = 1
	while parts[first] and ARTICLES[string.lower(parts[first])] do first = first + 1 end
	local kept = {}
	for i = first, #parts do kept[#kept + 1] = parts[i] end
	if #kept == 0 then return nil end
	kept[#kept] = stripPossessive(kept[#kept])
	while #kept > 0 do
		local last = string.lower(kept[#kept])
		if CONNECTORS[last] or ARTICLES[last] then table.remove(kept) else break end
	end
	if #kept == 0 then return nil end
	return table.concat(kept, " ")
end

local function phrases(text)
	local toks = tokenize(text)
	local found = {}
	local i = 1
	while i <= #toks do
		if not isCap(toks[i].word) then
			i = i + 1
		else
			local parts = { toks[i].word }
			local startsSentence = toks[i].initial
			local j = i + 1
			while j <= #toks do
				local t = toks[j]
				if t.gap ~= " " then break end
				if isCap(t.word) then
					parts[#parts + 1] = t.word
					j = j + 1
				elseif string.lower(t.word) == "of" then
					-- "of X" or "of the X". Only a run starting with "of" may
					-- join: a bare "the" would weld two separate names together.
					local run, k = { t.word }, j + 1
					while toks[k] and toks[k].gap == " "
						and CONNECTORS[string.lower(toks[k].word)] do
						run[#run + 1] = toks[k].word
						k = k + 1
					end
					if toks[k] and toks[k].gap == " " and isCap(toks[k].word) then
						for m = 1, #run do parts[#parts + 1] = string.lower(run[m]) end
						parts[#parts + 1] = toks[k].word
						j = k + 1
					else
						break
					end
				else
					break
				end
			end
			found[#found + 1] = { parts = parts, startsSentence = startsSentence }
			i = j
		end
	end
	return found
end

local function proseOf(e)
	local parts = { e.hook }
	for i = 1, #e.lore do parts[#parts + 1] = e.lore[i] end
	if e.didYouKnow then parts[#parts + 1] = e.didYouKnow end
	return table.concat(parts, " ")
end

-- First pass: which words are ever lower-cased, and which are capitalised away
-- from the start of a sentence.
--
-- This reads the 991 entries ns.EachEntry yields here. Loading the addon
-- outside the validator yields 993: Forever's own versions of Darnassus and
-- Thunder Bluff are reachable there and are not here. Every count in this file
-- says 991, the index's own included, so the two have never been read by any
-- check. Forcing showForeverContent on does not bring them back, so the cause
-- is at load time and is still open. Both are Forever entries, judged against
-- Forever's sources, which is why it has gone unnoticed.
local lowerSeen, capMid, corpus = {}, {}, {}
ns.EachEntry(function(e)
	local text = proseOf(e)
	corpus[#corpus + 1] = { name = e.name, text = text }
	local toks = tokenize(text)
	for i = 1, #toks do
		local w = toks[i].word
		if string.match(w, "^%l") then
			lowerSeen[string.lower(w)] = true
		elseif not toks[i].initial then
			capMid[string.lower(w)] = true
		end
	end
end)

local function ordinary(w)
	local bare = string.lower(stripPossessive(w))
	return lowerSeen[bare] and not capMid[bare]
end

-- Second pass: every term in every entry, against the ledger.
local eraChecked, eraTerms, unknownHits, outOfEraHits = 0, 0, 0, 0
local reported = {}

local function report(name, term, fmt, ...)
	local key = name .. "|" .. term
	if reported[key] then return false end
	reported[key] = true
	fail(fmt, ...)
	return true
end

for c = 1, #corpus do
	local name, text = corpus[c].name, corpus[c].text
	eraChecked = eraChecked + 1
	local found = phrases(text)
	for p = 1, #found do
		local parts = found[p].parts
		if found[p].startsSentence then
			while parts[1] and ordinary(parts[1]) do table.remove(parts, 1) end
		end
		local term = cleanTerm(parts)
		if term and #term >= 3
			and not (not string.find(term, " ", 1, true) and ordinary(term)) then
			eraTerms = eraTerms + 1
			local row = LEDGER[term]
			if not row then
				if report(name, term,
					"%s uses %q, which tools/era-terms.tsv does not carry. Prove it from a "
					.. "1.12 source and add a row, or take it out of the prose",
					name, term) then
					unknownHits = unknownHits + 1
				end
			elseif row.verdict == "out-of-era" then
				if report(name, term, "%s mentions %q: %s", name, term, row.evidence) then
					outOfEraHits = outOfEraHits + 1
				end
			end
		end
	end
	-- The lower-cased reach the old blacklist had. A term written in lower case
	-- is not picked up as a proper noun above, and for most of these a
	-- lower-cased mention is just as wrong.
	local lower = string.lower(text)
	for q = 1, #OOE_CI do
		if string.find(lower, string.lower(OOE_CI[q].term), 1, true) then
			if report(name, OOE_CI[q].term, "%s mentions %q: %s",
				name, OOE_CI[q].term, OOE_CI[q].evidence) then
				outOfEraHits = outOfEraHits + 1
			end
		end
	end
end

out(string.format("%d entries read, %d proper nouns matched against %d ledger rows",
	eraChecked, eraTerms, ledgerRows))
out(string.format("%d unproven, %d out of era", unknownHits, outOfEraHits))

-- ---------------------------------------------------------------------------
-- 4. Location resolution
-- ---------------------------------------------------------------------------

section("Location resolution")

-- { zone, subzone, expected entry name, options }
local cases = {
	{ "Elwynn Forest",      "Goldshire",            "Goldshire" },
	{ "Elwynn Forest",      "Northshire Abbey",     "Northshire Abbey" },
	{ "Elwynn Forest",      "",                     "Elwynn Forest" },
	{ "Elwynn Forest",      "Some Unwritten Copse", "Elwynn Forest" },
	{ "Westfall",           "Sentinel Hill",        "Sentinel Hill" },
	{ "Dun Morogh",         "Kharanos",             "Kharanos" },
	{ "Tirisfal Glades",    "Brill",                "Brill" },
	{ "The Barrens",        "The Crossroads",       "The Crossroads" },
	{ "Durotar",            "Razor Hill",           "Razor Hill" },
	{ "Mulgore",            "Bloodhoof Village",    "Bloodhoof Village" },
	{ "Teldrassil",         "Dolanaar",             "Dolanaar" },
	{ "Ashenvale",          "Astranaar",            "Astranaar" },
	{ "Stormwind City",     "Trade District",       "Trade District" },
	{ "Ironforge",          "The Great Forge",      "The Great Forge" },
	{ "Orgrimmar",          "Valley of Strength",   "Valley of Strength" },
	{ "Thunder Bluff",      "Elder Rise",           "Elder Rise" },
	{ "Thunder Bluff",      "",                     "Thunder Bluff" },
	{ "Darnassus",          "Temple of the Moon",   "Temple of the Moon" },
	{ "Undercity",          "The Apothecarium",     "The Apothecarium" },
	{ "Silithus",           "Cenarion Hold",        "Cenarion Hold" },
	{ "Un'Goro Crater",     "Marshal's Refuge",     "Marshal's Refuge" },
	{ "Deadwind Pass",      "Karazhan",             "Karazhan" },
	{ "Burning Steppes",    "Blackrock Mountain",   "Blackrock Mountain" },
	{ "Feralas",            "Dire Maul",            "Dire Maul" },
	{ "Moonglade",          "Nighthaven",           "Nighthaven" },
}

local passed, failed = 0, 0
for i = 1, #cases do
	local zone, sub, expect = cases[i][1], cases[i][2], cases[i][3]
	mock.moveTo({ zone = zone, realzone = zone, subzone = sub, minimap = sub })
	local got = ns.Detect.entry and ns.Detect.entry.name or "(nothing)"
	if got == expect then
		passed = passed + 1
	else
		failed = failed + 1
		fail("at %s / %q expected %q but resolved %q", zone, sub, expect, got)
	end
end

-- Instances resolve from the instance name, not the parent zone.
local instanceCases = {
	{ "The Deadmines",   "The Deadmines" },
	{ "Shadowfang Keep", "Shadowfang Keep" },
	{ "Wailing Caverns", "Wailing Caverns" },
	{ "Molten Core",     "Molten Core" },
	{ "Naxxramas",       "Naxxramas" },
	{ "Scholomance",     "Scholomance" },
	{ "The Stockade",    "The Stockade" },
	{ "Ragefire Chasm",  "Ragefire Chasm" },
	{ "Blackwing Lair",  "Blackwing Lair" },
	{ "Alterac Valley",  "Alterac Valley" },
}
for i = 1, #instanceCases do
	local name, expect = instanceCases[i][1], instanceCases[i][2]
	mock.moveTo({
		zone = name, realzone = name, subzone = "",
		inInstance = true, instanceType = "party", instanceName = name,
	})
	local got = ns.Detect.entry and ns.Detect.entry.name or "(nothing)"
	if got == expect then
		passed = passed + 1
	else
		failed = failed + 1
		fail("inside instance %q expected %q but resolved %q", name, expect, got)
	end
end

-- A Forever zone must stay silent until opted in, then resolve.
mock.moveTo({ zone = "Mount Hyjal", realzone = "Mount Hyjal", subzone = "" })
if ns.Detect.entry then
	fail("Mount Hyjal resolved to %q with Forever content turned off", ns.Detect.entry.name)
else
	passed = passed + 1
end

ns.db.showForeverContent = true
mock.moveTo({ zone = "Riverglades", realzone = "Riverglades", subzone = "Powderfuse Port" })
if ns.Detect.entry and ns.Detect.entry.name == "Powderfuse Port" then
	passed = passed + 1
else
	failed = failed + 1
	fail("Powderfuse Port did not resolve with Forever content on (got %q)",
		ns.Detect.entry and ns.Detect.entry.name or "nothing")
end
ns.db.showForeverContent = false

-- Exhaustive sweep: for EVERY registered locale, stand in its declared parent
-- zone with its own name as the subzone and assert it resolves to itself. This
-- is what catches an entry whose `parent` does not match the zone the client
-- actually reports, which would otherwise just silently fall back to the zone.
ns.db.showForeverContent = true
local sweepOK, sweepBad = 0, 0
local badList = {}
local checked = {}
ns.EachEntry(function(e)
	if e.kind ~= "sub" or checked[e] then return end
	checked[e] = true
	-- Skip the ones that are really instances: inside them the client reports
	-- the instance name as the zone, which the instance branch handles.
	mock.moveTo({ zone = e.parent, realzone = e.parent, subzone = e.name, minimap = e.name })
	local got = ns.Detect.entry
	if got == e then
		sweepOK = sweepOK + 1
	else
		sweepBad = sweepBad + 1
		if #badList < 12 then
			badList[#badList + 1] = string.format("%s (in %s) -> %s",
				e.name, tostring(e.parent), got and got.name or "nothing")
		end
	end
end)
ns.db.showForeverContent = false

if sweepBad > 0 then
	fail("%d of %d locales do not resolve from their own parent zone: %s",
		sweepBad, sweepOK + sweepBad, table.concat(badList, "; "))
end
out(string.format("Exhaustive sweep: %d/%d locales resolve from their declared parent",
	sweepOK, sweepOK + sweepBad))

out(string.format("%d resolution checks passed, %d failed", passed, failed))

-- ---------------------------------------------------------------------------
-- 5. Toast, panel and repeat suppression
-- ---------------------------------------------------------------------------

section("Behaviour")

-- The exhaustive sweep above walked every entry, so the player is left standing
-- in whichever place `pairs()` happened to yield last, with that place's toast
-- still up and D.entry still pointing at it. Both leak into the checks below.
-- If the last place was Darkshire, arriving at Darkshire here is not a change,
-- so nothing is announced and nothing is stamped, the arrival check passes on
-- the stale toast, and the cooldown check then fails on the second entry
-- because there is no stamp to suppress it. Lua randomises string hashing per
-- process, so that happened about once in a thousand runs: 1 in 987 entries is
-- Darkshire. Start these checks from a known place with the toast down.
mock.moveTo({ zone = "Elwynn Forest", realzone = "Elwynn Forest", subzone = "" })
mock.advance(3)
ns.Toast:Hide()

ns.db.onlyFirstVisit = false
ns.db.repeatCooldown = 900
ns.db.seen, ns.db.lastShown = {}, {}

mock.moveTo({ zone = "Duskwood", realzone = "Duskwood", subzone = "Darkshire" })
if not ns.Toast:IsShown() then fail("no toast shown on arriving at Darkshire") else out("Toast shows on arrival") end

-- Walking away and straight back must not re-announce inside the cooldown.
mock.moveTo({ zone = "Duskwood", realzone = "Duskwood", subzone = "Raven Hill" })
ns.Toast:Hide()
mock.moveTo({ zone = "Duskwood", realzone = "Duskwood", subzone = "Darkshire" })
if ns.Toast:IsShown() then
	fail("Darkshire re-announced inside the repeat cooldown")
else
	out("Repeat cooldown suppresses a re-entry")
end

-- Combat suppression, then release on PLAYER_REGEN_ENABLED.
ns.db.seen, ns.db.lastShown = {}, {}
ns.Toast:Hide()
mock.inCombat = true
mock.moveTo({ zone = "Redridge Mountains", realzone = "Redridge Mountains", subzone = "Lakeshire" })
if ns.Toast:IsShown() then fail("toast shown during combat with suppressInCombat on") end
mock.inCombat = false
mock.fire("PLAYER_REGEN_ENABLED")
mock.advance(1)
if ns.Toast:IsShown() then
	out("Combat suppression holds the toast, then releases it")
else
	warn("toast was not released after combat ended")
end

-- Panel opens, renders and closes without error.
ns.Toast:Hide()
local okPanel, panelErr = pcall(function()
	ns.Panel:Show(ns.FindZone("Elwynn Forest"), false)
end)
if not okPanel then
	fail("panel failed to render Elwynn Forest: %s", tostring(panelErr))
elseif not ns.Panel:IsShown() then
	fail("panel did not show")
else
	out("Panel renders a zone with its child list")
end

-- Render every single entry through the panel. This is the check that catches
-- a malformed entry that only breaks when it is actually displayed.
ns.db.showForeverContent = true
local rendered, renderFails = 0, 0
ns.EachEntry(function(e)
	local ok, err = pcall(function() ns.Panel:Show(e, false) end)
	if ok then
		rendered = rendered + 1
	else
		renderFails = renderFails + 1
		fail("panel failed on %s: %s", e.name, tostring(err))
	end
end)
ns.Panel:Hide()
ns.db.showForeverContent = false
out(string.format("Rendered all %d entries in the panel (%d failures)", rendered, renderFails))

-- Toast every entry too, since it sizes itself from the hook text.
local toasted, toastFails = 0, 0
ns.db.showForeverContent = true
ns.EachEntry(function(e)
	local ok, err = pcall(function() ns.Toast:Show(e) end)
	if ok then toasted = toasted + 1 else
		toastFails = toastFails + 1
		fail("toast failed on %s: %s", e.name, tostring(err))
	end
end)
ns.Toast:Hide()
ns.db.showForeverContent = false
out(string.format("Rendered all %d entries in the toast (%d failures)", toasted, toastFails))

-- ---------------------------------------------------------------------------
-- 5b. Minimap geometry, flight paths and source links
-- ---------------------------------------------------------------------------

local U = ns.U

section("Minimap geometry")

-- The first version hardcoded an 80px radius, which put the button inside the
-- border ring on any minimap that was not the default size. Check the button
-- clears the edge across a range of sizes.
ns.db.minimapButton = true
local geomFail = 0
for _, width in ipairs({ 100, 140, 180, 240 }) do
	Minimap:SetWidth(width)
	Minimap:SetHeight(width)
	for _, angle in ipairs({ 0, 45, 135, 215, 300 }) do
		ns.db.minimapAngle = angle
		ns.db.minimapOffset = 10
		ns.Minimap:Reposition()
		local btn = _G.ForAllTheNerdsMinimapButton
		local _, _, _, x, y = btn:GetPoint()
		local dist = math.sqrt(x * x + y * y)
		local want = width / 2 + 10
		if math.abs(dist - want) > 0.5 then
			geomFail = geomFail + 1
			fail("minimap button at width %d angle %d sits %.1f from centre, wanted %.1f",
				width, angle, dist, want)
		end
		if dist <= width / 2 then
			geomFail = geomFail + 1
			fail("minimap button at width %d angle %d is INSIDE the minimap edge", width, angle)
		end
	end
end
out(string.format("button clears the edge at 4 minimap sizes x 5 angles (%d failures)", geomFail))

-- The distance slider must actually move it.
Minimap:SetWidth(140) ; Minimap:SetHeight(140)
ns.db.minimapAngle = 215
local function buttonDistance()
	ns.Minimap:Reposition()
	local _, _, _, x, y = _G.ForAllTheNerdsMinimapButton:GetPoint()
	return math.sqrt(x * x + y * y)
end
ns.db.minimapOffset = 0
local near = buttonDistance()
ns.db.minimapOffset = 40
local far = buttonDistance()
if far - near < 39 then
	fail("the minimap distance setting does not move the button (%.1f -> %.1f)", near, far)
else
	out(string.format("distance setting moves it %.0fpx to %.0fpx from centre", near, far))
end
ns.db.minimapOffset = 10

section("Flight paths")

-- Flying over somewhere must not announce it AND must not record it as seen,
-- or "only the first time I ever visit" would be spent on places the player
-- never stood in.
ns.db.suppressOnTaxi = true
ns.db.onlyFirstVisit = false
ns.db.seen, ns.db.lastShown = {}, {}
ns.Toast:Hide()

mock.onTaxi = true
mock.moveTo({ zone = "Arathi Highlands", realzone = "Arathi Highlands", subzone = "Refuge Pointe" })
local taxiOK = true
if ns.Toast:IsShown() then
	taxiOK = false
	fail("a toast was shown while on a flight path")
end
if U.Count(ns.db.seen) > 0 then
	taxiOK = false
	fail("%d place(s) were recorded as seen while flying over them", U.Count(ns.db.seen))
end
if U.Count(ns.db.lastShown) > 0 then
	taxiOK = false
	fail("the repeat-cooldown stamp was written during a flyover")
end

-- Several more hops, to be sure nothing accumulates.
for _, hop in ipairs({ "Hammerfall", "Stromgarde Keep", "Go'Shek Farm" }) do
	mock.moveTo({ zone = "Arathi Highlands", realzone = "Arathi Highlands", subzone = hop })
end
if U.Count(ns.db.seen) > 0 then
	taxiOK = false
	fail("flying over four places recorded %d of them", U.Count(ns.db.seen))
end
if taxiOK then
	out("four flyovers: nothing announced, nothing recorded")
end

-- Landing must then announce where you actually are.
mock.onTaxi = false
mock.fire("PLAYER_CONTROL_GAINED")
mock.advance(2.5)
if ns.Toast:IsShown() then
	out("landing announces the place you are actually standing in")
else
	fail("nothing was announced after landing (PLAYER_CONTROL_GAINED)")
end
ns.Toast:Hide()

-- With the option off, a flyover behaves like ordinary travel.
ns.db.suppressOnTaxi = false
ns.db.seen, ns.db.lastShown = {}, {}
mock.onTaxi = true
mock.moveTo({ zone = "Badlands", realzone = "Badlands", subzone = "Kargath" })
if ns.Toast:IsShown() then
	out("with the option off, flyovers announce as before")
else
	warn("suppressOnTaxi=false did not restore announcements")
end
mock.onTaxi = false
ns.Toast:Hide()
ns.db.suppressOnTaxi = true

-- ---------------------------------------------------------------------------
-- 3c. Spoiler discipline
--
-- The addon promises no spoilers and then shipped the single biggest reveal in
-- vanilla in its Stormwind entry: that Lady Katrana Prestor, the regent's
-- advisor, is Onyxia. A player reading the capital's write-up at level ten had
-- the whole Onyxia chain handed to them.
--
-- Two checks. Named reveals are blocked outright. Reveal-shaped constructions
-- are blocked too, because that sentence pattern is how a spoiler gets written
-- without anyone noticing they are writing one.
-- ---------------------------------------------------------------------------

section("Spoiler discipline")

local NAMED_REVEALS = {
	{ "katrana prestor", "Onyxia's disguise in Stormwind" },
	{ "lady prestor",    "Onyxia's disguise in Stormwind" },
	{ "balnazzar",       "who the Scarlet Crusade's leadership actually is" },
	{ "grand crusader dathrohan is", "who the Scarlet Crusade's leadership actually is" },
}

-- Phrasings that exist to spring a twist. If a sentence needs one of these,
-- it is almost certainly telling the reader something the game wants to.
local REVEAL_SHAPES = {
	{ "is in fact",      "'X is in fact Y'" },
	{ "is secretly",     "'is secretly'" },
	{ "turns out to be", "'turns out to be'" },
	{ "unbeknownst",     "'unbeknownst to'" },
	{ "nobody suspects", "'nobody suspects'" },
	{ "true identity",   "'true identity'" },
	{ "in human form",   "'in human form' (a disguise reveal)" },
	{ "in disguise",     "'in disguise'" },
	{ "what nobody knows", "'what nobody knows'" },
}

local spoilerHits = 0
ns.EachEntry(function(e)
	local parts = { e.hook }
	for i = 1, #e.lore do parts[#parts + 1] = e.lore[i] end
	if e.didYouKnow then parts[#parts + 1] = e.didYouKnow end
	if e.readMore then
		for i = 1, #e.readMore do parts[#parts + 1] = e.readMore[i] end
	end
	local text = string.lower(table.concat(parts, " "))

	for i = 1, #NAMED_REVEALS do
		local phrase, why = NAMED_REVEALS[i][1], NAMED_REVEALS[i][2]
		if string.find(text, phrase, 1, true) then
			spoilerHits = spoilerHits + 1
			fail("%s gives away %s (contains %q)", e.name, why, phrase)
		end
	end
	for i = 1, #REVEAL_SHAPES do
		local phrase, why = REVEAL_SHAPES[i][1], REVEAL_SHAPES[i][2]
		if string.find(text, phrase, 1, true) then
			spoilerHits = spoilerHits + 1
			fail("%s uses a reveal construction, %s", e.name, why)
		end
	end
end)

-- The first fix missed the Stormwind hook, which gave the reveal away without
-- using any blocked phrase: "run by a regent and a dragon". Nothing in
-- Stormwind should mention a dragon at all, so check that directly.
local swDragon = 0
ns.EachEntry(function(e)
	local inStormwind = (e.name == "Stormwind City") or (e.parent == "Stormwind City")
	if not inStormwind then return end
	local parts = { e.hook }
	for i = 1, #e.lore do parts[#parts + 1] = e.lore[i] end
	if e.didYouKnow then parts[#parts + 1] = e.didYouKnow end
	local text = string.lower(table.concat(parts, " "))
	-- %f[%a] is a frontier pattern: it matches where a letter follows a
	-- non-letter, so this catches "dragon" and "dragonflight" but not the
	-- regent's surname, Fordragon.
	if string.find(text, "%f[%a]dragon") then
		swDragon = swDragon + 1
		fail("%s mentions a dragon; nothing in Stormwind should, it gives the reveal away", e.name)
	end
end)
spoilerHits = spoilerHits + swDragon

out(string.format("%d entries checked against %d named reveals and %d reveal constructions (%d hits)",
	ns.Index.total, #NAMED_REVEALS, #REVEAL_SHAPES, spoilerHits))
out("Stormwind entries checked for any mention of a dragon: " .. (swDragon == 0 and "none" or tostring(swDragon)))

-- The entries were not the only place a reveal could sit. CHANGELOG.md ships
-- inside the zip, and the changelog, the README and the store description are
-- all read by people who have not played the content yet. A changelog entry
-- once described a spoiler removal by restating the spoiler, which defeats the
-- removal. These are a name and phrase blocklist, not a reading of the text,
-- so they catch a repeat rather than anything new.
local DOCS = {
	"CHANGELOG.md",
	"README.md",
	"INSTALL.md",
	"PUBLISHING.md",
	"curseforge-description.md",
}

local docsChecked, docHits = 0, 0
for i = 1, #DOCS do
	local fh = io.open(root .. DOCS[i], "r")
	if fh then
		local body = string.lower(fh:read("*a") or "")
		fh:close()
		docsChecked = docsChecked + 1
		for j = 1, #NAMED_REVEALS do
			local phrase, why = NAMED_REVEALS[j][1], NAMED_REVEALS[j][2]
			if string.find(body, phrase, 1, true) then
				docHits = docHits + 1
				fail("%s gives away %s (contains %q). Say a spoiler was removed; do not restate it",
					DOCS[i], why, phrase)
			end
		end
		for j = 1, #REVEAL_SHAPES do
			local phrase, why = REVEAL_SHAPES[j][1], REVEAL_SHAPES[j][2]
			if string.find(body, phrase, 1, true) then
				docHits = docHits + 1
				fail("%s uses a reveal construction, %s", DOCS[i], why)
			end
		end
	end
end
spoilerHits = spoilerHits + docHits
out(string.format("%d shipped documents checked for the same reveals (%d hits)", docsChecked, docHits))

section("Dungeons")

-- Every instance has to resolve from the name the client reports when you are
-- standing inside it. Walking into a dungeon and getting nothing is the single
-- most visible way this addon can fail.
local VANILLA_INSTANCES = {
	"Ragefire Chasm", "Wailing Caverns", "The Deadmines", "Shadowfang Keep",
	"Blackfathom Deeps", "The Stockade", "Gnomeregan", "Razorfen Kraul",
	"Scarlet Monastery", "Razorfen Downs", "Uldaman", "Zul'Farrak", "Maraudon",
	"The Temple of Atal'Hakkar", "Blackrock Depths", "Blackrock Spire",
	"Lower Blackrock Spire", "Upper Blackrock Spire", "Dire Maul",
	"Scholomance", "Stratholme", "Onyxia's Lair", "Molten Core",
	"Blackwing Lair", "Zul'Gurub", "Ruins of Ahn'Qiraj", "Temple of Ahn'Qiraj",
	"Naxxramas", "Alterac Valley", "Warsong Gulch", "Arathi Basin",
}

-- Forever's nine, plus the spelling variants the community sources disagree
-- about. Each is registered with aliases, so both forms must land somewhere.
local FOREVER_INSTANCES = {
	"Hall of Thanes", "The Hall of Thanes", "Ruins of Lordaeron",
	"Excavation Site", "Excavation Site: Wetlands", "City of Dalaran",
	"The Drowned City", "Krol'dok Stronghold", "Alcaz Prison",
	"Blackmaw Hold", "Shaper's Terrace", "The Shaper's Terrace",
}

local function enter(name)
	mock.moveTo({ zone = name, realzone = name, subzone = "",
		inInstance = true, instanceType = "party", instanceName = name })
	return ns.Detect.entry
end

ns.db.showForeverContent = false
local vanillaBad = 0
for i = 1, #VANILLA_INSTANCES do
	if not enter(VANILLA_INSTANCES[i]) then
		vanillaBad = vanillaBad + 1
		fail("no entry resolves inside %q", VANILLA_INSTANCES[i])
	end
end
out(string.format("%d/%d vanilla instances resolve from inside",
	#VANILLA_INSTANCES - vanillaBad, #VANILLA_INSTANCES))

ns.db.showForeverContent = true
local foreverBad = 0
for i = 1, #FOREVER_INSTANCES do
	if not enter(FOREVER_INSTANCES[i]) then
		foreverBad = foreverBad + 1
		fail("no entry resolves inside %q with Forever content on", FOREVER_INSTANCES[i])
	end
end
out(string.format("%d/%d Forever instance names resolve, aliases included",
	#FOREVER_INSTANCES - foreverBad, #FOREVER_INSTANCES))
ns.db.showForeverContent = false

-- A Forever dungeon with the setting off should say so rather than go silent.
mock.clearPrinted()
enter("Hall of Thanes")
local told = false
for _, line in ipairs(mock.printed) do
	if string.find(line, "forever on", 1, true) then told = true end
end
if told then
	out("a hidden Forever dungeon explains itself instead of staying silent")
else
	fail("entering a hidden Forever dungeon produced no explanation")
end
section("Version")

-- Core.lua carries its own version string and the TOC carries another. They
-- drifted once already: the TOC said 1.2.1 while ns.VERSION still said 1.2.0,
-- and nothing noticed, because nothing compared them. ns.VERSION is written
-- into the saved variables, so a stale one misreports which build wrote a
-- player's settings file.
if tocVersion and ns.VERSION then
	if tocVersion == ns.VERSION then
		out("TOC version and ns.VERSION agree: " .. ns.VERSION)
	else
		fail("version drift: the TOC says %s, Core.lua says %s", tocVersion, ns.VERSION)
	end
elseif not ns.VERSION then
	fail("ns.VERSION is not set")
end

section("Retired lists")

-- Up to 1.2.20 the addon kept three lists of its own in the saved variables:
-- the gap list, the NPC roster with creature ids, and the last AreaTable scan.
-- They are gone from 1.2.21. Taking them out of ns.defaults stops a new file
-- growing them, but an existing player's file still holds whatever it
-- collected, so Core.lua deletes those keys on load. Check that it does, and
-- that it leaves everything else alone.
if type(ns.PruneCollected) ~= "function" then
	fail("ns.PruneCollected is missing: old saved variables would keep their collected lists")
else
	local old = {
		enabled = true,
		toastSeconds = 9,
		unknown = { ["Elwynn Forest|Fargodeep Mine"] = { zone = "Elwynn Forest", count = 3 } },
		logUnknown = true,
		npcs = { ["Hogger|Elwynn Forest"] = { name = "Hogger", zone = "Elwynn Forest", id = 448 } },
		logNPCs = false,
		areaScan = { when = 1, total = 2, missing = {} },
		seen = { ["zone:elwynn forest"] = true },
		stats = { discovered = 1, read = 1 },
	}
	local dropped = ns.PruneCollected(old)
	local leftovers = {}
	for _, k in ipairs({ "unknown", "logUnknown", "npcs", "logNPCs", "areaScan" }) do
		if old[k] ~= nil then leftovers[#leftovers + 1] = k end
	end
	if #leftovers > 0 then
		fail("an old saved variables file kept %s after the prune", table.concat(leftovers, ", "))
	elseif dropped ~= 5 then
		fail("the prune reported %d keys removed, expected 5", dropped)
	else
		out("an old saved variables file loses all five collected keys on load")
	end
	if old.enabled ~= true or old.toastSeconds ~= 9 or not old.seen["zone:elwynn forest"]
		or not old.stats or old.stats.discovered ~= 1 then
		fail("the prune removed settings or per-character state it should have kept")
	else
		out("the prune leaves settings, discoveries and stats untouched")
	end
	-- A file that never had them, and a nil, must both be harmless.
	if ns.PruneCollected({ enabled = true }) ~= 0 then
		fail("the prune reported work on a file that carries none of the old keys")
	elseif ns.PruneCollected(nil) ~= 0 then
		fail("the prune errored or reported work on a nil database")
	else
		out("a fresh file and a nil database both prune to nothing")
	end
end

-- Nothing in the addon may still reach for the removed lists.
do
	local gone = { "RecordUnknown", "UnknownList", "RecordNPC", "NPCList", "ScanAreas", "AreaGaps" }
	local still = {}
	for i = 1, #gone do
		if ns[gone[i]] ~= nil then still[#still + 1] = gone[i] end
	end
	if #still > 0 then
		fail("the collection API is still present: ns.%s", table.concat(still, ", ns."))
	else
		out(string.format("all %d collection functions are gone from the namespace", #gone))
	end
	for _, k in ipairs({ "unknown", "logUnknown", "npcs", "logNPCs", "areaScan" }) do
		if ns.defaults[k] ~= nil then
			fail("ns.defaults still carries %q, so a new file would start collecting again", k)
		end
	end
end

section("Source links")

-- Every reference in the database has to produce a usable address.
local refs, badRefs, worstRef = 0, 0, nil
ns.db.showForeverContent = true
ns.EachEntry(function(e)
	if not e.readMore then return end
	for i = 1, #e.readMore do
		refs = refs + 1
		local ref = e.readMore[i]
		local url = U.WikiURL(ref)
		local title = U.WikiTitle(ref)
		local bad = nil
		if type(url) ~= "string" then bad = "no url"
		elseif not string.match(url, "^https://") then bad = "not https"
		elseif string.find(url, " ", 1, true) then bad = "contains a space"
		elseif string.find(url, "'", 1, true) then bad = "unescaped apostrophe"
		elseif title == ref then bad = "prefix was not stripped"
		end
		if bad then
			badRefs = badRefs + 1
			worstRef = worstRef or string.format("%q -> %s (%s)", ref, tostring(url), bad)
		end
	end
end)
ns.db.showForeverContent = false
if badRefs > 0 then
	fail("%d of %d references produced a bad address, e.g. %s", badRefs, refs, worstRef)
else
	out(string.format("all %d references produce a valid https address", refs))
end

-- Encoding spot-checks, including the apostrophes that most titles here have.
local cases = {
	{ "Wowpedia: Elwynn Forest",   "https://warcraft.wiki.gg/wiki/Elwynn_Forest" },
	{ "Wowpedia: Zul'Gurub",       "https://warcraft.wiki.gg/wiki/Zul%27Gurub" },
	{ "Wowpedia: C'Thun",          "https://warcraft.wiki.gg/wiki/C%27Thun" },
	{ "Warcraft Wiki: Grim Batol", "https://warcraft.wiki.gg/wiki/Grim_Batol" },
}
local encFail = 0
for i = 1, #cases do
	local got = U.WikiURL(cases[i][1])
	if got ~= cases[i][2] then
		encFail = encFail + 1
		fail("URL for %q was %q, expected %q", cases[i][1], tostring(got), cases[i][2])
	end
end
out(string.format("%d encoding cases checked (%d failures)", #cases, encFail))

-- The Fandom switch has to change the host and nothing else.
ns.db.useFandomWiki = true
local fandom = U.WikiURL("Wowpedia: Dire Maul")
ns.db.useFandomWiki = false
if fandom ~= "https://wowpedia.fandom.com/wiki/Dire_Maul" then
	fail("the Wowpedia setting produced %q", tostring(fandom))
else
	out("the Wowpedia/Fandom setting switches host only")
end

-- Clicking a reference must open the address window with the text selected.
local linkOK, linkErr = pcall(function()
	ns.Panel:Show(ns.FindZone("Elwynn Forest"), false)
	ns.Panel:ShowURL("https://warcraft.wiki.gg/wiki/Elwynn_Forest", "Elwynn Forest")
end)
if not linkOK then
	fail("the address window failed: %s", tostring(linkErr))
else
	local box = mock.focusedEditBox
	if not box then
		fail("the address window did not focus its edit box")
	elseif box:GetText() ~= "https://warcraft.wiki.gg/wiki/Elwynn_Forest" then
		fail("the address box holds %q", box:GetText())
	elseif not box.__highlighted then
		fail("the address was not selected, so Ctrl+C would copy nothing")
	else
		out("address window opens focused with the URL selected")
	end
	-- Typing over it must restore the address rather than corrupt it.
	box:SetText("oops")
	if box:GetText() ~= "https://warcraft.wiki.gg/wiki/Elwynn_Forest" then
		fail("editing the address box was not reverted (now %q)", box:GetText())
	else
		out("edits to the address box revert")
	end
end
ns.Panel:Hide()

-- ---------------------------------------------------------------------------
-- 6. Slash commands
-- ---------------------------------------------------------------------------

section("Slash commands")

local handler = _G.SlashCmdList and _G.SlashCmdList["FORALLTHENERDS"]
if not handler then
	fail("the /ftn handler was never registered")
else
	local commands = {
		"", "help", "here", "list", "list Kalimdor", "list Eastern Kingdoms",
		"stats", "where", "card off", "card on", "chat on", "chat off",
		"forever on", "forever off", "on", "off", "on",
		"unlock", "reset", "debug on", "debug off", "forget",
		"Goldshire", "goldshire", "GOLDSHIRE", "Stratholme", "karazhan",
		"ruins", "hive", "a place that does not exist at all",
		"config",
	}
	local cmdFails = 0
	for i = 1, #commands do
		mock.clearPrinted()
		local ok, err = pcall(handler, commands[i])
		if not ok then
			cmdFails = cmdFails + 1
			fail("/ftn %q errored: %s", commands[i], tostring(err))
		end
	end
	out(string.format("Ran %d slash command variants (%d errors)", #commands, cmdFails))

	-- 1.2.21 removed /ftn gaps, /ftn npcs and /ftn areas along with the lists
	-- behind them. Anyone with one of those in a macro must not get a Lua
	-- error: an unrecognised word falls through to the place-name search, so
	-- the worst they see is that no place of that name is written up.
	local retired = { "gaps", "gaps clear", "npcs", "npcs off", "characters", "areas", "places", "missing" }
	local retiredFails = 0
	for i = 1, #retired do
		mock.clearPrinted()
		local ok, err = pcall(handler, retired[i])
		if not ok then
			retiredFails = retiredFails + 1
			fail("retired command /ftn %q errored instead of degrading: %s", retired[i], tostring(err))
		end
	end
	if retiredFails == 0 then
		out(string.format("%d retired commands degrade to a place lookup without erroring", #retired))
	end
end

-- Options page: open it and refresh, which is where template mismatches show up.
local okOpt, optErr = pcall(function()
	ns.Options:Open()
	ns.Options:Refresh()
end)
if not okOpt then
	fail("options page failed: %s", tostring(optErr))
else
	out("Options page builds, opens and refreshes"
		.. (mock.settingsRegistered and " (registered with the Settings API)" or ""))
end

-- The settings page is taller than any client's settings window. A canvas
-- category is neither scrolled nor clipped for us, so if the controls hang off
-- the registered panel directly the overflow is drawn across the screen. They
-- must live in a scroll frame's child instead.
do
	local sf = _G.ForAllTheNerdsOptionsScroll
	if not sf then
		fail("options page has no scroll frame: tall content will spill onto the screen")
	elseif sf:GetObjectType() ~= "ScrollFrame" then
		fail("ForAllTheNerdsOptionsScroll is a %s, not a ScrollFrame", sf:GetObjectType())
	else
		local child = sf.__scrollChild
		if not child then
			fail("options scroll frame has no scroll child")
		else
			local h = child:GetHeight() or 0
			if h < 400 then
				fail("options scroll child is only %dpx tall; the content was not built into it", h)
			end

			-- Every control must be inside the scroll child, not the panel.
			local strays = 0
			for i = 1, #(ns.Options.widgets or {}) do
				local w, inside, hops = ns.Options.widgets[i], false, 0
				while w and hops < 6 do
					if w == child then inside = true break end
					w = w.GetParent and w:GetParent() or nil
					hops = hops + 1
				end
				if not inside then strays = strays + 1 end
			end
			if strays > 0 then
				fail("%d settings control(s) are not inside the scroll child and will overflow", strays)
			end

			-- The width sync must actually reach the wrapping text and the child.
			sf:SetWidth(640)
			ns.Options:SyncWidth()
			if (child:GetWidth() or 0) ~= 640 then
				fail("options scroll child width did not follow the window (%s)", tostring(child:GetWidth()))
			end

			out(string.format("Settings page scrolls: %dpx of content in a clipped scroll frame, %d controls, all inside it",
				h, #(ns.Options.widgets or {})))
		end
	end
end

-- Minimap button
local okMini, miniErr = pcall(function()
	ns.db.minimapButton = true
	ns.Minimap:Refresh()
	local b = _G.ForAllTheNerdsMinimapButton
	if b and b.__scripts.OnEnter then b.__scripts.OnEnter(b) end
	if b and b.__scripts.OnClick then b.__scripts.OnClick(b, "LeftButton") end
	if b and b.__scripts.OnClick then b.__scripts.OnClick(b, "RightButton") end
	ns.db.minimapButton = false
	ns.Minimap:Refresh()
	ns.db.minimapButton = true
end)
if not okMini then
	fail("minimap button failed: %s", tostring(miniErr))
else
	out("Minimap button builds, tooltips and handles both clicks")
end

-- ---------------------------------------------------------------------------
-- 7. Coverage
-- ---------------------------------------------------------------------------

section("Coverage")

local byContinent = {}
ns.EachEntry(function(e)
	local c = e.continent or (e.parent and "(via parent)") or "(none)"
	byContinent[c] = (byContinent[c] or 0) + 1
end)
local cnames = {}
for c in pairs(byContinent) do cnames[#cnames + 1] = c end
table.sort(cnames)
for i = 1, #cnames do
	out(string.format("  %-22s %d entries", cnames[i], byContinent[cnames[i]]))
end

-- Zones with few or no child locales are the obvious places to expand next.
--
-- Four are exempt because the client's own AreaTable gives them no child areas
-- at all, so there is nothing to write. Checked on 2026-11-09 against
-- AreaTable for product wowf: areas 2257, 3478, 2918 and 2917 each have zero
-- rows pointing at them as ParentAreaID. Leaving them in the list made a note
-- that can never be cleared, and a permanent nag is one nobody reads.
local SINGLE_AREA_ZONES = {
	["deeprun tram"] = true,
	["gates of ahn'qiraj"] = true,
	["champions' hall"] = true,
	["hall of legends"] = true,
}

local thin = {}
for i = 1, #ns.zoneOrder do
	local z = ns.zoneOrder[i]
	local kids = ns.Index.children[z.key]
	local n = kids and #kids or 0
	if n < 3 and not SINGLE_AREA_ZONES[z.key] then
		thin[#thin + 1] = string.format("%s (%d)", z.name, n)
	end
end
if #thin > 0 then
	note("zones with fewer than 3 locales written up: %s", table.concat(thin, ", "))
end

if mock.missing then
	local m = {}
	for k in pairs(mock.missing) do m[#m + 1] = k end
	table.sort(m)
	if #m > 0 then
		note("API the addon called that the mock only stubbed generically: %s", table.concat(m, ", "))
	end
end

-- ---------------------------------------------------------------------------
-- Result
-- ---------------------------------------------------------------------------

section("Result")

for i = 1, #notes do out("  note  " .. notes[i]) end
for i = 1, #warnings do out("  WARN  " .. warnings[i]) end
for i = 1, #errors do out("  FAIL  " .. errors[i]) end

out("")
out(string.format("%d errors, %d warnings, %d notes", #errors, #warnings, #notes))

if #errors > 0 then
	out("VALIDATION FAILED")
	os.exit(1)
end
out("VALIDATION PASSED")
os.exit(0)
