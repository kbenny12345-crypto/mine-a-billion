-- MINE A BILLION: every number and name in the game lives here.
local C = Color3.fromRGB
local M = Enum.Material
local Config = {}

Config.Title = "Mine a Billion"

---------------------------------------------------------------- THE PIT
Config.Pit = {
	N = 16, -- blocks along each side
	Depth = 60, -- layers
	Size = 6, -- studs per block
	Reach = 19, -- how far you can dig, in studs
	OreChance = 0.4,
	Vein = 0.3, -- chance that a block next to ore is the same ore
	BoomChance = 0.03,
	RefillAfter = 5000, -- blocks dug before the pit refills
}
local P = Config.Pit
-- the worlds. Each one has its own pit, its own rock and its own ore. Bells = how many bells open it
Config.Worlds = {
	{ Id = "Earth", Name = "EARTH", Origin = Vector3.zero, Bells = 0, Gravity = 196.2 },
	{ Id = "Moon", Name = "THE MOON", Origin = Vector3.new(1500, 0, 0), Bells = 1, Gravity = 75 },
}
function Config.WorldAt(position)
	return position.X > 750 and 2 or 1
end
local FAR = 1000000 -- added to the block numbers of the second world
function Config.Key(x, d, z, w)
	return x + z * P.N + d * P.N * P.N + ((w or 1) - 1) * FAR
end
function Config.Cell(key)
	local w = key // FAR + 1
	key %= FAR
	local layer = P.N * P.N
	local d = key // layer
	local rest = key - d * layer
	return rest % P.N, d, rest // P.N, w
end
function Config.CellPos(x, d, z, w)
	local half = (P.N - 1) / 2
	return Vector3.new((x - half) * P.Size, -(d + 0.5) * P.Size, (z - half) * P.Size) + Config.Worlds[w or 1].Origin
end

-- plain rock: it fills your bag too and sells for a little (2.5 x Scrap). Need = the tool number that can break this layer
Config.Rocks = {
	{ Id = "Dirt", Need = 1, From = 0, HP = 2, Scrap = 1, Color = C(150, 104, 66), Material = M.Ground },
	{ Id = "Stone", Need = 2, From = 4, HP = 5, Scrap = 2, Color = C(138, 140, 152), Material = M.Slate },
	{ Id = "Slate", Need = 3, From = 12, HP = 14, Scrap = 5, Color = C(92, 106, 138), Material = M.Slate },
	{ Id = "Basalt", Need = 4, From = 22, HP = 40, Scrap = 14, Color = C(96, 74, 108), Material = M.Basalt },
	{ Id = "Obsidian", Need = 5, From = 33, HP = 120, Scrap = 40, Color = C(58, 46, 84), Material = M.Glacier },
	{ Id = "Voidrock", Need = 6, From = 45, HP = 260, Scrap = 120, Color = C(36, 34, 62), Material = M.Basalt },
}

Config.MoonRocks = {
	{ Id = "Moon Dust", Need = 3, From = 0, HP = 12, Scrap = 6, Color = C(150, 150, 176), Material = M.Sandstone },
	{ Id = "Moon Rock", Need = 4, From = 10, HP = 34, Scrap = 16, Color = C(126, 126, 156), Material = M.Slate },
	{ Id = "Craterstone", Need = 5, From = 22, HP = 105, Scrap = 45, Color = C(112, 108, 150), Material = M.Basalt },
	{ Id = "Star Iron", Need = 6, From = 34, HP = 230, Scrap = 130, Color = C(70, 92, 130), Material = M.Metal },
	{ Id = "Dark Matter", Need = 7, From = 46, HP = 430, Scrap = 300, Color = C(46, 24, 74), Material = M.Glacier },
}

-- ores. Need = the tool number that can mine it. Peak = the layer where it is most common. For = who buys it (used in the shop and the news)
-- World = 2 means it is only on the Moon
Config.Ores = {
	{ Id = "Copper", Need = 1, Name = "Copper", Price = 8, HP = 4, From = 0, Peak = 2, Color = C(255, 140, 66), For = "phones" },
	{ Id = "Silicon", Need = 2, Name = "Silicon", Price = 22, HP = 9, From = 3, Peak = 8, Color = C(86, 196, 255), For = "AI chips" },
	{ Id = "Lithium", Need = 3, Name = "Lithium", Price = 55, HP = 20, From = 8, Peak = 14, Color = C(120, 255, 150), For = "electric cars" },
	{ Id = "Gold", Need = 4, Name = "Gold", Price = 140, HP = 40, From = 14, Peak = 21, Color = C(255, 212, 50), For = "shiny things" },
	{ Id = "Squishite", Need = 4, Name = "Squishite", Price = 350, HP = 80, From = 21, Peak = 28, Color = C(255, 120, 200), For = "squishy toys", Squishy = true },
	{ Id = "FireOpal", Need = 5, Name = "Fire Opal", Price = 800, HP = 140, From = 28, Peak = 35, Color = C(255, 84, 40), For = "rockets", Hot = true },
	{ Id = "Diamond", Need = 6, Name = "Diamond", Price = 2000, HP = 260, From = 36, Peak = 43, Color = C(190, 246, 255), For = "lasers" },
	{ Id = "Aura", Need = 7, Name = "Aura Crystal", Price = 6000, HP = 500, From = 45, Peak = 54, Color = C(190, 100, 255), For = "pure aura" },
	{ Id = "MoonCheese", Need = 3, Name = "Moon Cheese", Price = 80, HP = 22, From = 0, Peak = 5, Color = C(255, 226, 90), For = "moon pizza", Squishy = true, World = 2 },
	{ Id = "Stardust", Need = 4, Name = "Stardust", Price = 210, HP = 44, From = 8, Peak = 14, Color = C(150, 190, 255), For = "glitter", World = 2 },
	{ Id = "AlienGoo", Need = 5, Name = "Alien Goo", Price = 1100, HP = 150, From = 18, Peak = 26, Color = C(120, 255, 70), For = "slime videos", Squishy = true, World = 2 },
	{ Id = "CosmicPearl", Need = 6, Name = "Cosmic Pearl", Price = 2900, HP = 290, From = 30, Peak = 38, Color = C(255, 190, 240), For = "space royalty", Squishy = true, World = 2 },
	{ Id = "BlackStar", Need = 7, Name = "Black Star", Price = 9000, HP = 560, From = 42, Peak = 52, Color = C(110, 40, 220), For = "time machines", World = 2 },
	-- monster loot: never found in rock (From = 999), but it sells and moves in price like any ore
	{ Id = "BearClaw", Need = 1, Name = "Bear Claw", Price = 45, HP = 1, From = 999, Peak = 999, Color = C(214, 170, 120), For = "cool necklaces", Drop = true },
	{ Id = "BullHorn", Need = 1, Name = "Bull Horn", Price = 320, HP = 1, From = 999, Peak = 999, Color = C(255, 240, 210), For = "very loud parties", Drop = true },
	{ Id = "SharkTooth", Need = 1, Name = "Shark Tooth", Price = 900, HP = 1, From = 999, Peak = 999, Color = C(235, 245, 255), For = "surfer necklaces", Drop = true },
	{ Id = "WolfFang", Need = 1, Name = "Wolf Fang", Price = 2600, HP = 1, From = 999, Peak = 999, Color = C(150, 170, 200), For = "vampire costumes", Drop = true },
	{ Id = "UnicornHorn", Need = 1, Name = "Unicorn Horn", Price = 7000, HP = 1, From = 999, Peak = 999, Color = C(255, 150, 230), For = "party hats", Drop = true },
	{ Id = "AlienEye", Need = 1, Name = "Alien Eye", Price = 650, HP = 1, From = 999, Peak = 999, Color = C(90, 255, 160), For = "spooky soup", Drop = true },
	{ Id = "GoldenClaw", Need = 1, Name = "Golden Claw", Price = 400, HP = 1, From = 999, Peak = 999, Color = C(255, 190, 20), For = "beating bear markets", Drop = true },
}
-- the rocks can be carried and sold as well. Their price never moves, and the vault doesn't take them
for w, rocks in { Config.Rocks, Config.MoonRocks } do
	for _, r in rocks do
		table.insert(Config.Ores, { Id = r.Id, Name = r.Id, Need = 1, Price = math.floor(r.Scrap * 2.5 + 0.5), HP = 1, From = 999, Peak = 999, Color = r.Color, For = "roads", World = w == 2 and 2 or nil, Drop = true, Rock = true })
	end
end
table.insert(Config.Ores, { Id = "Wood", Name = "Wood", Need = 1, Price = 4, HP = 1, From = 999, Peak = 999, Color = C(196, 132, 78), For = "building", Drop = true, Rock = true })
Config.Ore = {}
for i, o in Config.Ores do
	o.Index = i
	Config.Ore[o.Id] = o
end
Config.Boom = { HP = 3, HPPerLayer = 1.2, Fuse = 0.9, Radius = 2, Color = C(255, 60, 60), Hurt = 25 }

function Config.RockAt(d, w)
	local rocks = w == 2 and Config.MoonRocks or Config.Rocks
	local pick = rocks[1]
	for _, r in rocks do
		if d >= r.From then
			pick = r
		end
	end
	return pick
end

---------------------------------------------------------------- GEAR
-- Power = damage each hit, Every = seconds between hits
Config.Tools = {
	{ Name = "Rusty Pick", Power = 1, Every = 0.34, Cost = 0, Kind = "Pick", Color = C(176, 120, 84) },
	{ Name = "Steel Pick", Power = 2.5, Every = 0.3, Cost = 120, Kind = "Pick", Color = C(190, 214, 235) },
	{ Name = "Jackhammer", Power = 3.4, Every = 0.17, Cost = 1500, Kind = "Drill", Color = C(255, 196, 40) },
	{ Name = "Turbo Drill", Power = 6.5, Every = 0.15, Cost = 9000, Kind = "Drill", Color = C(255, 92, 60) },
	{ Name = "Laser Cutter", Power = 13, Every = 0.13, Cost = 80000, Kind = "Laser", Color = C(90, 255, 200) },
	{ Name = "Sonic Hammer", Power = 62, Every = 0.32, Cost = 500000, Kind = "Pick", Color = C(120, 150, 255), Splash = 0.4 },
	{ Name = "Black Hole Drill", Power = 62, Every = 0.13, Cost = 3000000, Kind = "Laser", Color = C(170, 70, 255), Splash = 0.3 },
}
Config.Bags = {
	{ Name = "Lunch Bag", Size = 15, Cost = 0, Color = C(196, 150, 96) },
	{ Name = "School Bag", Size = 30, Cost = 60, Color = C(80, 160, 255) },
	{ Name = "Hiking Pack", Size = 60, Cost = 700, Color = C(92, 200, 96) },
	{ Name = "Ore Crate", Size = 120, Cost = 6000, Color = C(255, 160, 60) },
	{ Name = "Steel Tank", Size = 250, Cost = 40000, Color = C(180, 190, 210) },
	{ Name = "Rocket Pack", Size = 500, Cost = 250000, Color = C(255, 90, 110) },
	{ Name = "Pocket Dimension", Size = 1000, Cost = 1500000, Color = C(150, 90, 255) },
}
Config.Vaults = {
	{ Name = "Shoebox", Size = 50, Cost = 0 },
	{ Name = "Locker", Size = 150, Cost = 300 },
	{ Name = "Safe Room", Size = 400, Cost = 3000 },
	{ Name = "Bank Vault", Size = 1000, Cost = 25000 },
	{ Name = "Mega Vault", Size = 3000, Cost = 200000 },
}
Config.Gear = {
	{ Id = "Tool", List = Config.Tools, Title = "TOOL" },
	{ Id = "Bag", List = Config.Bags, Title = "BAG" },
	{ Id = "Vault", List = Config.Vaults, Title = "VAULT" },
}
-- weak spot: aim for it to hit harder and build a combo
Config.CritPower = 2.5
Config.ComboStep = 0.025
Config.ComboMax = 20
Config.ComboTime = 2.5
Config.MegaEvery = 8 -- this many yellow spots in a row = a MEGA HIT that smashes the blocks around too
Config.MegaPower = 2

-- what does this tool open up? (for the shop)
function Config.Opens(tool)
	local list = {}
	for _, o in Config.Ores do
		if o.Need == tool and not o.Drop and not o.World then
			table.insert(list, o.Name)
		end
	end
	return table.concat(list, " and ")
end

---------------------------------------------------------------- SMALLER MINES YOU CAN BUY
-- each one digs its ore into your vault, even while you are away (until the vault is full)
-- a side income: digging yourself always earns a lot more
Config.MineEvery = 20 -- seconds
Config.MineAway = 3600 -- while you are away, the crews work for up to an hour
Config.MineMax = 5 -- crew levels
Config.Mines = {
	{ Id = "Pete", Name = "Rusty Pete's Pit", Ore = "Copper", Make = 3, Cost = 1500 },
	{ Id = "Chip", Name = "Chip Canyon", Ore = "Silicon", Make = 3, Cost = 9000 },
	{ Id = "Volt", Name = "Battery Hills", Ore = "Lithium", Make = 3, Cost = 40000 },
	{ Id = "Gulch", Name = "Golden Gulch", Ore = "Gold", Make = 3, Cost = 200000 },
	{ Id = "Squish", Name = "Squish Springs", Ore = "Squishite", Make = 3, Cost = 1000000 },
}
function Config.MineCost(i, level) -- price of the next crew level (level 0 = buying the mine)
	return math.floor(Config.Mines[i].Cost * 1.6 ^ level / 100 + 0.5) * 100
end

-- DUE DILIGENCE: check a mine's books before you buy it. One line doesn't match its receipt (two digits got swapped).
-- Find it and the seller has to lower the price
Config.Audit = { Off = 0.2, Time = 25, Rest = 30, Lines = { "Pickaxes", "Lunch", "Helmets", "Lamps", "Trucks", "Rope", "Boots", "Snacks", "Rent", "Dynamite" } }
function Config.DealCost(d, i) -- what the next step costs you, with your discount
	local m = Config.Mines[i]
	local level = d.Mines[m.Id] or 0
	local cost = Config.MineCost(i, level)
	return level == 0 and d.Checked[m.Id] and math.floor(cost * (1 - Config.Audit.Off)) or cost
end

-- SELLING A MINE (a divestiture): the buyer's offer swings up and down. Shake hands while it's high.
-- The best offer is always less than you paid, so buying and selling in a loop never pays
Config.Buyer = { Low = 0.35, High = 0.75, Swing = 1.7, Wait = 12 }
function Config.MinePaid(d, i)
	local v = 0
	for level = 0, (d.Mines[Config.Mines[i].Id] or 0) - 1 do
		v += Config.MineCost(i, level)
	end
	return v
end
function Config.Offer(t) -- share of the full price, t seconds after the buyer sits down
	local k = 0.5 - 0.5 * math.cos(t / Config.Buyer.Swing * math.pi * 2)
	return Config.Buyer.Low + (Config.Buyer.High - Config.Buyer.Low) * k * k
end

---------------------------------------------------------------- GOING PUBLIC
-- the IPO checklist: things a real company needs before it can go public
function Config.TeamNeed(ipos)
	return math.min(ipos + 1, 12)
end
function Config.Ready(d)
	local team = 0
	for _, n in d.Staff do
		team += n
	end
	local list = {
		{ Id = "Value", Done = Config.Value(d) >= Config.Target(d.IPOs) },
		{ Id = "Books", Done = d.Books == true },
		{ Id = "Team", Done = team >= Config.TeamNeed(d.IPOs), Have = team },
		{ Id = "Profit", Done = d.LastNet > 0 },
	}
	local all = true
	for _, c in list do
		all = all and c.Done
	end
	return all, list
end
-- company value = money earned with this company + what your mines are worth
Config.Stages = {
	{ Name = "Garage Startup", Target = 1e5 },
	{ Name = "Small Company", Target = 1e6 },
	{ Name = "Big Company", Target = 1e7 },
	{ Name = "Giant Company", Target = 1e8 },
	{ Name = "Billion Dollar Company", Target = 1e9 },
}
function Config.Target(ipos)
	return 1e5 * 10 ^ ipos
end
function Config.StageName(ipos)
	return ipos >= #Config.Stages and "Legend" or Config.Stages[ipos + 1].Name
end
function Config.PriceBoost(ipos)
	return 2 ^ ipos -- everything sells for double after each bell
end
function Config.Value(d)
	local v = d.Earned
	for i, m in Config.Mines do
		for level = 0, (d.Mines[m.Id] or 0) - 1 do
			v += Config.MineCost(i, level)
		end
	end
	return v
end

---------------------------------------------------------------- YOUR TEAM
-- staff stay with you forever, even after the bell. Per = what each level adds
Config.StaffMax = 8
Config.Staff = {
	{ Id = "Trader", Name = "Trader", Job = "Everything sells for more", Per = 0.04, Color = C(70, 190, 90) },
	{ Id = "Foreman", Name = "Foreman", Job = "Your smaller mines dig more", Per = 0.1, Color = C(255, 160, 50) },
	{ Id = "Guard", Name = "Guard", Job = "You hit monsters harder", Per = 0.25, Color = C(90, 130, 255) },
	{ Id = "Scout", Name = "Scout", Job = "Chance to get double ore", Per = 0.04, Color = C(255, 110, 170) },
}
function Config.StaffCost(level)
	return math.floor(400 * 2.6 ^ level / 100 + 0.5) * 100
end
local perks = {}
for _, p in Config.Staff do
	perks[p.Id] = p.Per
end
function Config.Perk(d, id)
	return (d.Staff[id] or 0) * perks[id]
end
function Config.SellBoost(d)
	return Config.PriceBoost(d.IPOs) * (1 + Config.Perk(d, "Trader"))
end

---------------------------------------------------------------- YOUR COMPANY'S LOOK
-- names are picked from lists, so nobody can write anything nasty
Config.NameFirst = { "Mega", "Golden", "Turbo", "Lucky", "Sigma", "Cosmic", "Squishy", "Royal", "Secret", "Tiny", "Mighty", "Funky" }
Config.NameLast = { "Mining", "Rocks", "Diggers", "Holdings", "Capital", "Industries", "Drills", "Moles", "Gems", "Ventures", "Empire", "and Sons" }
Config.Paints = { C(255, 150, 70), C(84, 170, 255), C(150, 110, 255), C(255, 96, 130), C(70, 214, 170), C(255, 208, 64), C(60, 60, 80), C(245, 245, 250) }
Config.Mascots = {
	{ Id = "Pick", Name = "Pickaxe" },
	{ Id = "Duck", Name = "Duck" },
	{ Id = "Rocket", Name = "Rocket" },
	{ Id = "Gem", Name = "Diamond", Bells = 1 },
	{ Id = "Bear", Name = "Gold Bear", Bears = 1 },
	{ Id = "Crown", Name = "Crown", Bells = 3 },
}
function Config.HasMascot(d, m)
	return d.IPOs >= (m.Bells or 0) and d.Bears >= (m.Bears or 0)
end
function Config.CompanyName(d, owner)
	local first, last = Config.NameFirst[d.Design.First], Config.NameLast[d.Design.Last]
	return first and last and first .. " " .. last or owner .. "'s Mining Co."
end

---------------------------------------------------------------- MONSTERS
-- they live in caves under the ground, wear neckties, and get tougher with the rock around them
Config.Monsters = {
	{ Id = "Bear", Name = "Grumpy Bear", From = 0, Drop = "BearClaw", Hurt = 12, Fur = C(126, 82, 50), Suit = C(44, 60, 120), Tie = C(230, 60, 70) },
	{ Id = "Bull", Name = "Angry Bull", From = 12, Drop = "BullHorn", Hurt = 14, Fur = C(170, 60, 44), Suit = C(70, 70, 84), Tie = C(255, 208, 64) },
	{ Id = "Shark", Name = "Loan Shark", From = 24, Drop = "SharkTooth", Hurt = 16, Fur = C(108, 140, 170), Suit = C(30, 30, 44), Tie = C(90, 220, 110) },
	{ Id = "Wolf", Name = "Sneaky Wolf", From = 36, Drop = "WolfFang", Hurt = 18, Fur = C(120, 134, 160), Suit = C(64, 34, 96), Tie = C(120, 255, 170) },
	{ Id = "Unicorn", Name = "Rich Unicorn", From = 47, Drop = "UnicornHorn", Hurt = 20, Fur = C(250, 240, 255), Suit = C(255, 130, 200), Tie = C(255, 220, 70) },
	{ Id = "Alien", Name = "Alien Boss", World = 2, From = 0, Drop = "AlienEye", Hurt = 16, Fur = C(110, 220, 120), Suit = C(84, 60, 150), Tie = C(255, 120, 60) },
	{ Id = "Unicorn", Name = "Space Unicorn", World = 2, From = 36, Drop = "UnicornHorn", Hurt = 20, Fur = C(200, 190, 255), Suit = C(60, 40, 120), Tie = C(120, 255, 240) },
}
function Config.MonsterAt(depth, w)
	local pick
	for _, m in Config.Monsters do
		if (m.World or 1) == (w or 1) and depth >= m.From then
			pick = m
		end
	end
	return pick
end
-- the deeper you are, the more of them there are
function Config.CaveCount(depth)
	return math.min(6, 2 + depth // 10)
end
Config.Cave = { From = 4, Chance = 0.05, First = 0.2, Rest = 40, HP = 8 } -- HP = times the rock's own HP. Chance grows and Rest shrinks with depth
Config.Ambush = { From = 10, Chance = 0.012, PerLayer = 0.0005, Rest = 14 } -- one monster jumps out of the rock
Config.MobMax = 26
-- the BEAR MARKET: a giant bear crashes the prices until the whole server beats it
Config.Boss = {
	First = 300, Every = 480, Time = 90, Scale = 2.8, Pos = Vector3.new(0, 0, 64),
	Lives = 2, -- each player gets two tries. When everybody in the fight is out, the bear leaves
	HP = 80, PerPlayer = 110, -- health grows with the players on Earth, so one player can win and a full server still has a fight
	Hurt = 20, HurtPerPlayer = 2, HurtMax = 34,
	Miss = 0.25, -- hits that aren't on a yellow spot are weak...
	Dizzy = 4.5, -- ...except while the bear is dizzy, when every hit counts double
	Moves = { "Slam", "Throw", "Charge", "Ring", "Throw", "Rings", "Charge", "Dizzy" },
	Lane = 13, -- how wide it is when it charges. Dodge it and it bonks its head
	Bonk = 3, -- seconds of dizzy after that
	Ball = 2.9, BallHP = 2.5, BallHurts = 0.07, -- it throws bad news. Hit the ball in the air and it flies back
	Chunks = 5, -- it drops claws this many times during the fight
	Rest = 1.5, Warn = 1.25, Radius = 11, RingSpeed = 30, RingReach = 62,
	Down = 0.55, Bull = 2, BullTime = 60,
}
-- how far is a point from the outside of a part?
function Config.Gap(part, point)
	local p, h = part.CFrame:PointToObjectSpace(point), part.Size / 2
	return (p - Vector3.new(math.clamp(p.X, -h.X, h.X), math.clamp(p.Y, -h.Y, h.Y), math.clamp(p.Z, -h.Z, h.Z))).Magnitude
end

---------------------------------------------------------------- THE BIG DRILL
-- LEVERAGE: use the bank's money to do something you couldn't afford yourself. You put down a deposit, the bank lends you
-- the drill, and everything you dig pays back the loan first. After that it's all profit. The most you can lose is the deposit
Config.Drill = {
	Tool = 2, -- needs the Steel Pick
	Time = 20, Rest = 240,
	Deposit = 0.25,
	Bulk = 0.2, -- the bank buys everything at once, for a bulk price
	Speed = 24, Down = { 8, 8, 9.5, 11, 12.5, 14, 15.5 },
	Goal = { 0, 450, 3300, 7500, 16000, 31000, 48000 }, -- what you pay back, by tool
}
function Config.DrillGoal(d)
	local n = Config.Drill.Goal[d.Tool] * Config.SellBoost(d)
	return math.floor(n / 10 + 0.5) * 10
end

---------------------------------------------------------------- CRAFTING
-- VALUE ADDED: turn raw materials into something people pay more for. Good work earns more than the raw ore,
-- sloppy work earns less. What the materials were worth is the COST OF GOODS SOLD, and what's left is the GROSS MARGIN
Config.Gadgets = {
	{ Id = "Chime", Name = "Wind Chime", Tool = 1, Color = C(255, 140, 66), Parts = { { "Wood", 4 }, { "Copper", 6 } } },
	{ Id = "Robot", Name = "Robot Buddy", Tool = 2, Color = C(86, 196, 255), Parts = { { "Wood", 3 }, { "Copper", 4 }, { "Silicon", 4 } } },
	{ Id = "Phones", Name = "Golden Headphones", Tool = 4, Color = C(255, 212, 50), Parts = { { "Wood", 3 }, { "Lithium", 4 }, { "Gold", 3 } } },
}
Config.Gadget = {}
for _, g in Config.Gadgets do
	g.Base = 0 -- what the parts cost on a normal day
	for _, p in g.Parts do
		g.Base += Config.Ore[p[1] ].Price * p[2]
	end
	Config.Gadget[g.Id] = g
end
Config.Batch = { 1, 2, 4, 6, 10, 16, 24 } -- how many you make in one go, by bag
Config.Shelf = 6 -- finished batches you can keep
Config.FirstTry = 60 -- your very first gadget is never worse than this
Config.CraftWeights = { 0.4, 0.35, 0.25 } -- cut, glue, polish
function Config.Quality(q) -- 1 to 100. At 50 you only get back what the parts cost
	return q < 50 and 0.4 + 0.6 * q / 50 or 1 + (q - 50) / 50
end
function Config.GadgetPrice(id, q) -- for one, on a normal day
	return Config.Gadget[id].Base * Config.Quality(q)
end
function Config.Has(d, id)
	return (d.InBag[id] or 0) + (d.InVault[id] or 0)
end
function Config.CanMake(d, id)
	local n = Config.Batch[d.Bag]
	for _, p in Config.Gadget[id].Parts do
		n = math.min(n, Config.Has(d, p[1]) // p[2])
	end
	return n
end
function Config.Rank(q)
	return q >= 95 and "MASTERPIECE" or q >= 80 and "GREAT" or q >= 50 and "GOOD" or "SLOPPY"
end
-- trees to chop, a short walk from the pit
Config.Forest = { Id = "Forest", Name = "FOREST", Hint = "Chop wood", High = 22, Pos = Vector3.new(112, 0, 88), Color = C(92, 200, 92),
	HP = 7, Grow = 14, Wood = { 3, 5, 8, 14, 24, 40, 60 }, -- wood in each tree, by bag
	Trees = { { -11, -9 }, { 1, -12 }, { 12, -7 }, { -13, 4 }, { 0, 1 }, { 12, 7 }, { -5, 12 }, { 6, 13 } } }

---------------------------------------------------------------- THE BUBBLE
-- a market bubble: one price goes up and up, until it pops. Everybody can see how close it is
Config.Bubble = { First = 170, Every = 210, Time = 45, Top = 2.5, After = 0.7, AfterTime = 30, Pos = Vector3.new(0, 54, 0), Small = 5, Big = 23, Catch = 6 }
function Config.BubbleSize(u) -- u goes from 0 to 1. Faster and faster
	return u ^ 1.6
end

---------------------------------------------------------------- THE MARKET
-- prices drift around 1x. News pushes them. On their own they never go under Low, but a bear market can push them lower.
Config.Market = { Every = 3, NewsEvery = 40, Low = 0.7, History = 24 }
Config.DayLength = 240 -- seconds between company reports
Config.DayBonus = 0.05 -- investors add this much of your sales after a day with a profit
Config.News = {
	Copper = { Up = { "A new phone just came out! Everyone needs copper!", "Someone dropped 1 million phones in a pool!" }, Down = { "Phones are out, paper cups on a string are in." } },
	Silicon = { Up = { "Everyone is building AI robots! Silicon is flying!", "An AI ate all the chips. It wants more!" }, Down = { "The AI robots are taking a nap." } },
	Lithium = { Up = { "Electric go-karts are everywhere! Batteries sold out!", "Grandma just got an electric scooter!" }, Down = { "Someone found a really long extension cord." } },
	Gold = { Up = { "Golden toilets are trending. Seriously.", "A rapper just bought a gold hoodie!" }, Down = { "Pirates found too much gold." } },
	Squishite = { Up = { "Squishy toys went viral! Everyone wants one!", "The world's biggest squishy is being built!" }, Down = { "A cat popped the most famous squishy." } },
	FireOpal = { Up = { "Rocket race today! Fire Opal is hot!", "Somebody is cooking pizza with a rocket!" }, Down = { "It's raining. Rockets stay home today." } },
	Diamond = { Up = { "A dentist is making diamond teeth!", "Giant lasers are the new fireworks!" }, Down = { "Turns out some of those diamonds were ice." } },
	Aura = { Up = { "Plus one million aura! Everyone needs crystals!", "The coolest kid at school wears an Aura Crystal!" }, Down = { "Somebody tripped on stage. Minus aura." } },
	BearClaw = { Up = { "Claw necklaces are the hottest look this week!" }, Down = { "Everyone already has a claw necklace." } },
	BullHorn = { Up = { "Every soccer fan wants a loud horn!" }, Down = { "The neighbors asked everyone to stop honking." } },
	WolfFang = { Up = { "Vampire movies are back!" }, Down = { "Vampires switched to plastic teeth." } },
	SharkTooth = { Up = { "It's shark week! Everybody wants a tooth!" }, Down = { "The tooth fairy is out of money." } },
	UnicornHorn = { Up = { "Unicorn party hats sold out everywhere!" }, Down = { "Someone glued a cone on a horse." } },
	AlienEye = { Up = { "Alien soup is the new pizza!" }, Down = { "The soup blinked. Nobody wants it." } },
	MoonCheese = { Up = { "Moon pizza just opened! There's a long line!" }, Down = { "Mice landed on the Moon. Uh oh." } },
	Stardust = { Up = { "Glitter fight at the biggest school in the world!" }, Down = { "Moms everywhere banned glitter." } },
	AlienGoo = { Up = { "Alien slime videos are going viral!" }, Down = { "The slime got stuck in someone's hair." } },
	CosmicPearl = { Up = { "The Queen of Mars wants a new crown!" }, Down = { "The Queen of Mars likes hats now." } },
	BlackStar = { Up = { "Somebody built a time machine! It needs stars!" }, Down = { "The time machine only goes to yesterday." } },
	GoldenClaw = { Up = { "Museums are fighting over Golden Claws!" }, Down = { "The museum ran out of shelves." } },
}

---------------------------------------------------------------- COME BACK TOMORROW
-- three small jobs a day, and a gift that grows for every day in a row. Rewards grow with your company
Config.Jobs = {
	{ Id = "Dig", Text = "Dig %s blocks", Need = { 80, 150, 250 } },
	{ Id = "Sell", Text = "Sell %s ore", Need = { 60, 120, 250 } },
	{ Id = "Spot", Text = "Hit %s yellow spots", Need = { 60, 120, 200 } },
	{ Id = "Fight", Text = "Beat %s monsters", Need = { 4, 8, 12 } },
	{ Id = "Bear", Text = "Beat the market bear", Need = { 1 } },
	{ Id = "Cave", Text = "Find %s caves", Need = { 2, 3 } },
}
function Config.JobPay(ipos)
	return math.floor(Config.Target(ipos) * 0.008)
end
Config.GiftDays = 7
function Config.GiftPay(ipos, day)
	return math.floor(Config.Target(ipos) * 0.004 * math.min(day, Config.GiftDays))
end

---------------------------------------------------------------- PLACES
local V = Vector3.new
Config.Spawn = CFrame.lookAt(V(0, 4, 60), V(0, 4, 0))
Config.Lift = CFrame.lookAt(V(0, 4, 62), V(0, 4, 90))
function Config.LiftIn(w)
	return Config.Lift + Config.Worlds[w].Origin
end
Config.Pads = {
	{ Id = "Market", Name = "MARKET", Hint = "Sell your ore", Pos = V(0, 0, 80), Color = C(92, 214, 92) },
	{ Id = "Ride", Name = "GOLDEN CART", Hint = "Ride the market", Pos = V(-21, 0, 80), Color = C(255, 208, 64) },
	{ Id = "Work", Name = "WORKBENCH", Hint = "Make gadgets", Pos = V(21, 0, 80), Color = C(235, 160, 90) },
	{ Id = "Drill", Name = "THE BIG DRILL", Hint = "Borrow it from the bank", Pos = V(-72, 0, 80), Color = C(255, 120, 60) },
	{ Id = "Gear", Name = "GEAR SHOP", Hint = "Tools and bags", Pos = V(-42, 0, 80), Color = C(76, 170, 255) },
	{ Id = "Deals", Name = "DEALS", Hint = "Buy more mines", Pos = V(42, 0, 80), Color = C(255, 150, 50) },
	{ Id = "Bell", Name = "THE BELL", Hint = "Go public", Pos = V(0, 0, -68), Color = C(255, 208, 64) },
	{ Id = "Rocket", Name = "ROCKET", Hint = "Fly to the Moon", Pos = V(72, 0, 80), Color = C(200, 130, 255) },
	{ Id = "MoonMarket", Menu = "Market", Name = "MOON MARKET", Hint = "Sell your ore", Pos = V(1500, 0, 80), Color = C(92, 214, 92) },
	{ Id = "MoonRocket", Menu = "Rocket", Name = "ROCKET", Hint = "Fly home", Pos = V(1458, 0, 80), Color = C(200, 130, 255) },
}
Config.PadRadius = 8
Config.Pad = {}
for _, p in Config.Pads do
	Config.Pad[p.Id] = p
end
Config.BellStand = CFrame.lookAt(V(0, 6, -84), V(0, 6, 0))
-- where each company's building goes, facing the pit
Config.Plots = {}
for _, z in { -45, 0, 45 } do
	table.insert(Config.Plots, CFrame.lookAt(V(-98, 0, z), V(0, 0, z)))
	table.insert(Config.Plots, CFrame.lookAt(V(98, 0, z), V(0, 0, z)))
end
table.insert(Config.Plots, CFrame.lookAt(V(-52, 0, -98), V(-52, 0, 0)))
table.insert(Config.Plots, CFrame.lookAt(V(52, 0, -98), V(52, 0, 0)))

---------------------------------------------------------------- WORDS
local units = { { 1e12, "T" }, { 1e9, "B" }, { 1e6, "M" }, { 1e3, "K" } }
function Config.Num(n)
	n = math.floor(n + 0.5)
	if math.abs(n) < 10000 then
		local s = tostring(math.abs(n))
		if #s > 3 then
			s = s:sub(1, -4) .. "," .. s:sub(-3)
		end
		return (n < 0 and "-" or "") .. s
	end
	for _, u in units do
		if math.abs(n) >= u[1] then
			local v = math.floor(n / u[1] * 100) / 100 -- round down, so 999,999 never reads as 1M
			return (string.format(math.abs(v) >= 100 and "%.0f" or math.abs(v) >= 10 and "%.1f" or "%.2f", math.abs(v) >= 100 and math.floor(v) or v):gsub("(%.%d-)0+$", "%1"):gsub("%.$", "")) .. u[2]
		end
	end
	return tostring(n)
end
function Config.Money(n)
	return n < 0 and "-$" .. Config.Num(-n) or "$" .. Config.Num(n)
end
function Config.Count(bag)
	local n = 0
	for _, q in bag do
		n += q
	end
	return n
end

return Config
