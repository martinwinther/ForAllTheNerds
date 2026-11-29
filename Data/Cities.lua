local addonName, ns = ...

-- ===========================================================================
-- Data/Cities.lua -- the six vanilla capitals and their districts.
-- GetZoneText() returns the city name inside a capital, and GetSubZoneText()
-- returns the district, so cities register as zones and districts as subzones.
-- ===========================================================================

local Zone, SubsOf = ns.Zone, ns.SubsOf
local EK, KA = "Eastern Kingdoms", "Kalimdor"

-- ---------------------------------------------------------------------------
-- STORMWIND CITY
-- ---------------------------------------------------------------------------

Zone{
	name = "Stormwind City", continent = EK, faction = "Alliance", levels = "Capital",
	hook = "Burned to the ground in the First War, rebuilt by masons it then refused to pay.",
	lore = {
		"Stormwind is the capital of the human kingdom once called Azeroth, and the greatest city in the Alliance. It is also a reconstruction. The orcish Horde sacked and burned it in the First War, King Llane Wrynn was murdered in his own keep, and the survivors fled north to Lordaeron.",
		"The rebuilding was done by the Stonemasons' Guild and it was superb. The nobility then refused to pay for it, and the guild's leader Edwin VanCleef took his masons underground and founded the Defias Brotherhood. Westfall is still burning over that decision.",
		"The city's politics are harder to read than its history. King Varian Wrynn is missing, lost at sea, and the throne is held in regency for his young son Anduin by Highlord Bolvar Fordragon. A regency concentrates power in whoever has the regent's ear, and the decisions coming out of this keep have served Westfall, Redridge and Duskwood very badly indeed.",
	},
	didYouKnow = "Stormwind Keep still stands on the spot where King Llane was assassinated during the First War. The city rebuilt around that room rather than move the seat of government anywhere else.",
	readMore = { "Wowpedia: Stormwind City", "Wowpedia: Bolvar Fordragon", "Wowpedia: Varian Wrynn" },
}

SubsOf("Stormwind City", {
	{
		name = "Trade District", faction = "Alliance",
		hook = "Stormwind's commercial heart, and the first thing most visitors see.",
		lore = {
			"The Trade District holds the bank, the auction house and the general business of the richest city in the Alliance. It is also where the city's guards are thickest.",
			"The district's prosperity is new. Stormwind spent a generation as a burnt shell and the trade here is the clearest evidence that the reconstruction worked.",
		},
	},
	{
		name = "Old Town", faction = "Alliance",
		hook = "The city's rough quarter, home to the rogues' guild and the city watch both.",
		lore = {
			"Old Town is the oldest surviving part of Stormwind and the least rebuilt. It holds the Stormwind City Guard's barracks, the SI:7 intelligence service, and the rogues who work out of the back rooms.",
			"SI:7 is Stormwind's spy service, and its agents handle the kingdom's problems that cannot be solved with soldiers. Which, given the state of Westfall, is most of them.",
		},
	},
	{
		name = "Cathedral Square", faction = "Alliance",
		hook = "The Cathedral of Light, and the seat of the Church in the southern kingdoms.",
		lore = {
			"The Cathedral of Light is the greatest temple of the Holy Light in Stormwind and the seat of Archbishop Benedictus. Paladins and priests train here.",
			"The Church's roots in this kingdom run back to Northshire Abbey, where the first battle-clerics turned the Light against the orcish Horde. The Cathedral is what that grew into.",
		},
	},
	{
		name = "The Mage Quarter", faction = "Alliance",
		hook = "Stormwind's arcane district, under the Wizard's Sanctum tower.",
		lore = {
			"The Mage Quarter holds the Wizard's Sanctum and Stormwind's arcane establishment. It is where the kingdom's mages and warlocks train, the latter rather more discreetly.",
			"Stormwind's magical tradition has always been secondary to Dalaran's. With Dalaran in ruins and sealed under its own dome, that has started to change by default rather than design.",
		},
	},
	{
		name = "Dwarven District", faction = "Alliance",
		hook = "An Ironforge quarter inside Stormwind, built around the deeprun tram.",
		lore = {
			"The Dwarven District is home to Stormwind's dwarven and gnomish population and the Stormwind end of the Deeprun Tram, which runs under the sea to Ironforge.",
			"The tram is an ambitious piece of gnomish and dwarven engineering, and the clearest physical statement of the alliance between the two kingdoms.",
		},
	},
	{
		name = "Stormwind Keep", faction = "Alliance",
		hook = "The throne room where King Llane was murdered, and where the regency sits now.",
		lore = {
			"Stormwind Keep is the seat of the kingdom. King Llane Wrynn was assassinated here during the First War, and the keep was burned with the rest of the city.",
			"It now holds Highlord Bolvar Fordragon as regent and the boy king Anduin Wrynn, with the court nobility around them. A great deal of the kingdom runs through that room.",
		},
	},
	{
		name = "The Park", faction = "Alliance",
		hook = "A green quarter where the night elves keep a presence in a human city.",
		lore = {
			"The Park is Stormwind's garden district and the quarter where the night elves and the city's druids maintain themselves.",
			"The night elves' alliance with the humans is only a few years old, forced by the Third War and still being worked out. The Park is what that accommodation looks like in architecture.",
		},
	},
	{
		name = "The Canals", faction = "Alliance",
		hook = "The waterways between Stormwind's districts, dug clear of the First War's dead.",
		lore = {
			"The canals wind through Stormwind and separate every district from the next, which is mostly how people get about the city. A few shops look out over the marble walkways and the docks, the fishing off them is a recognised way to spend an afternoon, and the Stockade is down one of them.",
			"They were not always walkable. After the First War the canals were left choked with stone, timber and the bodies of the people who had lived here, and when the Alliance of Lordaeron retook the city it cleared them and buried the dead before anything else was rebuilt.",
		},
		readMore = { "Wowpedia: Canals (Stormwind City)", "Wowpedia: Stormwind City" },
	},
})

-- ---------------------------------------------------------------------------
-- IRONFORGE
-- ---------------------------------------------------------------------------

Zone{
	name = "Ironforge", continent = EK, faction = "Alliance", levels = "Capital",
	hook = "A city built inside a mountain's forge, run by a king who put his nation's money into archaeology.",
	lore = {
		"Ironforge is carved into the mountain at the heart of Dun Morogh, and the Great Forge at its centre is both an industrial site and the reason the city exists. The dwarves have been enlarging it for as long as they have been a nation.",
		"King Magni Bronzebeard rules. His reign has been defined by one decision: he ordered the dwarves to turn from mining and engineering to archaeology and helped set up the Explorers' League to do it, and nearly every dwarven dig in the world traces back to that. Uldaman came out of it, with the Discs of Norgannon and the record of the earthen, beings the titans shaped out of living stone.",
		"The city is crowded, because Gnomeregan fell and the gnomes had nowhere else to go. Tinker Town is full of refugees running a government-in-exile, and High Tinker Mekkatorque is recruiting for an operation to retake his city.",
	},
	didYouKnow = "Magni has two brothers. Muradin Bronzebeard went to Northrend with Arthas' expedition and was presumed killed when Arthas claimed Frostmourne. Brann Bronzebeard is the Explorers' League's most famous field archaeologist and is almost never home.",
	readMore = { "Wowpedia: Ironforge", "Wowpedia: Magni Bronzebeard", "Wowpedia: Explorers' League" },
}

SubsOf("Ironforge", {
	{
		name = "The Great Forge", faction = "Alliance",
		hook = "The foundry at the heart of Ironforge, with smiths working around its anvils.",
		lore = {
			"The Great Forge is a vast open foundry at Ironforge's heart, with the city's wards arranged around it. Smiths work beside the molten pit, and blacksmithing trainers and suppliers stand at its centre.",
			"Tormus Deepforge works here, making weapons for warriors sent to him by their trainers.",
		},
		readMore = { "Wowpedia: Great Forge", "Wowpedia: Tormus Deepforge (quest)" },
	},
	{
		name = "Hall of Explorers", faction = "Alliance",
		hook = "The Explorers' League's headquarters and library, full of things dug up from under the world.",
		lore = {
			"The Hall is the Explorers' League's headquarters, and the game calls it the Assembly of Explorers as readily as the Hall. The Library is its centre. Prospector Stormpike works out of it, hotheaded and worth ducking after you hand him bad news from a dig, and when a letter turns up that nobody can read it comes to him, because if anyone north of Blackrock Spire can read it he can.",
			"What came back from Uldaman is here too. The Discs of Norgannon in that vault held the Creators' account of the Earthen, the troggs and the dwarves, and the portable copy of it was carried to this hall. Historian Karnik reads it as an unfinished sentence, and the next thing he asks anyone to do is go to Uldum.",
			"So the claim the League is known for, that the dwarves were shaped by the Creators rather than born of the mountain, is not a theory it brought to Uldaman. It is what Uldaman told it.",
		},
	},
	{
		name = "The High Seat", faction = "Alliance",
		hook = "Ironforge's throne room, and Magni Bronzebeard rules alone from it.",
		lore = {
			"The High Seat is Ironforge's throne room, off the Great Forge at the heart of the city, and King Magni Bronzebeard sits in it. One throne, one king, one clan.",
			"The War of the Three Hammers ended that. The Wildhammers went to Aerie Peak and the Dark Irons went south to Blackrock Mountain, and the Bronzebeards have held Ironforge alone ever since.",
		},
	},
	{
		name = "Tinker Town", faction = "Alliance",
		hook = "The gnomes' quarter, housing their court in exile and the tram station.",
		lore = {
			"Tinker Town is the gnomish district of Ironforge. High Tinker Mekkatorque leads from here, and the Deeprun Tram connects the city to Stormwind.",
			"After the loss of Gnomeregan, the dwarves took in the gnomish refugees. Gnomes here still seek help recovering equipment and investigating what happened to their home.",
		},
		readMore = { "Wowpedia: Tinker Town", "Wowpedia: Klockmort's Essentials" },
	},
	{
		name = "The Commons", faction = "Alliance",
		hook = "Ironforge's market ring, and the most crowded room in the city.",
		lore = {
			"The Commons holds the auction house, the vault and the inn, and it is the busiest part of Ironforge. The Gates lie south-west of it, the Great Forge north-east, the Military Ward east and the Mystic Ward north, so most traffic through the city crosses this ring.",
			"It is also where the war recruits. Emissaries for the Stormpike Guard, the Silverwing Sentinels and the League of Arathor stand about the ring looking for volunteers, and Thief Catcher Farmountain walks the circuit on other business.",
		},
		readMore = { "Wowpedia: Commons", "Wowpedia: Ironforge" },
	},
	{
		name = "Military Ward", faction = "Alliance",
		hook = "Ironforge's command district, built around the Hall of Arms.",
		lore = {
			"The Hall of Arms is the middle of it, and what it holds is warrior and hunter training, the battlemasters who sign people into the wars, and a hangar for steam tanks and flying machines. Muren Stormpike teaches the warriors. Buliwyf Stonehand keeps the weapon master's post, and that is where a dwarf goes to learn a weapon nobody taught them.",
			"The rest of the ward is supply: plate and chain, hunting gear, a meat vendor, and a row of training dummies for anyone who would rather hit something than buy something. The banners are red, where the Commons runs to pale blue.",
			"Dwarven military tradition runs to heavy infantry, firearms and siege. The Light is studied in the Mystic Ward and the gryphons come from the Wildhammers, so neither is here.",
		},
	},
	{
		name = "Mystic Ward", faction = "Alliance",
		hook = "Ironforge's district for arcane study and the service of the Light.",
		lore = {
			"The Mystic Ward occupies the northwestern part of Ironforge. Its Hall of Mysteries houses trainers for mages, priests and paladins, with shops selling magical supplies nearby.",
		},
		readMore = { "Wowpedia: Mystic Ward", "Wowpedia: Hall of Mysteries" },
	},
	{
		-- Area 809 is parented to Dun Morogh, not to Ironforge, in both
		-- clients: standing at the Gates the client reports the zone as Dun
		-- Morogh. The entry stays here with the rest of the city material, but
		-- it has to declare the parent the client will report, because the
		-- resolver requires the two to agree. Until 2026-11-29 it inherited
		-- Ironforge from the block and never fired.
		name = "Gates of Ironforge", parent = "Dun Morogh", faction = "Alliance",
		hook = "The mountain's front door, opening onto Dun Morogh's snow.",
		lore = {
			"The Gates open at the top of the great ramp in central Dun Morogh and they are built to be held. They are not the only way in. The Deeprun Tram runs under the mountains from Stormwind and surfaces inside Tinker Town.",
			"The doorstep itself is a recruiting ground. Emissaries for the Stormpike Guard, the Silverwing Sentinels and the League of Arathor stand outside the gates with honored heroes beside them, signing people up for three wars at once while the mountaineers watch the road.",
			"Jordan Stilwell keeps an anvil out here. He is a human smith from the far end of Westfall's Longshore who came up to work with the dwarves, which left his wife Daphne alone in a stretch of country the Defias have all but taken over, and he is the reason paladins come to this particular doorstep.",
		},
	},
})

-- ---------------------------------------------------------------------------
-- UNDERCITY
-- ---------------------------------------------------------------------------

Zone{
	name = "Undercity", continent = EK, faction = "Horde", levels = "Capital",
	hook = "A nation of the risen dead, living in the sewers beneath the kingdom that made them.",
	lore = {
		"The Undercity is built in and beneath the ruins of Lordaeron's Capital City, in the crypts and sewers that Arthas had begun expanding for his own purposes. The Forsaken finished the work and made it a capital.",
		"Sylvanas Windrunner rules as the Banshee Queen. She was Ranger-General of Silvermoon, killed by Arthas when the Scourge destroyed Quel'Thalas, and raised as a banshee to serve him. When the Lich King's attention was pulled away during the Legion's invasion, she broke free, freed others, and took this ground.",
		"The Forsaken are not the Scourge and they are not alive. They have joined the Horde because no one else would take them and because Thrall was willing. The Royal Apothecary Society in the Apothecarium is working on a plague of its own, the dreadlord Varimathras serves Sylvanas after she spared him, and nobody in the Horde is entirely comfortable with any of it.",
	},
	didYouKnow = "Sylvanas' sisters are both significant: Alleria Windrunner went through the Dark Portal with the Alliance Expedition and never returned, and Vereesa Windrunner married the human archmage Rhonin. Sylvanas is the one who came back wrong.",
	readMore = { "Wowpedia: Undercity", "Wowpedia: Sylvanas Windrunner", "Wowpedia: Forsaken" },
}

SubsOf("Undercity", {
	{
		name = "The Royal Quarter", faction = "Horde",
		hook = "Sylvanas' throne room, with a dreadlord standing beside it.",
		lore = {
			"The Royal Quarter houses Sylvanas Windrunner's court in the Undercity. Varimathras attends her, and Royal Dreadguards protect the chamber.",
			"During the struggle for Lordaeron after Arthas departed, Sylvanas defeated Varimathras and spared him in exchange for his service. The dreadlord now serves the queen he once opposed.",
		},
		readMore = { "Wowpedia: Royal Quarter", "Wowpedia: Varimathras" },
	},
	{
		name = "The Apothecarium", faction = "Horde",
		hook = "Where the Royal Apothecary Society develops a plague against the living and the dead.",
		lore = {
			"The Apothecarium houses the Royal Apothecary Society in the Undercity. Master Apothecary Faranell receives ingredients gathered for its research into poisons and disease.",
			"The intended victims include humans as well as the Scourge. The apothecaries' instructions state both targets openly; their work is not confined to destroying the Lich King's army.",
		},
		readMore = { "Wowpedia: Apothecarium", "Wowpedia: A Recipe For Death" },
	},
	{
		name = "The Trade Quarter", faction = "Horde",
		hook = "The Undercity's commercial ring, around its bank.",
		lore = {
			"The Trade Quarter is the central hub of the Undercity, just beyond the lifts from the Ruins of Lordaeron. Shops surround the bank on several levels, and passages lead out towards the other quarters.",
			"The auction house stands on the outer ring. An inn and the city's bat handler serve travellers passing through.",
		},
		readMore = { "Wowpedia: Trade Quarter" },
	},
	{
		name = "The Magic Quarter", faction = "Horde",
		hook = "The Undercity's quarter for mage and warlock training.",
		lore = {
			"The Magic Quarter occupies the northeastern part of the Undercity. Inside its great temple are mage and warlock trainers, with tailoring trainers and suppliers nearby.",
		},
		readMore = { "Wowpedia: Magic Quarter" },
	},
	{
		name = "The War Quarter", faction = "Horde",
		hook = "The Forsaken's military quarter, with priest and warrior trainers.",
		lore = {
			"The War Quarter occupies the northwestern part of the Undercity. Its priest and warrior trainers work alongside the city's weapon master, blacksmithing trainers and mining trainers.",
		},
		readMore = { "Wowpedia: War Quarter" },
	},
	{
		name = "The Rogues' Quarter", faction = "Horde",
		hook = "Where the Forsaken train the skills that do not get written down.",
		lore = {
			"The Rogues' Quarter is the south-eastern corner of the Undercity and it holds the rogues' guild: three rogue trainers, a poison vendor, and leatherworking, skinning, engineering and first aid trainers alongside them.",
			"It also handles the Forsaken's less public work. Mennet Carkad sits in this quarter and summons prospective Deathstalkers, and he does not expect a summons of his to be ignored. Estelle Gendry outfits them with tools before they go out.",
			"The work Carkad hands down is done in Lord Varimathras's name.",
		},
		readMore = { "Wowpedia: Rogues' Quarter", "Wowpedia: Mennet Carkad", "Wowpedia: Deathstalkers" },
	},
})

-- ---------------------------------------------------------------------------
-- ORGRIMMAR
-- ---------------------------------------------------------------------------

Zone{
	name = "Orgrimmar", continent = KA, faction = "Horde", levels = "Capital",
	hook = "A fortress city cut into a canyon, named for a warchief and built by a freed slave.",
	lore = {
		"Orgrimmar is the Horde's capital, built into a canyon in Durotar and named for Orgrim Doomhammer, the Horde's second warchief, who killed Blackhand, led the Second War, and died in the Arathi Highlands.",
		"Thrall built it. He was raised a gladiator in Durnholde, escaped, found the Frostwolf clan and learned shamanism from Drek'Thar, freed the internment camps, and led his people across the sea to a continent where they could start again. Orgrimmar is the physical result.",
		"The Horde he built is not the Horde that invaded this world. Warlock practice is outlawed, shamanism is restored, and the trolls of the Darkspear and the tauren of Mulgore are full members rather than conquered auxiliaries. The Cleft of Shadow is still down there under the city. The suppression has plainly had its limits.",
	},
	didYouKnow = "Grommash Hold is named for Grom Hellscream, who died killing Mannoroth and freeing every orc alive from the demon blood. Thrall's Horde is built on his grave as much as on Doomhammer's name.",
	readMore = { "Wowpedia: Orgrimmar", "Wowpedia: Thrall", "Wowpedia: Orgrim Doomhammer" },
}

SubsOf("Orgrimmar", {
	{
		name = "Valley of Strength", faction = "Horde",
		hook = "Orgrimmar's main entrance and market, the busiest ground in the Horde.",
		lore = {
			"The Valley of Strength is the first part of Orgrimmar anyone sees: the bank, the auction house and the bulk of the city's trade. The zeppelin towers stand outside the gates, out in Durotar.",
			"It serves the Horde as the Trade District serves Stormwind. It is also where the Horde's three founding peoples visibly mix.",
		},
	},
	{
		name = "Valley of Wisdom", faction = "Horde",
		hook = "Thrall's own quarter, holding Grommash Hold and the shaman.",
		lore = {
			"The Valley of Wisdom holds Grommash Hold, where Thrall holds court, and the city's shamanistic training.",
			"Restoring shamanism was Thrall's central achievement. The orcs had lost it entirely under Gul'dan's warlocks, and Drek'Thar and the Frostwolves were the only ones who had kept it.",
		},
	},
	{
		name = "Valley of Honor", faction = "Horde",
		hook = "The warriors' quarter, with the training halls and the forges.",
		lore = {
			"The Valley of Honor trains Orgrimmar's warriors and hunters out of the Hall of the Brave and the Hunter's Hall, and it holds the city's forges and anvils.",
			"Honour in Thrall's Horde is a live concept rather than a slogan. It is the standard by which the new Horde distinguishes itself from the old one.",
		},
	},
	{
		name = "Valley of Spirits", faction = "Horde",
		hook = "The Darkspear trolls' quarter of the city.",
		lore = {
			"The Valley of Spirits is where Orgrimmar's troll population lives and where troll witch doctors and priests train.",
			"The Darkspear were given a quarter of the Horde's capital. For a tribe of refugees off the Echo Isles that was a substantial statement of Thrall's intent.",
		},
	},
	{
		name = "The Drag", faction = "Horde",
		hook = "A covered street of workshops and leatherworkers between the valleys.",
		lore = {
			"The Drag is the roofed thoroughfare running through Orgrimmar, lined with trade trainers and workshops.",
			"It is also the way to the Cleft of Shadow, which the city's layout does not advertise.",
		},
	},
	{
		name = "Cleft of Shadow", faction = "Horde",
		hook = "An underground quarter where the Horde keeps the magic it officially does not practise.",
		lore = {
			"The Cleft of Shadow is a cave district beneath Orgrimmar, holding the warlock trainers and the city's rogues.",
			"Thrall outlawed the demonic pacts that destroyed his people. The Cleft exists anyway: a compromise between principle and the fact that the Horde needs every weapon it can get.",
			"Ragefire Chasm runs down from here, and what is in it is not something the Horde's leadership has fully dealt with.",
		},
	},
	{
		name = "Grommash Hold", faction = "Horde",
		hook = "Thrall's throne room, named for the orc who broke the blood curse.",
		lore = {
			"Grommash Hold is the Warchief's seat, in the Valley of Wisdom. Thrall rules the Horde from here.",
			"The name honours Grom Hellscream. Naming the Horde's throne room after the orc whose death freed the race is a deliberate and permanent reminder of what the old Horde cost.",
		},
	},
})

-- ---------------------------------------------------------------------------
-- THUNDER BLUFF
-- ---------------------------------------------------------------------------

Zone{
	name = "Thunder Bluff", continent = KA, faction = "Horde", levels = "Capital",
	hook = "The tauren capital, built on four mesas joined by rope bridges.",
	lore = {
		"Thunder Bluff stands above the grasslands of northern Mulgore. Bridges of wood and rope connect its mesas, and lifts carry visitors up from the plains.",
		"With Thrall's help, Cairne Bloodhoof and his people drove back the centaur and claimed Mulgore. Cairne built Thunder Bluff as a refuge where tauren of every tribe were welcome.",
		"Cairne rules as High Chieftain. Druids and shaman have their places in the city, while the Forsaken keep mage and priest trainers in the Pools of Vision beneath Spirit Rise.",
	},
	readMore = { "Wowpedia: Thunder Bluff", "Wowpedia: Pools of Vision" },
}

SubsOf("Thunder Bluff", {
	{
		name = "Elder Rise", faction = "Horde",
		hook = "The druids' mesa, and where the tauren keep their histories.",
		lore = {
			"Elder Rise holds the tauren's druid trainers and their elders. Tauren oral history is extensive and carefully kept, and this is where it lives. Magatha Grimtotem sits up here too, as elder crone, which is a strange seat for the tribe that refused Cairne's alliance.",
			"The tauren's understanding of Kalimdor's natural order is older and more complete than anything the Horde's other peoples brought with them.",
		},
	},
	{
		name = "Spirit Rise", faction = "Horde",
		hook = "The shamans' mesa, with the Forsaken keeping house underneath it.",
		lore = {
			"Spirit Rise is Thunder Bluff's north-western mesa, joined to the lower and middle rises by rope bridges, and it is the city's centre of shamanistic study. Siln Skychaser trains shaman here, one of several Skychaser trainers scattered across the Horde, and the Hall of Spirits stands on the cap.",
			"Below the cap are the Pools of Vision, and they are not tauren work at all. The pools are where the Forsaken keep their own business at Thunder Bluff: Apothecary Zamah, of the Royal Apothecary Society, Archmage Shymm teaching mages, Forsaken priests teaching priests, and an emissary of the Defilers after recruits.",
		},
		readMore = { "Wowpedia: Spirit Rise", "Wowpedia: Pools of Vision", "Wowpedia: Skychaser tribe" },
	},
	{
		name = "Hunter Rise", faction = "Horde",
		hook = "The hunters' and warriors' mesa.",
		lore = {
			"Hunter Rise trains the tauren's hunters and warriors, and holds their weapon and armour crafters.",
			"Tauren hunting is bound up with religious obligation. Taking an animal carries duties, and the Hunter Rise teaches both halves.",
		},
	},
	{
		name = "High Rise", faction = "Horde",
		hook = "The top of the central mesa, where the High Chieftain lives.",
		lore = {
			"The High Rise is the highest ground in Thunder Bluff, at the top of the central mesa, and Cairne Bloodhoof dwells on it. A tauren who completes the Rites of the Earthmother is sent up here to stand in front of him, and that audience is the last thing asked of them.",
			"There is no throne room. The High Chieftain keeps a tent, and the open ground around it is where the city gathers to hear anything that matters. The rope bridges down to the other mesas are Thunder Bluff's only internal roads.",
		},
	},
	{
		name = "Pools of Vision", faction = "Horde",
		aliases = { "The Pools of Vision" },
		hook = "A tunnel under Spirit Rise, and the Forsaken's base of operations in Thunder Bluff.",
		lore = {
			"The Pools of Vision are a tunnel system just below the cap of Spirit Rise. Its entrance is off the bridge up from Lower Rise and is well hidden, which matters to the couriers who bring Apothecary Zamah her alchemical samples and have to find it before the mixtures lose potency. Tauren shaman training is kept down here beside the Hall of Spirits, and the Forsaken work out of the same cave: mage and priest trainers, and Zamah, an emissary of the Royal Apothecary Society, as their scholar here.",
			"That arrangement is worth sitting with. The tauren read the land as the Earth Mother, and the allies they house in this cave are walking corpses raised by the Scourge.",
			"Not every tauren is easy about it. One of them writes that the Forsaken have a history wrought with deceit and that the pact was made too hastily. Zamah is aware of the distance: her heart beats no longer, and she says she still feels sorrow for the spirits of Stonetalon.",
		},
		readMore = { "Wowpedia: Pools of Vision", "Wowpedia: Apothecary Zamah", "Wowpedia: Forsaken" },
	},
})

-- ---------------------------------------------------------------------------
-- DARNASSUS
-- ---------------------------------------------------------------------------

Zone{
	name = "Darnassus", continent = KA, faction = "Alliance", levels = "Capital",
	hook = "A city grown in the branches of a sick World Tree, ruled by a priestess whose partner is asleep.",
	lore = {
		"Darnassus sits in the branches of Teldrassil and it is the night elves' capital. It is also brand new. Their capital before the Sundering was Zin-Azshari, and for the ten thousand years after it they had no city at all: they scattered into Kalimdor's forests and lived as guardians rather than citizens.",
		"Tyrande Whisperwind rules as High Priestess of Elune. She leads alone, because Malfurion Stormrage, the first druid and her partner, is in the Emerald Dream and has not come back. In his absence the Cenarion Circle's politics have fallen to Fandral Staghelm, who pushed for Teldrassil and for the attempt to recover the night elves' lost immortality.",
		"That attempt is failing. Teldrassil was planted without the dragon Aspects' blessings, it is sick, and the corruption is spreading into the furbolgs and the barrow dens. The night elves are mortal now, they are in the Alliance now, and both of those are recent, unwelcome facts that the city is still absorbing.",
	},
	didYouKnow = "Night elves lost their immortality at the Battle of Mount Hyjal, when they spent Nordrassil's power to destroy Archimonde. It was a deliberate trade and they made it knowingly. The generation that remembers being immortal is still walking around Darnassus.",
	readMore = { "Wowpedia: Darnassus", "Wowpedia: Tyrande Whisperwind", "Wowpedia: Teldrassil" },
}

SubsOf("Darnassus", {
	{
		name = "Temple of the Moon", faction = "Alliance",
		hook = "Elune's temple and Tyrande's seat, the centre of night elf religion.",
		lore = {
			"The Temple of the Moon is the Sisters of Elune's great temple and Tyrande Whisperwind's seat as High Priestess. Priestess training happens here.",
			"Elune is the night elves' moon goddess and this temple is the centre of their spiritual life. The Sisters of Elune work outward from it as well: the priestess looking into whatever has been washing up on the Darkshore coast was sent out from here.",
		},
	},
	{
		name = "Cenarion Enclave", faction = "Alliance",
		hook = "Where the druids gather, and where Fandral Staghelm holds court.",
		lore = {
			"The Cenarion Enclave is the druids' quarter of Darnassus, raised in the tree's upper branches.",
			"Fandral Staghelm leads the Circle here in Malfurion's absence. He is the architect of Teldrassil, he lost his son Valstann to the qiraji in Silithus, and his judgement has not been the same since.",
		},
	},
	{
		name = "Warrior's Terrace", faction = "Alliance",
		hook = "Where the Sentinels train, and the city's only martial quarter.",
		lore = {
			"The Warrior's Terrace trains the Sentinels, the night elves' standing army. They have been fighting the Horde in Ashenvale and Stonetalon continuously since the orcs reached Kalimdor.",
			"The Sentinels are overwhelmingly female, a division of labour that dates to the long period when the men were druids asleep in the barrow dens and the women held the forests.",
		},
	},
	{
		name = "Craftsmen's Terrace", faction = "Alliance",
		hook = "Darnassus' northern district of workshops, trainers and shops.",
		lore = {
			"The Craftsmen's Terrace holds many of Darnassus' trade trainers and shops. Leatherworkers and enchanters work here, and travellers can stay at the district's inn.",
		},
		readMore = { "Wowpedia: Craftsmen's Terrace" },
	},
	{
		name = "Tradesmen's Terrace", faction = "Alliance",
		hook = "Darnassus' commerce, in the south of the city, with ancients standing among the stalls.",
		lore = {
			"The Tradesmen's Terrace is the large district in the south of Darnassus and the centre of the city's trade. Most of the vendors and shopkeepers are here, and so is the auction house. It opens off the Warrior's Terrace to the north and the Temple of the Moon and Temple Gardens to the west.",
			"It is less of a concession to outsiders than the stalls suggest. Sentinels walk it, wisps drift through it, and ancient protectors stand among the merchants. The rest of the Alliance does not keep a market this way.",
		},
		readMore = { "Wowpedia: Tradesmen's Terrace", "Wowpedia: Darnassus" },
	},
	{
		name = "The Temple Gardens", faction = "Alliance",
		hook = "The gardens before Elune's temple, kept green at the top of a tree.",
		lore = {
			"The Temple Gardens surround the Temple of the Moon, where Tyrande Whisperwind presides and the Sisters of Elune keep the rites.",
			"Darnassus has a moonwell of its own and it does not fill itself. The druids here top it up with water carried in phials from the five wells down in Teldrassil, and the oldest and strongest of those is the one under the Oracle Tree. A city on a treetop imports its holy water from the roots.",
		},
	},
})

-- ---------------------------------------------------------------------------
-- BETWEEN THE CAPITALS, AND INSIDE THEM
--
-- All three of these are top-level areas in the client's own AreaTable, which
-- is why they are registered as zones rather than as districts: GetZoneText
-- returns them. They were missing until a sweep of every top-level area turned
-- them up, the Tram having been mentioned in six places and written up in none.
-- ---------------------------------------------------------------------------

Zone{
	name = "Deeprun Tram", continent = EK, faction = "Alliance", levels = "Transit",
	aliases = { "The Deeprun Tram" },
	hook = "A gnome-built railway under the mountains, and the Alliance's most convincing argument for itself.",
	lore = {
		"The Deeprun Tram runs between Tinker Town in Ironforge and the Dwarven District in Stormwind, and it is gnomish work. Nothing else in the world quite matches it: a rail tunnel bored through the roots of Khaz Modan so that two capitals can be reached from one another without going outside.",
		"Treaties are easy to sign. The dwarves and gnomes of Ironforge and the humans of Stormwind built a railway instead, which costs more and says more. It is the Alliance's oldest working proof that its members actually mean it.",
		"The gnomes who did the engineering no longer have a city. Gnomeregan was lost to the troggs and to Mekgineer Thermaplugg's decision to flood it with radiation rather than hand it over, and the survivors live in Tinker Town, at this tunnel's northern end.",
	},
	didYouKnow = "The tunnel passes through a flooded cavern with glass walls, so the tram runs for a stretch with deep water and whatever lives in it on both sides. Nobody has ever satisfactorily explained what the gnomes were thinking.",
	readMore = { "Wowpedia: Deeprun Tram", "Wowpedia: Gnomeregan", "Wowpedia: Tinker Town" },
}

Zone{
	name = "Champions' Hall", continent = EK, faction = "Alliance", levels = "Capital",
	aliases = { "Champions Hall", "The Champions' Hall" },
	hook = "Stormwind's officers' barracks, reserved for soldiers of Knight rank and above.",
	lore = {
		"The Champions' Hall lies in the southern part of Old Town in Stormwind. Its portal admits Alliance soldiers who have attained the rank of Knight or higher.",
		"The quartermasters inside sell equipment and supplies earned through military rank. The Hall of Legends in Orgrimmar serves the Horde in the same way.",
	},
	readMore = { "Wowpedia: Champions' Hall", "Wowpedia: Honor system (Classic)" },
}

Zone{
	name = "Hall of Legends", continent = KA, faction = "Horde", levels = "Capital",
	aliases = { "The Hall of Legends" },
	hook = "Orgrimmar's answer to the Champions' Hall, and the Horde's record of its own ranks.",
	lore = {
		"The Hall of Legends sits in Orgrimmar and does the same work as Stormwind's Champions' Hall: it recognises the Horde's ranking soldiers and supplies them.",
		"The Horde's ladder runs from Scout through Stone Guard and Champion to High Warlord. Thrall's Horde is built on the idea that the orcs are no longer a conquering army, and it keeps a promotion scheme for conquest regardless.",
		"The hall is named for legends rather than for champions, which fits the orcs better. The Horde's authority has always run through who the stories are about.",
	},
	readMore = { "Wowpedia: Hall of Legends", "Wowpedia: Honor system" },
}
