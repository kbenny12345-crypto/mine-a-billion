-- The server is the boss: it checks every hit, holds the ore and hands out the money.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Config)
local Ride = require(ReplicatedStorage.Ride)
local PlayerData = require(script.Parent.PlayerData)
local Analytics = require(script.Parent.Analytics)
local Pit = require(script.Parent.Pit)
local Market = require(script.Parent.Market)
local Builder = require(script.Parent.Builder)
local Monsters = require(script.Parent.Monsters)

local Remotes = ReplicatedStorage.Remotes
local Tx = Enum.AnalyticsEconomyTransactionType
local sessions = {} -- [player] = temporary info for this visit
local slots = {} -- [plot] = player
local companies = Instance.new("Folder")
companies.Name = "Companies"
companies.Parent = workspace

Builder.Previews(ReplicatedStorage)

local function push(player, kind, info)
	Remotes.Push:FireClient(player, kind, info)
end

---------------------------------------------------------------- STATE
local function today()
	return os.time() // 86400
end
local function sendState(player)
	local s, d = sessions[player], PlayerData.Get(player)
	if not s or not d then
		return
	end
	s.Dirty = false
	local stats = player:FindFirstChild("leaderstats")
	if stats then
		stats.Cash.Value = math.floor(d.Cash)
		stats.Bells.Value = d.IPOs
	end
	local cap = Config.Bags[d.Bag].Size
	Builder.Pile(player.Character, math.min(1, Config.Count(d.InBag) / cap), s.PileColor)
	push(player, "State", {
		Cash = d.Cash,
		Earned = d.Earned,
		AllTime = d.AllTime,
		IPOs = d.IPOs,
		Tool = d.Tool,
		Bag = d.Bag,
		Vault = d.Vault,
		InBag = d.InBag,
		InVault = d.InVault,
		Mines = d.Mines,
		Staff = d.Staff,
		Design = d.Design,
		Bears = d.Bears,
		Moon = d.Moon,
		Checked = d.Checked,
		Books = d.Books,
		LastNet = d.LastNet,
		Rides = d.Rides,
		Drills = d.Drills,
		Crafts = d.Crafts,
		Gadgets = d.Gadgets,
		Jobs = d.Jobs.List,
		Streak = d.Streak,
		Gift = d.GiftDay < today(),
		Found = d.Found,
		Deepest = d.Deepest,
		Dug = d.Dug,
		Sold = d.Sold,
		Settings = d.Settings,
		Value = Config.Value(d),
	})
end
-- lots of blocks can break at once, so updates are bundled
local function changed(player)
	local s = sessions[player]
	if s and not s.Dirty then
		s.Dirty = true
		task.delay(0.12, sendState, player)
	end
end

local function money(player, amount, book, kind, sku)
	local s, d = sessions[player], PlayerData.Get(player)
	d.Cash += amount
	if amount > 0 then
		d.Earned += amount
		d.AllTime += amount
		s.Report.In[book] = (s.Report.In[book] or 0) + amount
	else
		s.Report.Out[book] = (s.Report.Out[book] or 0) - amount
	end
	if kind then
		Analytics.Money(player, amount, d.Cash, kind, sku)
	end
	changed(player)
end

local function newReport()
	return { In = {}, Out = {}, Start = os.clock() }
end

local function rootOf(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health > 0 then
		return character:FindFirstChild("HumanoidRootPart"), humanoid
	end
	return nil
end
local function at(player, pad)
	local root = rootOf(player)
	for _, p in Config.Pads do
		if root and (p.Menu or p.Id) == pad and (root.Position - p.Pos).Magnitude < Config.PadRadius + 8 then
			return true
		end
	end
	return false
end

---------------------------------------------------------------- DAILY JOBS
local function dealJobs(d) -- three new jobs every day
	if d.Jobs.Day == today() then
		return
	end
	local rng = Random.new()
	local pick = table.clone(Config.Jobs)
	rng:Shuffle(pick)
	d.Jobs = { Day = today(), List = {} }
	for i = 1, 3 do
		d.Jobs.List[i] = { Id = pick[i].Id, Need = pick[i].Need[rng:NextInteger(1, #pick[i].Need)], Have = 0, Paid = false }
	end
end
local function job(player, id, n)
	local d = PlayerData.Get(player)
	if not d or d.Sold < 2 then -- the jobs show up after your second sale
		return
	end
	for _, j in d.Jobs.List do
		if j.Id == id and j.Have < j.Need then
			j.Have = math.min(j.Need, j.Have + (n or 1))
			if j.Have >= j.Need then
				push(player, "JobDone", id)
			end
			changed(player)
		end
	end
end

---------------------------------------------------------------- LOOKS
local function dress(player)
	local character, d = player.Character, PlayerData.Get(player)
	if character and d then
		Builder.Tool(character, d.Tool)
		Builder.Bag(character, d.Bag)
		character:SetAttribute("ToolKind", Config.Tools[d.Tool].Kind)
	end
end
local function build(player)
	local s, d = sessions[player], PlayerData.Get(player)
	if s.Company then
		s.Company:Destroy()
	end
	s.Company = Builder.Company(Config.Plots[s.Slot], Config.CompanyName(d, player.DisplayName), d.IPOs, d.Mines, d.Design)
	s.Company:SetAttribute("Owner", player.UserId)
	for _, p in Config.Staff do -- your staff walk around outside
		s.Company:SetAttribute(p.Id, d.Staff[p.Id] or 0)
	end
	s.Company.Parent = companies
end

---------------------------------------------------------------- DIGGING
-- one swing: combo, power, and everybody sees it
local function swing(player, s, d, tool, crit, now)
	s.Hits -= 1
	if now - s.CritAt > Config.ComboTime then
		s.Combo, s.Crits = 0, 0
	end
	local damage = tool.Power * (1 + s.Combo * Config.ComboStep)
	if crit == true then
		damage *= Config.CritPower
		s.Combo = math.min(s.Combo + 1, Config.ComboMax)
		s.CritAt = now
		s.Crits += 1
		job(player, "Spot")
	end
	if now - s.SwingAt > 0.2 then
		s.SwingAt = now
		player.Character:SetAttribute("Swing", now)
	end
	return damage
end
local function rested(s, tool, now)
	-- a small allowance, so a hiccup in the internet doesn't eat your hits
	s.Hits = math.min(4, s.Hits + (now - s.HitAt) / (tool.Every * 0.92))
	s.HitAt = now
	return s.Hits >= 1
end

local function fight(player, id, crit)
	local s, d = sessions[player], PlayerData.Get(player)
	local root = rootOf(player)
	local mob = type(id) == "number" and Monsters.Get(id)
	if not s or not d or not root or s.Busy or not mob or Config.Gap(mob.Body, root.Position) > Config.Pit.Reach + 3 then
		return
	end
	if Monsters.Boss and (mob == Monsters.Boss or mob.Ball) and Monsters.Lives(player) <= 0 then
		return -- out of lives: cheer for the others
	end
	local tool, now = Config.Tools[d.Tool], os.clock()
	if mob.Tree and Config.Count(d.InBag) >= Config.Bags[d.Bag].Size then
		if now - s.FullAt > 1.5 then
			s.FullAt = now
			push(player, "Full")
		end
		return
	end
	if not rested(s, tool, now) then
		return
	end
	local damage = swing(player, s, d, tool, crit, now) * (1 + Config.Perk(d, "Guard"))
	if mob.Ball or mob.Tree then
		damage = damage / tool.Power * tool.Every * 3 -- every tool chops just as fast
	elseif mob == Monsters.Boss then -- every tool is equally good here, so new players can help too
		damage = damage / tool.Power * tool.Every * 3
		if mob.Dizzy then
			damage *= 2
		elseif crit ~= true then
			damage *= Config.Boss.Miss
		end
	end
	Monsters.Hit(player, mob, damage)
end

local function hit(player, key, crit)
	local s, d = sessions[player], PlayerData.Get(player)
	local root = rootOf(player)
	if not s or not d or not root or s.Busy or type(key) ~= "number" then
		return
	end
	local tool = Config.Tools[d.Tool]
	local now = os.clock()
	if not rested(s, tool, now) then
		return
	end
	local block = Pit.Block(key)
	if not block or (block.Part.Position - root.Position).Magnitude > Config.Pit.Reach + 7 then
		return
	end
	if not block.Boom and Config.Count(d.InBag) >= Config.Bags[d.Bag].Size then
		if now - s.FullAt > 1.5 then
			s.FullAt = now
			push(player, "Full")
		end
		return
	end
	local damage = swing(player, s, d, tool, crit, now)
	Analytics.Step(player, d, "First hit")
	-- every few yellow spots in a row: a MEGA HIT that cracks the neighbors too
	local mega = crit == true and s.Crits > 0 and s.Crits % Config.MegaEvery == 0
	if mega then
		damage *= Config.MegaPower
	end
	local splash = math.max(tool.Splash or 0, mega and 0.7 or 0)
	local around = splash > 0 and Pit.Around(block)
	Pit.Hit(player, block, damage)
	if around then
		for _, b in around do
			if not b.Boom and Config.Count(d.InBag) < Config.Bags[d.Bag].Size then
				Pit.Hit(player, b, damage * splash)
			end
		end
	end
end

Pit.CanBreak = function(player, block)
	local d = PlayerData.Get(player)
	return d ~= nil and d.Tool >= block.Need
end
Pit.OnBreak = function(player, block, position, byBoom)
	local s, d = sessions[player], PlayerData.Get(player)
	if not s or not d or s.Busy then
		return
	end
	d.Dug += 1
	job(player, "Dig")
	d.Deepest = math.max(d.Deepest, block.Depth + 1)
	local got, lost
	if not block.Boom then -- ore and plain rock both take up room in the bag
		local ore = block.Ore or Config.Ore[block.Rock]
		if Config.Count(d.InBag) < Config.Bags[d.Bag].Size then
			got = ore.Id
			local double = not ore.Rock and math.random() < Config.Perk(d, "Scout")
			d.InBag[ore.Id] = (d.InBag[ore.Id] or 0) + (double and 2 or 1)
			if double then
				push(player, "Double", ore.Id)
			end
			if not ore.Rock then
				s.PileColor = ore.Color
				if not d.Found[ore.Id] then
					d.Found[ore.Id] = true
					push(player, "NewOre", ore.Id)
				end
				Analytics.Step(player, d, "First ore")
			end
			if Config.Count(d.InBag) >= Config.Bags[d.Bag].Size then
				Analytics.Step(player, d, "Bag full")
				push(player, "BagFull")
			end
		else
			lost = true
		end
	end
	push(player, "Broke", { Ore = got, Lost = lost, At = position, Boom = byBoom })
	changed(player)
	-- sometimes the floor breaks open into a monster cave
	local C, A, now = Config.Cave, Config.Ambush, os.clock()
	local deep = block.Depth
	if byBoom or d.Tool < 2 then
		return
	elseif deep >= C.From and now > (s.CaveAt or 0) and math.random() < (d.Caves == 0 and C.First or C.Chance + deep * 0.001) then
		s.OpenCave(block)
	elseif deep >= A.From and now > (s.AmbushAt or 0) and math.random() < A.Chance + deep * A.PerLayer then
		s.AmbushAt = now + A.Rest
		local info = Monsters.Ambush(position, deep, block.World)
		if info then
			push(player, "Ambush", info.Name)
		end
	end
end
local function openCave(player, block)
	local s, d = sessions[player], PlayerData.Get(player)
	local floor = Pit.Cave(block)
	if floor then
		s.CaveAt = os.clock() + Config.Cave.Rest - block.Depth * 0.35
		s.AmbushAt = os.clock() + Config.Ambush.Rest
		d.Caves += 1
		job(player, "Cave")
		local info = Monsters.Cave(floor, block.Depth + 3, block.World)
		push(player, "Cave", info.Name)
	end
end
-- loot can overfill the bag a little, so a win is never wasted
local function loot(player, id, n, at)
	local d = PlayerData.Get(player)
	if not d or not sessions[player] or sessions[player].Busy then
		return
	end
	d.InBag[id] = (d.InBag[id] or 0) + n
	if not d.Found[id] then
		d.Found[id] = true
		push(player, "NewOre", id)
	end
	push(player, "Loot", { Ore = id, N = n, At = at })
	changed(player)
end
Monsters.OnKill = function(mob, at)
	for player in mob.By do
		loot(player, mob.Info.Drop, math.random(1, 2), at)
		job(player, "Fight")
	end
	Remotes.Push:FireAllClients("Poof", at)
end
-- a tree comes down: wood for everybody who chopped, and a new one grows
local function plant(i)
	local t = Config.Forest.Trees[i]
	Monsters.Tree(Config.Forest.Pos + Vector3.new(t[1], 0, t[2]), i)
end
Monsters.OnTimber = function(mob, at)
	for player in mob.By do
		local d = PlayerData.Get(player)
		if d and sessions[player] and not sessions[player].Busy then
			local n = math.min(Config.Forest.Wood[d.Bag], Config.Bags[d.Bag].Size - Config.Count(d.InBag))
			if n > 0 then
				d.InBag.Wood = (d.InBag.Wood or 0) + n
				push(player, "Loot", { Ore = "Wood", N = n, At = at })
				if Config.Count(d.InBag) >= Config.Bags[d.Bag].Size then
					push(player, "BagFull")
				end
				changed(player)
			end
		end
	end
	Remotes.Push:FireAllClients("Timber", at)
	task.delay(Config.Forest.Grow, plant, mob.Tree)
end
for i in Config.Forest.Trees do
	plant(i)
end
Monsters.OnHurt = function(player, amount, from)
	push(player, "Hurt", from)
end
Monsters.OnSlam = function(spots, warn)
	Remotes.Push:FireAllClients("Slam", { Spots = spots, Warn = warn })
end
Monsters.OnRing = function(from, speed, reach)
	Remotes.Push:FireAllClients("Ring", { From = from, Speed = speed, Reach = reach })
end
Monsters.OnCharge = function(info)
	Remotes.Push:FireAllClients("Charge", info)
end
Monsters.OnBonk = function(at)
	Remotes.Push:FireAllClients("Bonk", at)
end
Monsters.OnThrow = function(info)
	Remotes.Push:FireAllClients("Throw", info)
end
Monsters.OnReturn = function(player, info)
	info.UserId = player.UserId
	Remotes.Push:FireAllClients("Return", info)
	Analytics.Custom(player, "HitBack", 1)
end
Monsters.OnChunk = function(by) -- every fighter gets something, even if the bear gets away
	for player in by do
		loot(player, "BearClaw", 1, Config.Boss.Pos + Vector3.new(0, 9, 0))
	end
end
Pit.OnBoom = function(position)
	Remotes.Push:FireAllClients("Boom", position)
	for _, player in Players:GetPlayers() do
		local root, humanoid = rootOf(player)
		if root and (root.Position - position).Magnitude < (Config.Boom.Radius + 0.6) * Config.Pit.Size then
			humanoid:TakeDamage(Config.Boom.Hurt)
		end
	end
end

-- Fire Opal burns if you stand on it or lean on it
local TOUCH = { Vector3.new(0, -3.6, 0), Vector3.new(2, 0, 0), Vector3.new(-2, 0, 0), Vector3.new(0, 0, 2), Vector3.new(0, 0, -2) }
local function burn()
	local P = Config.Pit
	for _, player in Players:GetPlayers() do
		local root, humanoid = rootOf(player)
		if root and root.Position.Y < 0 then -- Fire Opal is only on Earth
			for _, off in TOUCH do
				local p = root.Position + off
				local x, d, z = math.floor(p.X / P.Size + P.N / 2), math.floor(-p.Y / P.Size), math.floor(p.Z / P.Size + P.N / 2)
				if x >= 0 and z >= 0 and d >= 0 and x < P.N and z < P.N then
					local b = Pit.Block(Config.Key(x, d, z))
					if b and b.Ore and b.Ore.Hot then
						humanoid:TakeDamage(9)
						push(player, "Burn")
						break
					end
				end
			end
		end
	end
end

local function lift(player)
	local root = rootOf(player)
	local world = sessions[player] and sessions[player].World or 1
	if root then
		root.AssemblyLinearVelocity = Vector3.zero
		local side = Monsters.Boss and world == 1 and (math.random() < 0.5 and -30 or 30) or 0 -- not on top of the bear
		player.Character:PivotTo(Config.LiftIn(world) * CFrame.new(side + math.random(-6, 6), 0, 0))
	end
end

local function refill(why, world)
	local function tell(text)
		for player, s in sessions do
			if s.World == world then
				push(player, "Toast", text)
			end
		end
	end
	tell(why)
	task.wait(8)
	for player, s in sessions do
		local root = rootOf(player)
		if s.Drill and world == 1 then
			s.Drill.Ends = 0
			s.Drill.Fair = true -- not your fault, so it can't cost you
		end
		if s.World == world and root and root.Position.Y < 1 then
			lift(player)
		end
	end
	Monsters.Clear(world)
	Pit.Fill(world)
	tell("Fresh pit! Dig in!")
end

---------------------------------------------------------------- THINGS A PLAYER CAN ASK FOR
local Actions = {}

-- sell one kind of ore, or "All", from the bag and the vault
local function sellOre(player, which, extra)
	local d = PlayerData.Get(player)
	local boost, total, count = Config.SellBoost(d) * (extra or 1), 0, 0
	for _, o in Config.Ores do
		if which == "All" or which == o.Id then
			local n = (d.InBag[o.Id] or 0) + (d.InVault[o.Id] or 0)
			if n > 0 then
				total += n * Market.Price(o.Id) * boost
				count += n
				d.InBag[o.Id], d.InVault[o.Id] = nil, nil
			end
		end
	end
	if count == 0 then
		return false
	end
	total = math.floor(total + 0.5)
	d.Sold += 1
	job(player, "Sell", count)
	money(player, total, "Ore", Tx.Gameplay, "Ore")
	Analytics.Step(player, d, "First sale")
	return { Money = total, Count = count }
end
-- finished gadgets sell by quality. i = one batch, or nil for all of them
local function sellGadgets(player, i)
	local d = PlayerData.Get(player)
	local total, count = 0, 0
	for k = #d.Gadgets, 1, -1 do
		if not i or i == k then
			local g = d.Gadgets[k]
			total += Config.GadgetPrice(g.Id, g.Q) * g.N
			count += g.N
			table.remove(d.Gadgets, k)
		end
	end
	if count == 0 then
		return false
	end
	total = math.floor(total * Config.SellBoost(d) * Market.Mood + 0.5)
	d.Sold += 1
	money(player, total, "Gadgets", Tx.Gameplay, "Gadget")
	return { Money = total, Count = count }
end
function Actions.Sell(player, which)
	if not at(player, "Market") then
		return false
	end
	local ore = sellOre(player, which)
	local made = which == "All" and sessions[player].World == 1 and sellGadgets(player)
	if ore and made then
		return { Money = ore.Money + made.Money, Count = ore.Count + made.Count }
	end
	return ore or made
end
function Actions.SellGadget(player, i)
	return type(i) == "number" and at(player, "Market") and sessions[player].World == 1 and sellGadgets(player, i)
end

-- THE WORKBENCH: take the parts, play the three steps, get a batch with a quality from 1 to 100
local function endCraft(player, scores)
	local s, d = sessions[player], PlayerData.Get(player)
	local c = s and s.Craft
	if not c or not d then
		return false
	end
	s.Craft = nil
	if c.Shield then
		c.Shield:Destroy()
	end
	if not scores then -- it never got finished, so the parts go back
		for place, list in c.Used do
			for id, n in list do
				d[place][id] = (d[place][id] or 0) + n
			end
		end
		changed(player)
		return false
	end
	local q = 0
	for i, weight in Config.CraftWeights do
		local v = scores[i]
		q += (type(v) == "number" and v == v and math.clamp(v, 0, 1) or 0) * weight
	end
	q = math.clamp(math.floor(q * 100 + 0.5), 1, 100)
	local first = d.Crafts == 0 and q < Config.FirstTry
	if first then
		q = Config.FirstTry
	end
	d.Crafts += 1
	table.insert(d.Gadgets, { Id = c.Id, Q = q, N = c.N })
	Analytics.Custom(player, "CraftQuality", q)
	changed(player)
	return { Q = q, N = c.N, First = first, Cost = c.Cost, Price = Config.GadgetPrice(c.Id, q) * c.N * Config.SellBoost(d) * Market.Mood }
end
function Actions.Craft(player, id)
	local s, d = sessions[player], PlayerData.Get(player)
	local g = type(id) == "string" and Config.Gadget[id]
	if not g or s.Craft or s.World ~= 1 or not rootOf(player) or not at(player, "Work") or d.Sold < 1 or d.Tool < g.Tool or #d.Gadgets >= Config.Shelf then
		return false
	end
	local n = Config.CanMake(d, id)
	if n < 1 then
		return false
	end
	local used, cost = { InBag = {}, InVault = {} }, 0
	for _, p in g.Parts do
		local ore, need = p[1], p[2] * n
		cost += need * Market.Price(ore) * Config.SellBoost(d)
		for _, place in { "InBag", "InVault" } do
			local take = math.min(need, d[place][ore] or 0)
			if take > 0 then
				d[place][ore] = d[place][ore] > take and d[place][ore] - take or nil
				used[place][ore] = take
				need -= take
			end
		end
	end
	local shield = Instance.new("ForceField")
	shield.Visible = false
	shield.Parent = player.Character
	local craft = { Id = id, N = n, Cost = cost, Used = used, Start = os.clock(), Shield = shield }
	s.Craft = craft
	changed(player)
	task.delay(75, function()
		if sessions[player] == s and s.Craft == craft then
			endCraft(player)
		end
	end)
	return { N = n }
end
function Actions.CraftDone(player, scores)
	local c = sessions[player].Craft
	if not c or type(scores) ~= "table" then
		return false
	end
	return endCraft(player, os.clock() - c.Start > 4 and scores or {})
end

-- RIDE THE MARKET: ride the price chart and jump off. The higher you jump, the better the price
local riders = 0
workspace:SetAttribute("RideSeed", math.random(1, 1e6))
local function endRide(player, t)
	local s = sessions[player]
	local ride = s and s.Ride
	if not ride then
		return false
	end
	s.Ride = nil
	riders -= 1
	local character, d = player.Character, PlayerData.Get(player)
	Builder.Unwear(character, "Cart")
	if not d then
		return false
	end
	local now = os.clock() - ride.Start
	if t then
		-- the player's own clock runs a little behind ours, but never by much
		if t > now + 0.1 or t < now - 1 then
			t = now
		end
		Builder.Chute(character)
		task.delay(9, Builder.Unwear, character, "Chute")
	end
	local _, _, high = Ride.At(ride.Track, t or now) -- stay on until the end and you sell at the bottom
	local mult = Ride.Mult(high)
	local practice = d.Rides == 0
	if practice then
		mult = math.max(1, mult)
	end
	for _, other in sessions do
		if other.Busy then -- somebody's bell cut the ride short, so that never costs you
			mult = math.max(1, mult)
		end
	end
	local r = sellOre(player, "All", mult)
	if not r then
		return false
	end
	d.Rides += 1
	r.Mult, r.Perfect, r.Practice = mult, high >= Ride.Perfect, practice
	Analytics.Custom(player, "RideMarket", mult)
	local root = rootOf(player)
	if t and root then
		Remotes.Push:FireAllClients("Jump", { At = root.Position, Money = r.Money, Mult = mult, Perfect = r.Perfect, UserId = player.UserId, Name = player.DisplayName })
	end
	return r
end
function Actions.Ride(player)
	local s, d = sessions[player], PlayerData.Get(player)
	local _, humanoid = rootOf(player)
	if not (at(player, "Market") or at(player, "Ride")) or s.World ~= 1 or d.Sold < 1 or not humanoid or Config.Count(d.InBag) + Config.Count(d.InVault) == 0 then
		return false
	end
	local seed = workspace:GetAttribute("RideSeed")
	local ride = { Start = os.clock(), Track = Ride.Build(seed) }
	s.Ride = ride
	riders += 1
	Builder.Unwear(player.Character, "Chute")
	Builder.Cart(player.Character, s.PileColor)
	task.delay(ride.Track.Total + 3, function() -- never leave anybody up there
		if sessions[player] and sessions[player].Ride == ride then
			endRide(player)
		end
	end)
	return seed
end
function Actions.RideEnd(player, t)
	return endRide(player, type(t) == "number" and t == t and t or nil)
end
function Actions.ChuteOff(player)
	Builder.Unwear(player.Character, "Chute")
	return true
end
task.spawn(function()
	while true do
		task.wait(Ride.Every)
		while riders > 0 do
			task.wait(1)
		end
		workspace:SetAttribute("RideSeed", math.random(1, 1e6))
	end
end)

-- THE BIG DRILL: borrow it, dig like crazy for 20 seconds, and pay back the loan out of what you dug
local function endDrill(player, s, drill)
	if s.Drill ~= drill then
		return
	end
	s.Drill = nil
	local d, character = PlayerData.Get(player), player.Character
	Builder.Unwear(character, "Drill")
	if drill.Shield then
		drill.Shield:Destroy()
	end
	if not d or not sessions[player] then
		return
	end
	local cargo = math.floor(drill.Cargo + 0.5)
	local net = math.max(cargo - drill.Goal, drill.Fair and 0 or -drill.Deposit)
	local back = drill.Deposit + net
	if back > 0 then
		-- getting your own deposit back isn't income
		local own = math.min(back, drill.Deposit)
		d.Earned -= own
		d.AllTime -= own
		money(player, back, "Big drill", Tx.Gameplay, "BigDrill")
	end
	d.Drills += 1
	Analytics.Custom(player, "BigDrill", net / drill.Goal)
	push(player, "DrillDone", { Cargo = cargo, Goal = drill.Goal, Net = net, Blocks = drill.N })
	lift(player)
	changed(player)
end
function Actions.Drill(player)
	local s, d = sessions[player], PlayerData.Get(player)
	local D, P = Config.Drill, Config.Pit
	local root = rootOf(player)
	local now = os.clock()
	local goal = Config.DrillGoal(d)
	local deposit = math.floor(goal * D.Deposit)
	if not root or s.World ~= 1 or not at(player, "Drill") or d.Tool < D.Tool or now < (s.DrillAt or 0) or d.Cash < deposit then
		return false
	end
	s.DrillAt = now + D.Rest
	player:SetAttribute("DrillReady", workspace:GetServerTimeNow() + D.Rest)
	money(player, -deposit, "Big drill", Tx.Shop, "BigDrill")
	-- start where the least has been dug
	local bestX, bestZ, least = 8, 8, math.huge
	for _ = 1, 14 do
		local x, z, n = math.random(2, P.N - 3), math.random(2, P.N - 3), 0
		for k = 0, 24 do
			n += Pit.Open(Config.Key(x, k, z)) and 1 or 0
			n += Pit.Open(Config.Key(x + 1, k, z + 1)) and 0.5 or 0
		end
		if n < least then
			bestX, bestZ, least = x, z, n
		end
	end
	local character = player.Character
	local shield = Instance.new("ForceField")
	shield.Visible = false
	shield.Parent = character
	local drill = { Goal = goal, Deposit = deposit, Cargo = 0, N = 0, Ends = now + D.Time + 0.8, Shield = shield }
	s.Drill = drill
	Builder.Drill(character)
	root.AssemblyLinearVelocity = Vector3.zero
	character:PivotTo(CFrame.new(Config.CellPos(bestX, 0, bestZ, 1) + Vector3.new(0, 12, 0)))
	local need = math.min(d.Tool + 1, #Config.Tools)
	local boost = Config.SellBoost(d) * D.Bulk
	task.spawn(function()
		while sessions[player] and s.Drill == drill and os.clock() < drill.Ends do
			local r = rootOf(player)
			local p = r and r.Position
			if p and p.Y < 14 and p.Y > -P.Depth * P.Size then
				local got, top = 0, nil
				local cx, cz = math.floor(p.X / P.Size + P.N / 2), math.floor(p.Z / P.Size + P.N / 2)
				for k = math.floor(-(p.Y + 3) / P.Size), math.floor(-(p.Y - 5) / P.Size) do
					for x = cx - 1, cx + 1 do
						for z = cz - 1, cz + 1 do
							if x >= 0 and z >= 0 and k >= 0 and x < P.N and z < P.N and k < P.Depth then
								local c = Config.CellPos(x, k, z, 1)
								local gx, gz = math.max(0, math.abs(p.X - c.X) - P.Size / 2), math.max(0, math.abs(p.Z - c.Z) - P.Size / 2)
								if gx * gx + gz * gz < 16 then
									local id = Pit.Smash(Config.Key(x, k, z), need)
									if id then
										drill.N += 1
										got += Market.Price(id) / Market.Mood * boost
										local o = Config.Ore[id]
										if not top or o.Price > top.Price then
											top = o
										end
									end
								end
							end
						end
					end
				end
				if top then
					drill.Cargo += got
					push(player, "Cargo", { Cargo = drill.Cargo, Got = got, Ore = top.Id })
				end
			end
			task.wait(0.07)
		end
		endDrill(player, s, drill)
	end)
	return { Goal = goal, Deposit = deposit, Time = D.Time, Down = D.Down[d.Tool] }
end

-- THE BUBBLE: everybody can catch a few pieces when it pops
function Actions.Catch(player)
	local s = sessions[player]
	local c = s.Catch
	if not c or c.Left <= 0 or os.clock() > c.Ends then
		return false
	end
	c.Left -= 1
	loot(player, c.Ore, 1, rootOf(player) and rootOf(player).Position or Vector3.zero)
	return true
end
local function bubble(ore)
	if Market.Bubble or Monsters.Boss or Market.Mood ~= 1 then
		return false
	end
	Market.Blow(ore)
	Remotes.Push:FireAllClients("Bubble", { Ore = ore, Time = Config.Bubble.Time })
	local ends = os.clock() + Config.Bubble.Time
	while os.clock() < ends do
		task.wait(0.5)
		Remotes.Push:FireAllClients("Market", Market.View())
	end
	Market.Pop()
	for _, s in sessions do
		s.Catch = s.World == 1 and { Ore = ore, Left = Config.Bubble.Catch, Ends = os.clock() + 25 } or nil
	end
	Remotes.Push:FireAllClients("Pop", { Ore = ore })
	Remotes.Push:FireAllClients("Market", Market.View())
	return true
end
task.spawn(function()
	task.wait(Config.Bubble.First)
	while true do
		-- an ore that somebody here has already dug up
		local options, quiet = {}, true
		for player, s in sessions do
			local d = PlayerData.Get(player)
			quiet = quiet and not s.Busy
			if d and d.Sold >= 3 then
				for id in d.Found do
					local o = Config.Ore[id]
					if o and not o.Drop and not o.World then
						table.insert(options, id)
					end
				end
			end
		end
		if quiet and #options > 0 and bubble(options[math.random(1, #options)]) then
			task.wait(Config.Bubble.Every)
		else
			task.wait(5)
		end
	end
end)

-- keep the ore in the vault and wait for a better price
function Actions.Hold(player)
	local d = PlayerData.Get(player)
	if not at(player, "Market") then
		return false
	end
	local space, moved = Config.Vaults[d.Vault].Size - Config.Count(d.InVault), 0
	for i = #Config.Ores, 1, -1 do -- the most precious ore first
		local id = Config.Ores[i].Id
		local n = Config.Ores[i].Rock and 0 or math.min(d.InBag[id] or 0, space)
		if n > 0 then
			d.InBag[id] = d.InBag[id] > n and d.InBag[id] - n or nil
			d.InVault[id] = (d.InVault[id] or 0) + n
			space -= n
			moved += n
		end
	end
	if moved > 0 then
		Analytics.Step(player, d, "Held ore in the vault")
		changed(player)
	end
	return moved > 0 and moved or false
end

function Actions.Buy(player, id)
	local d = PlayerData.Get(player)
	for _, g in Config.Gear do
		if g.Id == id then
			local nextUp = g.List[d[id] + 1]
			if not at(player, "Gear") or not nextUp or d.Cash < nextUp.Cost then
				return false
			end
			d[id] += 1
			money(player, -nextUp.Cost, "Gear", Tx.Shop, nextUp.Name)
			Analytics.Step(player, d, "Bought first gear")
			dress(player)
			return true
		end
	end
	return false
end

function Actions.BuyMine(player, i)
	local d = PlayerData.Get(player)
	local m = type(i) == "number" and Config.Mines[i]
	if not m or not at(player, "Deals") then
		return false
	end
	local level = d.Mines[m.Id] or 0
	local cost = Config.DealCost(d, i)
	if level >= Config.MineMax or d.Cash < cost then
		return false
	end
	d.Mines[m.Id] = level + 1
	d.Found[m.Ore] = true
	money(player, -cost, "Mines", Tx.Shop, m.Name)
	Analytics.Step(player, d, "Bought a mine")
	build(player)
	return true
end

-- open the books of a mine you don't own yet
function Actions.Audit(player, i)
	local s, d = sessions[player], PlayerData.Get(player)
	local own = i == 0 -- your own books, for the IPO checklist
	local m = type(i) == "number" and Config.Mines[i]
	local now = os.clock()
	if now < (s.AuditAt or 0) then
		return false
	elseif own then
		if d.Books or not at(player, "Bell") then
			return false
		end
	elseif not m or not at(player, "Deals") or d.Mines[m.Id] or d.Checked[m.Id] then
		return false
	end
	s.AuditAt = now + Config.Audit.Rest
	local rng = Random.new()
	local names = table.clone(Config.Audit.Lines)
	rng:Shuffle(names)
	local lines = {}
	for k = 1, math.min(6, 3 + i) do
		-- three digits, all different, so a swap always shows
		local a = rng:NextInteger(1, 9)
		local b = (a + rng:NextInteger(1, 8)) % 9 + 1
		b = b == a and a % 9 + 1 or b
		local c = rng:NextInteger(1, 9)
		while c == a or c == b do
			c = c % 9 + 1
		end
		lines[k] = { Name = names[k], Receipt = a * 100 + b * 10 + c, Book = a * 100 + b * 10 + c, Digits = { a, b, c } }
	end
	local wrong = rng:NextInteger(1, #lines)
	local n = lines[wrong].Digits
	lines[wrong].Book = rng:NextNumber() < 0.5 and n[2] * 100 + n[1] * 10 + n[3] or n[1] * 100 + n[3] * 10 + n[2]
	s.Audit = { Mine = m and m.Id, Own = own, Wrong = wrong, Ends = now + Config.Audit.Time + 2 }
	for _, line in lines do
		line.Digits = nil
	end
	return lines
end
function Actions.AuditPick(player, k)
	local s, d = sessions[player], PlayerData.Get(player)
	local a = s.Audit
	s.Audit = nil -- one try
	if not a or os.clock() > a.Ends or k ~= a.Wrong then
		return false
	end
	if a.Own then
		d.Books = true
	else
		d.Checked[a.Mine] = true
	end
	Analytics.Custom(player, "FoundMistake", 1)
	changed(player)
	return true
end

-- sell a mine you own. The buyer sits down, the offer swings, and you shake hands on it
function Actions.Buyer(player, i)
	local s, d = sessions[player], PlayerData.Get(player)
	local m = type(i) == "number" and Config.Mines[i]
	if not m or not at(player, "Deals") or not d.Mines[m.Id] then
		return false
	end
	s.Buyer = { Mine = i, Start = os.clock() }
	return true
end
function Actions.SellMine(player, t)
	local s, d = sessions[player], PlayerData.Get(player)
	local b = s.Buyer
	s.Buyer = nil
	local now = b and os.clock() - b.Start
	if not b or type(t) ~= "number" or t ~= t or now > Config.Buyer.Wait + 2 then
		return false
	end
	if t > now + 0.1 or t < now - 1 then
		t = now
	end
	local m = Config.Mines[b.Mine]
	local pay = math.floor(Config.MinePaid(d, b.Mine) * Config.Offer(t))
	if pay <= 0 then
		return false
	end
	d.Mines[m.Id], d.Checked[m.Id] = nil, nil
	-- this is cash for something you owned, not money you earned, so it doesn't count toward the bell
	d.Earned -= pay
	d.AllTime -= pay
	money(player, pay, "Mine sale", Tx.Shop, m.Name)
	Analytics.Custom(player, "SoldMine", b.Mine)
	build(player)
	return pay
end

function Actions.Hire(player, i)
	local d = PlayerData.Get(player)
	local p = type(i) == "number" and Config.Staff[i]
	local level = p and (d.Staff[p.Id] or 0)
	if not p or level >= Config.StaffMax or d.Cash < Config.StaffCost(level) then
		return false
	end
	d.Staff[p.Id] = level + 1
	money(player, -Config.StaffCost(level), "Team", Tx.Shop, p.Name)
	build(player)
	return true
end

local looks = { First = #Config.NameFirst, Last = #Config.NameLast, Paint = #Config.Paints, Mascot = #Config.Mascots }
function Actions.Design(player, what, value)
	local s, d = sessions[player], PlayerData.Get(player)
	if type(what) ~= "string" or not looks[what] or type(value) ~= "number" or value % 1 ~= 0 or value < 1 or value > looks[what] then
		return false
	end
	if what == "Mascot" and not Config.HasMascot(d, Config.Mascots[value]) then
		return false
	end
	d.Design[what] = value
	-- both halves of the name are set together the first time
	d.Design.First, d.Design.Last = math.max(d.Design.First, (what == "First" or what == "Last") and 1 or 0), math.max(d.Design.Last, (what == "First" or what == "Last") and 1 or 0)
	changed(player)
	if not s.Rebuild then -- tapping fast only rebuilds once
		s.Rebuild = true
		task.delay(0.4, function()
			s.Rebuild = false
			if sessions[player] == s and not s.Busy then
				build(player)
			end
		end)
	end
	return true
end

-- the rocket: Earth to Moon and back
function Actions.Fly(player)
	local s, d = sessions[player], PlayerData.Get(player)
	if not at(player, "Rocket") then
		return false
	end
	local to = s.World == 1 and 2 or 1
	if d.IPOs < Config.Worlds[to].Bells then
		return false
	end
	s.World = to
	if to == 2 and not d.Moon then
		d.Moon = true
		Analytics.Custom(player, "FirstMoonTrip", d.IPOs)
	end
	lift(player)
	changed(player)
	return to
end

function Actions.JobPay(player, i)
	local d = PlayerData.Get(player)
	local j = type(i) == "number" and d.Jobs.List[i]
	if not j or j.Paid or j.Have < j.Need then
		return false
	end
	j.Paid = true
	local pay = Config.JobPay(d.IPOs)
	money(player, pay, "Jobs", Tx.Gameplay, "Job")
	return pay
end

function Actions.Gift(player)
	local d = PlayerData.Get(player)
	if d.GiftDay >= today() then
		return false
	end
	d.Streak = d.GiftDay == today() - 1 and d.Streak + 1 or 1 -- miss a day and it starts again
	d.GiftDay = today()
	local pay = Config.GiftPay(d.IPOs, d.Streak)
	money(player, pay, "Gift", Tx.Gameplay, "DailyGift")
	Analytics.Custom(player, "GiftStreak", d.Streak)
	return pay
end

function Actions.Lift(player)
	local s, d = sessions[player], PlayerData.Get(player)
	if s.Busy or os.clock() - s.LiftAt < 1.5 then
		return false
	end
	s.LiftAt = os.clock()
	lift(player)
	if Config.Count(d.InBag) > 0 then
		Analytics.Step(player, d, "Back on the surface")
	end
	return true
end

-- RING THE BELL: the whole server watches your company go public. You start over with double prices, for good.
function Actions.Bell(player)
	local s, d = sessions[player], PlayerData.Get(player)
	local value = Config.Value(d)
	local root = rootOf(player)
	if s.Busy or not root or not at(player, "Bell") or not Config.Ready(d) then
		return false
	end
	s.Busy = true
	local name = Config.StageName(d.IPOs)
	d.IPOs += 1
	d.Cash, d.Earned = 0, 0
	d.Tool, d.Bag, d.Vault = 1, 1, 1
	d.InBag, d.InVault, d.Mines, d.Checked, d.Gadgets = {}, {}, {}, {}, {}
	d.Books, d.LastNet = false, 0 -- a new checklist for the next bell
	s.Report = newReport()
	Analytics.Step(player, d, d.IPOs == 1 and "Went public" or "Went public twice")
	Analytics.Custom(player, "IPO", d.IPOs)
	task.spawn(PlayerData.Save, player) -- too big a moment to lose
	root.Anchored = true
	player.Character:PivotTo(Config.BellStand)
	Remotes.Push:FireAllClients("Bell", { UserId = player.UserId, Name = player.DisplayName, Company = Config.CompanyName(d, player.DisplayName), Value = value, Stage = name, IPOs = d.IPOs })
	task.delay(11, function()
		if not sessions[player] then
			return
		end
		s.Busy = false
		if root.Parent then
			root.Anchored = false
		end
		build(player)
		dress(player)
		sendState(player)
	end)
	return true
end

local settingsAllowed = { Click = "string", Music = "boolean", Vibe = "string", SongRegular = "number", SongDusk = "number" }
function Actions.Setting(player, name, value)
	if settingsAllowed[name] and type(value) == settingsAllowed[name] and (type(value) ~= "string" or #value < 20) and value == value then
		PlayerData.Get(player).Settings[name] = value
		changed(player)
		return true
	end
	return false
end

if RunService:IsStudio() then -- test buttons: they don't exist in the published game
	function Actions.TestCash(player, amount)
		money(player, amount, "Test money")
		return true
	end
	function Actions.TestNews(_, ore, up)
		Market.Headline({}, ore, up)
		return true
	end
	function Actions.TestBear()
		Monsters.StartBear()
		return true
	end
	function Actions.TestDrill(player) -- no waiting for the bank
		sessions[player].DrillAt = 0
		player:SetAttribute("DrillReady", nil)
		changed(player)
		return true
	end
	function Actions.TestParts(player) -- everything you need for one of each
		local d = PlayerData.Get(player)
		for _, g in Config.Gadgets do
			for _, p in g.Parts do
				d.InBag[p[1] ] = (d.InBag[p[1] ] or 0) + p[2]
			end
		end
		d.Sold = math.max(1, d.Sold)
		changed(player)
		return true
	end
	function Actions.TestBubble(_, ore)
		task.spawn(bubble, ore or "Copper")
		return true
	end
	function Actions.TestCave(player)
		local root = rootOf(player)
		for _, part in root and workspace:GetPartBoundsInRadius(root.Position, 9) or {} do
			local block = Pit.Block(tonumber(part.Name))
			if block and part.Position.Y < root.Position.Y - 3 then
				openCave(player, block)
				Pit.Hit(player, block, 1e9)
				return true
			end
		end
		return false
	end
	function Actions.TestMobs(player) -- one of each kind, in front of you
		local at = rootOf(player).CFrame
		for i, depth in { 0, 12, 24, 36, 47 } do
			Monsters.Ambush((at * CFrame.new(-14 + i * 5, 0, -11)).Position, depth, 1)
		end
		return true
	end
	function Actions.TestOre(player) -- a full bag of nice things
		local d = PlayerData.Get(player)
		d.InBag = { Copper = 6, Silicon = 5, Gold = 4 }
		d.Sold = math.max(2, d.Sold)
		changed(player)
		return true
	end
	function Actions.TestDay(player) -- pretend it's tomorrow and the jobs are done
		local d = PlayerData.Get(player)
		d.GiftDay, d.Streak = today() - 1, 2
		d.LastNet = 500
		for _, j in d.Jobs.List do
			j.Have = j.Need
		end
		changed(player)
		return true
	end
	function Actions.TestMoon(player)
		local d = PlayerData.Get(player)
		d.IPOs = math.max(1, d.IPOs)
		sessions[player].World = 2
		d.Tool = math.max(3, d.Tool)
		dress(player)
		lift(player)
		changed(player)
		return true
	end
	function Actions.TestTool(player)
		local d = PlayerData.Get(player)
		d.Tool = d.Tool % #Config.Tools + 1
		dress(player)
		changed(player)
		return true
	end
	function Actions.TestRefill(player)
		task.spawn(refill, "Test: the pit refills in 8 seconds!", sessions[player].World)
		return true
	end
end

Remotes.Action.OnServerInvoke = function(player, name, ...)
	if type(name) ~= "string" or not Actions[name] or not sessions[player] or not PlayerData.Get(player) then
		return false
	end
	local s = sessions[player]
	if s.Busy or s.Craft and name ~= "CraftDone" and name ~= "Setting" or s.Drill and name ~= "Setting" or s.Ride and name ~= "RideEnd" and name ~= "Setting" then
		return false
	end
	if name:sub(1, 4) == "Test" then
		PlayerData.StopSaving(player)
	end
	return Actions[name](player, ...)
end
Remotes.Signal.OnServerEvent:Connect(function(player, name, ...)
	if name == "Hit" then
		hit(player, ...)
	elseif name == "Fight" then
		fight(player, ...)
	end
end)

---------------------------------------------------------------- JOINING AND LEAVING
local function onCharacter(player, character)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid or not character:WaitForChild("HumanoidRootPart", 10) then
		return
	end
	if not player:HasAppearanceLoaded() then -- limbs can be swapped while the avatar loads
		player.CharacterAppearanceLoaded:Wait()
	end
	dress(player)
	changed(player)
	if Monsters.Boss or sessions[player] and sessions[player].World == 2 then -- don't wake up inside the bear, or far from the Moon
		task.defer(lift, player)
	end
	humanoid.Died:Once(function()
		local d = PlayerData.Get(player)
		if not d or not sessions[player] or sessions[player].Busy then
			return
		end
		if Monsters.Boss and sessions[player].World == 1 and character:GetPivot().Position.Y > -2 then
			local left = Monsters.Died(player)
			push(player, "Toast", left > 0 and "Squashed! You have " .. left .. " life left" or "You're out! Cheer for the others")
			return
		end
		-- you drop half of your bag, but never all of it
		local lost = 0
		for id, n in d.InBag do
			lost += n // 2
			d.InBag[id] = n - n // 2
		end
		push(player, "Toast", lost > 0 and "Ouch! You dropped " .. lost .. " ore" or "Ouch! Watch your step")
		changed(player)
	end)
end

local function join(player)
	local d = PlayerData.Load(player)
	if not d then
		return
	end
	local slot
	for i = 1, #Config.Plots do
		if not slots[i] then
			slot = i
			break
		end
	end
	if not slot then
		player:Kick("This server is full. Please join again!")
		return
	end
	slots[slot] = player
	if d.GiftDay == 0 then -- the first gift is for coming back
		d.GiftDay = today()
	end
	dealJobs(d)
	sessions[player] = {
		World = 1,
		OpenCave = function(block)
			openCave(player, block)
		end,
		Slot = slot, Hits = 4, HitAt = 0, FullAt = 0, CritAt = 0, SwingAt = 0, LiftAt = 0, Combo = 0, Crits = 0, Report = newReport(),
	}
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	for _, name in { "Bells", "Cash" } do
		local v = Instance.new("IntValue")
		v.Name, v.Parent = name, stats
	end
	stats.Parent = player

	-- your mines kept working while you were away, until the vault filled up
	if d.LastSeen > 0 then
		local rounds = math.floor(math.clamp(os.time() - d.LastSeen, 0, Config.MineAway) / Config.MineEvery)
		local space = Config.Vaults[d.Vault].Size - Config.Count(d.InVault)
		local dug = 0
		for i = #Config.Mines, 1, -1 do
			local m = Config.Mines[i]
			local n = math.min(space, math.floor(rounds * m.Make * (d.Mines[m.Id] or 0) * (1 + Config.Perk(d, "Foreman"))))
			if n > 0 then
				d.InVault[m.Ore] = (d.InVault[m.Ore] or 0) + n
				space -= n
				dug += n
			end
		end
		if dug > 0 then
			task.delay(4, push, player, "Toast", "Your mines dug " .. dug .. " ore while you were away!")
		end
	end
	Analytics.Step(player, d, "Joined")
	build(player)
	if player.Character then
		task.spawn(onCharacter, player, player.Character)
	end
	player.CharacterAdded:Connect(function(character)
		onCharacter(player, character)
	end)
	push(player, "Market", Market.View())
	sendState(player)
	player:SetAttribute("DataReady", true)
end
Players.PlayerAdded:Connect(join)
for _, player in Players:GetPlayers() do
	task.spawn(join, player)
end
Players.PlayerRemoving:Connect(function(player)
	local s = sessions[player]
	if s then
		endCraft(player)
		slots[s.Slot] = nil
		if s.Company then
			s.Company:Destroy()
		end
		if s.Ride then
			s.Ride = nil
			riders -= 1
		end
		if s.Drill then endDrill(player, s, s.Drill) end
		sessions[player] = nil
	end
	PlayerData.Release(player)
end)

---------------------------------------------------------------- THE CLOCK
Market.OnNews = function(news)
	Remotes.Push:FireAllClients("News", news)
end
Pit.Fill(1)
Pit.Fill(2)

local function every(seconds, fn)
	task.spawn(function()
		while true do
			task.wait(seconds)
			local ok, err = pcall(fn)
			if not ok then
				warn(err)
			end
		end
	end)
end
every(0.5, burn)
every(30, function() -- a new day can start while you play
	for player in sessions do
		local d = PlayerData.Get(player)
		if d and d.Jobs.Day ~= today() then
			dealJobs(d)
			changed(player)
		end
	end
end)
every(Config.Market.Every, function()
	Market.Step()
	Remotes.Push:FireAllClients("Market", Market.View())
end)
every(Config.Market.NewsEvery, function()
	local found = {}
	local any = false
	for player in sessions do
		local d = PlayerData.Get(player)
		if d and d.Sold > 0 then -- new players sell once before the news starts
			any = true
			for id in d.Found do
				found[id] = true
			end
		end
	end
	if any then
		Market.Headline(found)
	end
end)
every(Config.MineEvery, function()
	for player, s in sessions do
		local d = PlayerData.Get(player)
		if d and not s.Busy and next(d.Mines) then
			local space = Config.Vaults[d.Vault].Size - Config.Count(d.InVault)
			for i = #Config.Mines, 1, -1 do
				local m = Config.Mines[i]
				local n = math.min(space, math.floor(m.Make * (d.Mines[m.Id] or 0) * (1 + Config.Perk(d, "Foreman")) + math.random()))
				if n > 0 then
					d.InVault[m.Ore] = (d.InVault[m.Ore] or 0) + n
					space -= n
					changed(player)
				end
			end
		end
	end
end)
-- the company report: money in, money out, and a small bonus for a day with a profit
every(1, function()
	for player, s in sessions do
		local d = PlayerData.Get(player)
		if d and not s.Busy and os.clock() - s.Report.Start > Config.DayLength then
			local r = s.Report
			local sales = (r.In.Ore or 0) + (r.In.Gadgets or 0)
			if sales > 0 then -- a day without a sale simply goes on
				local profit = 0
				for _, n in r.In do
					profit += n
				end
				for _, n in r.Out do
					profit -= n
				end
				r.Profit, r.Day = profit, d.Day
				d.LastNet = profit
				r.Bonus = profit > 0 and math.floor(sales * Config.DayBonus) or 0
				d.Day += 1
				s.Report = newReport()
				if r.Bonus > 0 then
					money(player, r.Bonus, "Bonus", Tx.Gameplay, "DayBonus")
				end
				push(player, "Report", r)
			end
		end
	end
end)
-- THE BEAR MARKET: prices crash until the bear is beaten, then everything sells for double for a minute
local function mood(m, info)
	Market.Mood = m
	Remotes.Push:FireAllClients("Market", Market.View())
	Remotes.Push:FireAllClients("Mood", info)
end
local moodId = 0
function Monsters.StartBear()
	if Monsters.Boss then
		return
	end
	moodId += 1
	Monsters.StartBoss()
	mood(Config.Boss.Down, { Kind = "Bear", Time = Config.Boss.Time + 1.4 })
end
Monsters.OnBoss = function(won, by, out)
	moodId += 1
	local id = moodId
	local top, most = nil, 0
	for player, damage in by do
		if damage > most and player.Parent then
			top, most = player, damage
		end
	end
	if won then
		mood(Config.Boss.Bull, { Kind = "Bull", Time = Config.Boss.BullTime, Top = top and top.DisplayName })
		for player in by do
			local d = PlayerData.Get(player)
			if d then
				d.Bears += 1
				job(player, "Bear")
				loot(player, "GoldenClaw", player == top and 3 or 2, Config.Boss.Pos + Vector3.new(0, 8, 0))
			end
		end
		task.wait(Config.Boss.BullTime)
	else
		mood(0.8, { Kind = "Lost", Time = 30, Out = out })
		task.wait(30)
	end
	if moodId == id then
		mood(1, { Kind = "None" })
	end
end
task.spawn(function()
	task.wait(Config.Boss.First)
	while true do
		local ready = false
		if Market.Bubble then
			task.wait(5)
			continue
		end
		for player, s in sessions do
			local d = PlayerData.Get(player)
			ready = ready or (d and d.Sold >= 2)
			if s.Busy or s.Drill or s.Craft then -- never during somebody's bell, drill or crafting
				ready = false
				break
			end
		end
		if ready then
			Monsters.StartBear()
			task.wait(Config.Boss.Every)
		else
			task.wait(10)
		end
	end
end)

local refilling = {}
every(5, function()
	for world in Config.Worlds do
		if Pit.Dug[world] >= Config.Pit.RefillAfter and not refilling[world] then
			refilling[world] = true
			task.spawn(function()
				refill("The pit is nearly empty! New rock drops in 8 seconds!", world)
				refilling[world] = nil
			end)
		end
	end
end)
