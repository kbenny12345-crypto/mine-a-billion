-- The market, gear shop, deals office, bell and company screens. Walk onto a pad to open one, walk off to close it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Config)
local Ride = require(ReplicatedStorage.Ride)
local G = require(script.Parent.G)
local Sound = require(script.Parent.Sound)
local Kit = require(script.Parent.Kit)
local World = require(script.Parent.World)
local Hud = require(script.Parent.Hud)
local Vibe = require(script.Parent.Vibe)

local Menus = { Open = nil }
local New = Kit.New
local player = Players.LocalPlayer
local C = Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)
local root, panel, body, title, screen
local draw = {} -- [menu] = function that fills the body
local left -- the pad we closed by hand, so it doesn't pop straight back open

local function text(props)
	props.Stroke = props.Stroke or 0
	props.TextColor3 = props.TextColor3 or Kit.Ink
	props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
	return Kit.Label(props)
end
local function card(y, h, color, parent)
	return New("Frame", { Size = UDim2.new(1, -8, 0, h), Position = UDim2.fromOffset(4, y), BackgroundColor3 = color or WHITE, Parent = parent or body }, { Kit.Corner(16), Kit.Stroke(3, Kit.Ink, true) })
end
local function icon(parent, color, x, size)
	return New("Frame", { Size = UDim2.fromOffset(size, size), Position = UDim2.new(0, x, 0.5, -size / 2), Rotation = 12, BackgroundColor3 = color, Parent = parent }, { Kit.Corner(size // 4), Kit.Stroke(3, Kit.Ink, true) })
end
local function win(message, color)
	Kit.Float(Hud.Top(), message, UDim2.fromScale(0.5, 0.3), color or Kit.Green, 80, 0.9)
	Kit.Burst(Hud.Top(), UDim2.fromScale(0.5, 0.3), color or Kit.Green, 20, 320)
end
local function no(button)
	Sound.Play("Wrong", 1, 0.8)
	Kit.Pop(button.Button, 0.92)
end

-- a picture of the thing you're about to buy
local pictures = ReplicatedStorage:WaitForChild("Previews")
local ANGLE = { Tool = Vector3.new(1, 0.3, 0.25), Bag = Vector3.new(0.6, 0.5, 1), Vaul = Vector3.new(-0.5, 0.5, -1), Masc = Vector3.new(-0.5, 0.35, -1), Mine = Vector3.new(-0.5, 0.4, -1), Staf = Vector3.new(-0.4, 0.2, -1), Rock = Vector3.new(-0.4, 0.15, -1), Moon = Vector3.new(0, 0, -1), Gadg = Vector3.new(-0.5, 0.3, -1) }
local function picture(id, parent, size, position, color, zoom)
	local model = pictures:FindFirstChild(id)
	local f = New("Frame", { Name = "Picture", Size = size, Position = position, BackgroundColor3 = (color or Kit.Blue):Lerp(WHITE, 0.72), Parent = parent }, { Kit.Corner(14), Kit.Stroke(3, Kit.Ink, true) })
	if model then
		Kit.Viewport(model:Clone(), { Parent = f }, ANGLE[id:sub(1, 4)] or ANGLE[id:sub(1, 3)], zoom or 0.95)
	end
	return f
end

local busy = false
local function ask(...) -- one request at a time, so a double tap can't buy twice
	if busy then
		return nil
	end
	busy = true
	local result = G.Call(...)
	busy = false
	return result
end

---------------------------------------------------------------- MARKET
local function worth(id)
	local s = G.State
	return ((s.InBag[id] or 0) + (s.InVault[id] or 0)) * Config.Ore[id].Price * G.Market[id].M * Config.SellBoost(s)
end
local function sell(which)
	local r = ask("Sell", which)
	if r then
		Sound.Play("Cash")
		win("+" .. Config.Money(r.Money))
		G.Fire("Sold", r)
	end
	return r
end
function draw.Market()
	local s = G.State
	title.Text = "ORE MARKET"
	local have, total = {}, 0
	for _, o in Config.Ores do
		if (s.InBag[o.Id] or 0) + (s.InVault[o.Id] or 0) > 0 then
			table.insert(have, o)
			total += worth(o.Id)
		end
	end
	local made, madeTotal = World.Now == 1 and s.Gadgets or {}, 0
	local function price(g) -- the wood price never moves by itself, so it shows if it's a bear or a bull market
		return Config.GadgetPrice(g.Id, g.Q) * g.N * Config.SellBoost(s) * G.Market.Wood.M
	end
	for _, g in made do
		madeTotal += price(g)
	end
	local canRide = total > 0 and World.Now == 1
	local learned = s.Sold > 0 -- the ride opens and the vault shows up after the first sale
	if canRide then
		local go = Kit.Button({ Name = "RideIt", Color = learned and Kit.Yellow or Kit.Gray, Size = UDim2.new(1, -8, 0, 84), Position = UDim2.new(0, 4, 1, -186), Radius = 22, Parent = body })
		Kit.Label({ Text = "RIDE THE MARKET!", Size = UDim2.new(1, -40, 0, 38), Position = UDim2.fromOffset(20, 7), Parent = go.Face })
		Kit.Label({ Text = learned and s.Rides == 0 and "Your first ride is practice, so you can't lose!" or learned and "Win up to " .. Config.Money(total * (1 + Ride.Bonus)) .. ", or crash down to " .. Config.Money(total * Ride.Crash) or "Opens after your first sale. Tap SELL ALL!", Size = UDim2.new(1, -40, 0, 22), Position = UDim2.fromOffset(20, 47), Stroke = 2, Parent = go.Face })
		go.Click(function()
			if learned then
				G.Fire("Ride!")
			else
				no(go)
			end
		end)
	end
	local list = New("ScrollingFrame", { Name = "List", Size = UDim2.new(1, 0, 1, canRide and -196 or -104), BackgroundTransparency = 1, ScrollBarThickness = 10, ScrollBarImageColor3 = Kit.Ink, CanvasSize = UDim2.fromOffset(0, (#have + #made) * 92 + 6), Parent = body })
	if #have + #made == 0 then
		text({ Text = "No ore to sell. Go dig some up!", Size = UDim2.new(1, -40, 0, 50), Position = UDim2.new(0, 20, 0.4, 0), TextXAlignment = Enum.TextXAlignment.Center, Parent = body })
	end
	for i, g in made do
		local info = Config.Gadget[g.Id]
		local good = g.Q >= 50
		local row = card(4 + (i - 1) * 92, 82, C(255, 244, 214), list)
		row.Size = UDim2.new(1, -22, 0, 82)
		picture("Gadget" .. g.Id, row, UDim2.fromOffset(66, 66), UDim2.fromOffset(8, 8), info.Color, 0.9)
		text({ Text = info.Name, Size = UDim2.fromOffset(270, 34), Position = UDim2.fromOffset(86, 8), Parent = row })
		text({ Text = "x" .. g.N .. "   " .. Config.Rank(g.Q), Size = UDim2.fromOffset(270, 26), Position = UDim2.fromOffset(86, 46), TextColor3 = C(120, 112, 140), Parent = row })
		Kit.Label({ Text = g.Q .. " / 100", Size = UDim2.fromOffset(190, 40), Position = UDim2.fromOffset(384, 21), TextColor3 = good and Kit.Green or Kit.Red, Stroke = 3, Parent = row })
		Kit.Button({ Name = "SellMade" .. i, Text = "SELL " .. Config.Money(price(g)), Color = good and Kit.Green or Kit.Orange, Size = UDim2.new(1, -606, 0, 62), Position = UDim2.fromOffset(596, 10), Radius = 14, TextPad = 18, Parent = row }).Click(function()
			local r = ask("SellGadget", i)
			if r then
				Sound.Play("Cash")
				win("+" .. Config.Money(r.Money))
				G.Fire("Sold", r)
			end
		end)
	end
	for i, o in have do
		i += #made
		local m = G.Market[o.Id]
		local arrow, color = World.Arrow(m.M)
		local row = card(4 + (i - 1) * 92, 82, WHITE, list)
		row.Size = UDim2.new(1, -22, 0, 82)
		icon(row, o.Color, 18, 46)
		text({ Text = o.Name, Size = UDim2.fromOffset(170, 34), Position = UDim2.fromOffset(82, 8), Parent = row })
		local inBag, inVault = s.InBag[o.Id] or 0, s.InVault[o.Id] or 0
		text({ Text = inVault > 0 and Config.Num(inBag) .. " + " .. Config.Num(inVault) .. " in vault" or "x" .. Config.Num(inBag), Size = UDim2.fromOffset(170, 26), Position = UDim2.fromOffset(82, 46), TextColor3 = C(120, 112, 140), Parent = row })
		local chart = New("Frame", { Size = UDim2.fromOffset(150, 58), Position = UDim2.fromOffset(268, 12), BackgroundColor3 = Kit.Ink, Parent = row }, { Kit.Corner(10) })
		local ink = New("Frame", { Size = UDim2.new(1, -14, 1, -12), Position = UDim2.fromOffset(7, 6), BackgroundTransparency = 1, Parent = chart })
		World.Chart(ink, m.Past, color)
		Kit.Label({ Text = Config.Money(o.Price * m.M * Config.SellBoost(s)) .. " " .. arrow, Size = UDim2.fromOffset(150, 40), Position = UDim2.fromOffset(434, 21), TextColor3 = color, Stroke = 3, Parent = row })
		local b = Kit.Button({ Name = "Sell" .. o.Id, Text = "SELL " .. Config.Money(worth(o.Id)), Color = m.M >= 1.25 and Kit.Green or Kit.Blue, Size = UDim2.new(1, -606, 0, 62), Position = UDim2.fromOffset(596, 10), Radius = 14, TextPad = 18, Parent = row })
		b.Click(function()
			sell(o.Id)
		end)
	end
	local all = Kit.Button({ Name = "SellAll", Text = "SELL ALL  " .. Config.Money(total + madeTotal), Color = total + madeTotal > 0 and Kit.Green or Kit.Gray, Size = UDim2.new(learned and 0.56 or 1, -8, 0, 88), Position = UDim2.new(0, 4, 1, -92), Radius = 22, TextPad = 28, Parent = body })
	all.Click(function()
		if not sell("All") then
			no(all)
		end
	end)
	if learned then
		local used, size = Config.Count(s.InVault), Config.Vaults[s.Vault].Size
		local can = Config.Count(s.InBag) > 0 and used < size
		local hold = Kit.Button({ Name = "Hold", Color = can and Kit.Purple or Kit.Gray, Size = UDim2.new(0.44, -8, 0, 88), Position = UDim2.new(0.56, 4, 1, -92), Radius = 22, Parent = body })
		Kit.Label({ Text = "HOLD IN VAULT", Size = UDim2.new(1, -30, 0, 38), Position = UDim2.fromOffset(15, 8), Parent = hold.Face })
		Kit.Label({ Text = Config.Num(used) .. " / " .. Config.Num(size) .. "   wait for a better price", Size = UDim2.new(1, -30, 0, 22), Position = UDim2.fromOffset(15, 48), Stroke = 2, Parent = hold.Face })
		hold.Click(function()
			local n = ask("Hold")
			if n then
				Sound.Play("Goal")
				win("HOLDING " .. n .. " ORE", Kit.Purple)
			else
				no(hold)
			end
		end)
	end
end

-- the golden cart: what you can win and what you can lose, before you get in
function draw.Ride()
	local s = G.State
	title.Text = "RIDE THE MARKET"
	local total = 0
	for id in Config.Ore do
		total += worth(id)
	end
	local practice = s.Rides == 0
	for i, c in {
		{ "Miss it", practice and 1 or Ride.Crash, practice and Kit.Blue or Kit.Red },
		{ "Normal price", 1, Kit.Blue },
		{ "Jump at the top", 1 + Ride.Bonus, Kit.Green },
	} do
		local box = New("Frame", { Size = UDim2.new(1 / 3, -12, 0, 230), Position = UDim2.new((i - 1) / 3, 6, 0, 8), BackgroundColor3 = c[3], Parent = body }, { Kit.Corner(20), Kit.Stroke(3, Kit.Ink, true) })
		Kit.Label({ Text = c[1], Size = UDim2.new(1, -24, 0, 38), Position = UDim2.fromOffset(12, 16), Parent = box })
		Kit.Label({ Text = Config.Money(total * c[2]), Size = UDim2.new(1, -24, 0, 76), Position = UDim2.fromOffset(12, 70), Stroke = 5, Parent = box })
		Kit.Label({ Text = c[2] == 1 and "+0%" or Ride.Percent(c[2]), Size = UDim2.new(1, -24, 0, 42), Position = UDim2.fromOffset(12, 164), Parent = box })
	end
	text({ Text = practice and "Your first ride is practice, so you can't lose!" or "Everything in your bag and vault goes in the cart", Size = UDim2.new(1, -40, 0, 34), Position = UDim2.fromOffset(20, 256), TextXAlignment = Enum.TextXAlignment.Center, Parent = body })
	local ready = s.Sold > 0 and total > 0
	local go = Kit.Button({ Name = "GetIn", Text = ready and "GET IN THE CART!" or s.Sold == 0 and "Sell once at the MARKET first" or "Dig up something to sell first", Color = ready and Kit.Yellow or Kit.Gray, Size = UDim2.new(1, -8, 0, 120), Position = UDim2.new(0, 4, 1, -126), Radius = 26, TextPad = 40, Parent = body })
	go.Click(function()
		if ready then
			G.Fire("Ride!")
		else
			no(go)
		end
	end)
end

-- the big drill: what you put in, what you pay back
function draw.Drill()
	local s, D = G.State, Config.Drill
	title.Text = "BORROW THE BIG DRILL"
	local goal = Config.DrillGoal(s)
	local deposit = math.floor(goal * D.Deposit)
	for i, c in {
		{ "Your deposit", Config.Money(deposit), "the most you can lose", Kit.Blue },
		{ "Pay back", Config.Money(goal), "out of what you dig", Kit.Red },
		{ "Everything extra", "YOURS!", "dig for " .. D.Time .. " seconds", Kit.Green },
	} do
		local box = New("Frame", { Size = UDim2.new(1 / 3, -12, 0, 230), Position = UDim2.new((i - 1) / 3, 6, 0, 8), BackgroundColor3 = c[4], Parent = body }, { Kit.Corner(20), Kit.Stroke(3, Kit.Ink, true) })
		Kit.Label({ Text = c[1], Size = UDim2.new(1, -24, 0, 38), Position = UDim2.fromOffset(12, 16), Parent = box })
		Kit.Label({ Text = c[2], Size = UDim2.new(1, -24, 0, 76), Position = UDim2.fromOffset(12, 70), Stroke = 5, Parent = box })
		Kit.Label({ Text = c[3], Size = UDim2.new(1, -24, 0, 34), Position = UDim2.fromOffset(12, 170), Parent = box })
	end
	text({ Text = "Steer into the shiny ore. The bank buys it all at a bulk price", Size = UDim2.new(1, -40, 0, 32), Position = UDim2.fromOffset(20, 256), TextXAlignment = Enum.TextXAlignment.Center, Parent = body })
	local wait = math.ceil((player:GetAttribute("DrillReady") or 0) - workspace:GetServerTimeNow())
	local ready = s.Tool >= D.Tool and wait <= 0 and s.Cash >= deposit
	local label = s.Tool < D.Tool and "Buy the " .. Config.Tools[D.Tool].Name .. " first" or wait > 0 and "The drill is back in " .. string.format("%d:%02d", wait // 60, wait % 60) or s.Cash < deposit and "You need " .. Config.Money(deposit) .. " first" or "START DRILLING!"
	local go = Kit.Button({ Name = "Borrow", Text = label, Color = ready and Kit.Orange or Kit.Gray, Size = UDim2.new(1, -8, 0, 120), Position = UDim2.new(0, 4, 1, -126), Radius = 26, TextPad = 40, Parent = body })
	go.Click(function()
		if ready then
			G.Fire("Drill!")
		else
			no(go)
		end
	end)
	if wait > 0 then
		task.delay(1, function()
			if go.Button.Parent and Menus.Open == "Drill" then
				Menus.Refresh()
			end
		end)
	end
end

---------------------------------------------------------------- WORKBENCH
function draw.Work()
	local s = G.State
	title.Text = "WORKBENCH"
	local boost = Config.SellBoost(s) * G.Market.Wood.M
	for i, g in Config.Gadgets do
		local open = s.Tool >= g.Tool
		local n = Config.CanMake(s, g.Id)
		local many = math.max(1, n)
		local c = New("Frame", { Name = g.Id, Size = UDim2.new(1 / 3, -12, 1, -12), Position = UDim2.new((i - 1) / 3, 6, 0, 4), BackgroundColor3 = WHITE, Parent = body }, { Kit.Corner(20), Kit.Stroke(3, Kit.Ink, true) })
		local head = New("Frame", { Size = UDim2.new(1, 0, 0, 52), BackgroundColor3 = open and g.Color or Kit.Gray, Parent = c }, { Kit.Corner(20) })
		Kit.Label({ Text = g.Name, Size = UDim2.new(1, -30, 1, -14), Position = UDim2.fromOffset(15, 7), Parent = head })
		picture("Gadget" .. g.Id, c, UDim2.new(1, -28, 0, 116), UDim2.fromOffset(14, 60), g.Color, 0.9)
		for k, p in g.Parts do
			local have = Config.Has(s, p[1])
			local row = 184 + (k - 1) * 30
			icon(New("Frame", { Size = UDim2.fromOffset(24, 26), Position = UDim2.fromOffset(20, row), BackgroundTransparency = 1, Parent = c }), Config.Ore[p[1] ].Color, 0, 18)
			text({ Text = Config.Ore[p[1] ].Name, Size = UDim2.fromOffset(110, 26), Position = UDim2.fromOffset(52, row), Parent = c })
			text({ Text = Config.Num(have) .. " / " .. p[2] * many, Size = UDim2.new(1, -180, 0, 26), Position = UDim2.fromOffset(164, row), TextColor3 = have >= p[2] * many and C(40, 150, 62) or C(214, 60, 60), TextXAlignment = Enum.TextXAlignment.Right, Parent = c })
		end
		local parts = 0 -- what they would sell for right now, without any work
		for _, p in g.Parts do
			parts += Config.Ore[p[1] ].Price * p[2] * G.Market[p[1] ].M * Config.SellBoost(s)
		end
		text({ Text = "Parts " .. Config.Money(parts * many) .. "  ▶  up to " .. Config.Money(g.Base * 2 * many * boost), Size = UDim2.new(1, -28, 0, 26), Position = UDim2.fromOffset(14, 282), TextXAlignment = Enum.TextXAlignment.Center, Parent = c })
		text({ Text = "Bad work sells for less", Size = UDim2.new(1, -28, 0, 22), Position = UDim2.fromOffset(14, 312), TextColor3 = C(120, 112, 140), TextXAlignment = Enum.TextXAlignment.Center, Parent = c })
		local label, color, act = "MAKE " .. (n > 1 and n .. "!" or "IT!"), Kit.Green, "Make"
		if not open then
			label, color, act = "Needs " .. Config.Tools[g.Tool].Name, Kit.Gray, nil
		elseif s.Sold < 1 then
			label, color, act = "Sell once first", Kit.Gray, nil
		elseif #s.Gadgets >= Config.Shelf then
			label, color, act = "Shelf full! Go sell", Kit.Gray, nil
		elseif n < 1 and Config.Has(s, "Wood") < g.Parts[1][2] then
			label, color, act = "GET WOOD", Kit.Orange, "Wood"
		elseif n < 1 then
			label, color, act = "Dig up more ore", Kit.Gray, nil
		end
		local b = Kit.Button({ Name = "Make" .. g.Id, Text = label, Color = color, Size = UDim2.new(1, -28, 0, 80), Position = UDim2.new(0, 14, 1, -92), Radius = 20, TextPad = 26, Parent = c })
		b.Click(function()
			if act == "Make" then
				G.Want = nil
				G.Fire("Craft!", g.Id)
			elseif act == "Wood" then
				G.Want, G.WantFor = g.Parts[1][2], g.Id
				Menus.Close()
				Hud.Toast("Follow the arrow to the trees", Kit.Green)
			else
				no(b)
			end
		end)
	end
end

---------------------------------------------------------------- GEAR
local function stat(id, item)
	if id == "Tool" then
		return "Power " .. Config.Num(item.Power / item.Every * 10)
	end
	return "Holds " .. Config.Num(item.Size)
end
function draw.Gear()
	local s = G.State
	title.Text = "GEAR SHOP"
	local opens = Config.Opens(s.Tool + 1)
	local hint = { Tool = opens ~= "" and "Can mine " .. opens .. "!" or "Digs faster and deeper", Bag = "Carry more ore each trip", Vault = "Hold more ore for later" }
	for i, g in Config.Gear do
		local have, nextUp = g.List[s[g.Id]], g.List[s[g.Id] + 1]
		local c = New("Frame", { Name = g.Id, Size = UDim2.new(1 / 3, -12, 1, -12), Position = UDim2.new((i - 1) / 3, 6, 0, 4), BackgroundColor3 = WHITE, Parent = body }, { Kit.Corner(20), Kit.Stroke(3, Kit.Ink, true) })
		local color = (nextUp or have).Color or Kit.Purple
		local head = New("Frame", { Size = UDim2.new(1, 0, 0, 52), BackgroundColor3 = color, Parent = c }, { Kit.Corner(20) })
		Kit.Label({ Text = g.Title, Size = UDim2.new(1, -30, 1, -14), Position = UDim2.fromOffset(15, 7), Parent = head })
		if not nextUp then
			picture(g.Id .. s[g.Id], c, UDim2.new(1, -28, 0, 180), UDim2.fromOffset(14, 66), color)
			text({ Text = have.Name, Size = UDim2.new(1, -28, 0, 40), Position = UDim2.fromOffset(14, 262), TextXAlignment = Enum.TextXAlignment.Center, Parent = c })
		end
		if nextUp then
			picture(g.Id .. s[g.Id] + 1, c, UDim2.new(1, -28, 0, 132), UDim2.fromOffset(14, 60), color)
			text({ Text = nextUp.Name, Size = UDim2.new(1, -28, 0, 40), Position = UDim2.fromOffset(14, 200), TextXAlignment = Enum.TextXAlignment.Center, Parent = c })
			text({ Text = stat(g.Id, have):gsub("^%a+ ", "") .. " ▶ " .. stat(g.Id, nextUp):gsub("^%a+ ", "") .. (g.Id == "Tool" and " power" or " ore"), Size = UDim2.new(1, -28, 0, 34), Position = UDim2.fromOffset(14, 242), TextColor3 = C(40, 150, 62), TextXAlignment = Enum.TextXAlignment.Center, Parent = c })
			text({ Text = hint[g.Id], Size = UDim2.new(1, -28, 0, 24), Position = UDim2.fromOffset(14, 282), TextColor3 = C(120, 112, 140), TextXAlignment = Enum.TextXAlignment.Center, Parent = c })
			local can = s.Cash >= nextUp.Cost
			local b = Kit.Button({ Name = "Buy" .. g.Id, Text = Config.Money(nextUp.Cost), Color = can and Kit.Green or Kit.Gray, Size = UDim2.new(1, -28, 0, 80), Position = UDim2.new(0, 14, 1, -92), Radius = 20, TextPad = 26, Parent = c })
			b.Click(function()
				if G.State.Cash >= nextUp.Cost and ask("Buy", g.Id) then
					Sound.Play("Upgrade")
					win(nextUp.Name:upper() .. "!", color)
				else
					no(b)
				end
			end)
		else
			text({ Text = "The best there is!", Size = UDim2.new(1, -28, 0, 40), Position = UDim2.fromOffset(14, 310), TextXAlignment = Enum.TextXAlignment.Center, Parent = c })
		end
	end
end

---------------------------------------------------------------- DEALS
function draw.Deals()
	local s = G.State
	title.Text = "BUY SMALLER MINES"
	text({ Text = "Their crews dig into your vault, even while you are away", Size = UDim2.new(1, -20, 0, 26), Position = UDim2.fromOffset(10, 0), TextColor3 = C(120, 112, 140), TextXAlignment = Enum.TextXAlignment.Center, Parent = body })
	local hidden = false
	for i, m in Config.Mines do
		local ore, level = Config.Ore[m.Ore], s.Mines[m.Id] or 0
		local row = card(34 + (i - 1) * 82, 74)
		row.Name = m.Id
		if hidden and level == 0 then -- the next deal is a surprise
			icon(row, Kit.Gray, 18, 42)
			text({ Text = "Buy " .. Config.Mines[i - 1].Name .. " first", Size = UDim2.new(1, -120, 0, 32), Position = UDim2.fromOffset(80, 20), TextColor3 = C(150, 144, 168), Parent = row })
			row.BackgroundColor3 = C(232, 228, 236)
			continue
		end
		picture("Mine" .. m.Id, row, UDim2.fromOffset(62, 62), UDim2.fromOffset(8, 6), ore.Color, 1)
		text({ Text = m.Name, Size = UDim2.fromOffset(296, 34), Position = UDim2.fromOffset(84, 6), Parent = row })
		local make = math.floor(m.Make * math.max(1, level) * (1 + Config.Perk(s, "Foreman")) * 60 / Config.MineEvery)
		text({ Text = make .. " " .. ore.Name .. " a minute", Size = UDim2.fromOffset(300, 24), Position = UDim2.fromOffset(80, 42), TextColor3 = C(120, 112, 140), Parent = row })
		for k = 1, Config.MineMax do
			if level == 0 then
				break
			end
			New("Frame", { Size = UDim2.fromOffset(13, 13), Position = UDim2.fromOffset(478 + (k - 1) * 15, 30), BackgroundColor3 = k <= level and Kit.Green or C(220, 216, 228), Parent = row }, { Kit.Corner(7), Kit.Stroke(2, Kit.Ink, true) })
		end
		if level > 0 then
			Kit.Button({ Name = "SellMine" .. i, Text = "SELL", Color = Kit.Blue, Size = UDim2.fromOffset(84, 58), Position = UDim2.fromOffset(386, 8), Radius = 14, TextPad = 16, Parent = row }).Click(function()
				Menus.Sell(i)
			end)
		end
		if level < Config.MineMax then
			local cost = Config.DealCost(s, i)
			if level == 0 and s.Checked[m.Id] then
				Kit.Label({ Text = Config.Audit.Off * 100 .. "% OFF!", Size = UDim2.fromOffset(150, 40), Position = UDim2.fromOffset(396, 17), TextColor3 = Kit.Green, Parent = row })
			elseif level == 0 then
				Kit.Button({ Name = "Check" .. i, Text = "CHECK BOOKS", Color = Kit.Orange, Size = UDim2.fromOffset(164, 58), Position = UDim2.fromOffset(388, 8), Radius = 14, TextPad = 20, Parent = row }).Click(function()
					Menus.Check(i)
				end)
			end
			local b = Kit.Button({ Name = "Mine" .. i, Text = (level == 0 and "BUY " or "HIRE ") .. Config.Money(cost), Color = s.Cash >= cost and Kit.Green or Kit.Gray, Size = UDim2.new(1, -572, 0, 58), Position = UDim2.fromOffset(560, 8), Radius = 14, TextPad = 16, Parent = row })
			b.Click(function()
				if G.State.Cash >= cost and ask("BuyMine", i) then
					Sound.Play(level == 0 and "Fanfare" or "Upgrade")
					win(level == 0 and "YOU BOUGHT " .. m.Name:upper() .. "!" or "CREW HIRED!", ore.Color)
				else
					no(b)
				end
			end)
		else
			text({ Text = "FULL CREW", Size = UDim2.new(1, -580, 0, 34), Position = UDim2.fromOffset(566, 20), TextColor3 = C(40, 150, 62), TextXAlignment = Enum.TextXAlignment.Center, Parent = row })
		end
		hidden = hidden or level == 0
	end
end

-- SELLING A MINE (a divestiture): the offer swings up and down, so shake hands while it's high
local buyer
function Menus.Sell(i)
	if ask("Buyer", i) then
		buyer = { Mine = i, Start = os.clock(), Paid = Config.MinePaid(G.State, i) }
		Menus.Show("Buyer")
	end
end
function draw.Buyer()
	if not buyer then
		return
	end
	local deal = buyer
	local m = Config.Mines[deal.Mine]
	title.Text = "SELL " .. m.Name:upper() .. "?"
	picture("Mine" .. m.Id, body, UDim2.fromOffset(200, 200), UDim2.fromOffset(6, 4), Config.Ore[m.Ore].Color, 1)
	text({ Text = "You paid " .. Config.Money(deal.Paid), Size = UDim2.new(1, -240, 0, 30), Position = UDim2.fromOffset(226, 6), TextColor3 = C(120, 112, 140), Parent = body })
	text({ Text = "The buyer offers", Size = UDim2.new(1, -240, 0, 30), Position = UDim2.fromOffset(226, 42), Parent = body })
	local offer = Kit.Label({ Text = "", Size = UDim2.new(1, -240, 0, 80), Position = UDim2.fromOffset(226, 74), TextXAlignment = Enum.TextXAlignment.Left, Stroke = 5, Parent = body })
	text({ Text = "You get cash now, but your company is worth less", Size = UDim2.new(1, -240, 0, 28), Position = UDim2.fromOffset(226, 168), TextColor3 = C(190, 70, 60), Parent = body })
	local track = New("Frame", { Size = UDim2.new(1, -16, 0, 60), Position = UDim2.fromOffset(8, 224), BackgroundColor3 = Kit.Ink, Parent = body }, { Kit.Corner(30), Kit.Stroke(4, Kit.Ink, true) })
	New("Frame", { Size = UDim2.new(1, -8, 1, -8), Position = UDim2.fromOffset(4, 4), BackgroundColor3 = WHITE, Parent = track }, { Kit.Corner(26), New("UIGradient", { Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Kit.Red), ColorSequenceKeypoint.new(0.55, Kit.Yellow), ColorSequenceKeypoint.new(1, Kit.Green) }) }) })
	local needle = New("Frame", { Size = UDim2.new(0, 18, 1, 20), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = WHITE, ZIndex = 3, Parent = track }, { Kit.Corner(9), Kit.Stroke(4, Kit.Ink, true) })
	local clock = text({ Text = "", Size = UDim2.new(1, -20, 0, 26), Position = UDim2.fromOffset(10, 300), TextColor3 = C(120, 112, 140), TextXAlignment = Enum.TextXAlignment.Center, Parent = body })
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - deal.Start
		if not track.Parent or buyer ~= deal then
			conn:Disconnect()
			return
		elseif t > Config.Buyer.Wait or Menus.Open ~= "Buyer" then
			conn:Disconnect()
			buyer = nil
			if Menus.Open == "Buyer" then
				Menus.Show("Deals")
				win("THE BUYER LEFT", Kit.Red)
			end
			return
		end
		local share = Config.Offer(t)
		local k = (share - Config.Buyer.Low) / (Config.Buyer.High - Config.Buyer.Low)
		needle.Position = UDim2.fromScale(0.03 + k * 0.94, 0.5)
		offer.Text = Config.Money(deal.Paid * share)
		offer.TextColor3 = k > 0.75 and Kit.Green or k > 0.35 and Kit.Yellow or Kit.Red
		clock.Text = "The buyer leaves in " .. math.ceil(Config.Buyer.Wait - t)
	end)
	Kit.Button({ Name = "Deal", Text = "SHAKE HANDS!", Color = Kit.Green, Size = UDim2.new(1, -8, 0, 100), Position = UDim2.new(0, 4, 1, -104), Radius = 24, TextPad = 34, Parent = body }).Click(function()
		if buyer ~= deal then
			return
		end
		local t = os.clock() - deal.Start
		buyer = nil
		local pay = ask("SellMine", t)
		Menus.Show("Deals")
		if pay then
			Sound.Play("Cash")
			win("DEAL! +" .. Config.Money(pay))
			G.Fire("Sold", { Money = pay, Count = 20 })
		end
	end)
end

-- DUE DILIGENCE: one line in the books doesn't match its receipt. Tap it before the time runs out!
local audit
function Menus.Check(i)
	local lines = ask("Audit", i)
	if not lines then
		Sound.Play("Wrong", 1, 0.8)
		Hud.Toast(i == 0 and "Take a short break, then check again" or "The seller needs a short break. Try again soon", Kit.Red)
		return
	end
	audit = { Mine = i, Lines = lines, Ends = os.clock() + Config.Audit.Time }
	Menus.Show("Audit")
end
function draw.Audit()
	if not audit then
		return
	end
	title.Text = "CHECK THE BOOKS"
	local m = Config.Mines[audit.Mine]
	local home = m and "Deals" or "Bell"
	text({ Text = m and "One number in " .. m.Name .. "'s book is wrong. Find it and pay " .. Config.Audit.Off * 100 .. "% less!" or "One number in your own book is wrong. Find it before the investors do!", Size = UDim2.new(1, -20, 0, 30), Position = UDim2.fromOffset(10, 0), TextXAlignment = Enum.TextXAlignment.Center, Parent = body })
	local bar = New("Frame", { Name = "Time", Size = UDim2.new(1, -16, 0, 14), Position = UDim2.fromOffset(8, 38), BackgroundColor3 = Kit.Orange, Parent = body }, { Kit.Corner(7) })
	local left = math.max(0, audit.Ends - os.clock())
	bar.Size = UDim2.new(left / Config.Audit.Time, -16, 0, 14)
	Kit.Tween(bar, left, { Size = UDim2.new(0, 0, 0, 14) }, Enum.EasingStyle.Linear)
	text({ Text = "RECEIPT", Size = UDim2.fromOffset(200, 24), Position = UDim2.fromOffset(330, 60), TextColor3 = C(120, 112, 140), TextXAlignment = Enum.TextXAlignment.Center, Parent = body })
	text({ Text = "BOOK", Size = UDim2.fromOffset(200, 24), Position = UDim2.fromOffset(576, 60), TextColor3 = C(120, 112, 140), TextXAlignment = Enum.TextXAlignment.Center, Parent = body })
	for k, line in audit.Lines do
		local b = Kit.Button({ Name = "Line" .. k, Color = C(244, 240, 250), Size = UDim2.new(1, -8, 0, 56), Position = UDim2.fromOffset(4, 88 + (k - 1) * 61), Radius = 14, Depth = 6, Parent = body })
		text({ Text = line.Name, Size = UDim2.fromOffset(280, 34), Position = UDim2.fromOffset(30, 8), Parent = b.Face })
		text({ Text = "$" .. line.Receipt, Size = UDim2.fromOffset(200, 38), Position = UDim2.fromOffset(326, 6), TextXAlignment = Enum.TextXAlignment.Center, Parent = b.Face })
		text({ Text = "$" .. line.Book, Size = UDim2.fromOffset(200, 38), Position = UDim2.fromOffset(572, 6), TextXAlignment = Enum.TextXAlignment.Center, Parent = b.Face })
		b.Click(function()
			if not audit then
				return
			end
			audit = nil
			local good = ask("AuditPick", k)
			Menus.Show(home)
			if good then
				Sound.Play("Fanfare")
				win(m and "GOOD CATCH! " .. Config.Audit.Off * 100 .. "% OFF!" or "CLEAN BOOKS!")
			else
				Sound.Play("Wrong")
				win("That one was right!", Kit.Red)
			end
		end)
	end
	local mine = audit
	task.delay(left, function()
		if audit == mine then
			audit = nil
			if Menus.Open == "Audit" then
				Menus.Show(home)
				win("TIME'S UP!", Kit.Red)
			end
		end
	end)
end

---------------------------------------------------------------- THE ROCKET
function draw.Rocket()
	local s = G.State
	local home = World.Now == 2
	local open = home or s.IPOs >= Config.Worlds[2].Bells
	title.Text = home and "FLY HOME" or "FLY TO THE MOON"
	picture("Rocket", body, UDim2.new(0.42, -8, 0, 320), UDim2.fromOffset(4, 4), Kit.Purple, 0.75)
	picture("Moon", body, UDim2.new(0.58, -8, 0, 190), UDim2.new(0.42, 4, 0, 4), Kit.Ink, 0.8)
	local facts = home and { "Shops, deals and the bell are on Earth", "Your ore comes with you" } or { "New ores that sell for more", "Jump super high", "Watch out for aliens in neckties" }
	for i, f in facts do
		text({ Text = f, Size = UDim2.new(0.58, -20, 0, 34), Position = UDim2.new(0.42, 14, 0, 160 + i * 42), Parent = body })
	end
	local note = not home and open and s.Tool < 3
	if note then
		text({ Text = "Moon rock needs the " .. Config.Tools[3].Name .. " or better", Size = UDim2.new(1, -20, 0, 26), Position = UDim2.fromOffset(10, 332), TextColor3 = C(190, 70, 60), TextXAlignment = Enum.TextXAlignment.Center, Parent = body })
	end
	local b = Kit.Button({ Name = "Fly", Text = open and "3, 2, 1, GO!" or "RING THE BELL ONCE TO OPEN", Color = open and Kit.Green or Kit.Gray, Size = UDim2.new(1, -8, 0, 88), Position = UDim2.new(0, 4, 1, -92), Radius = 24, TextPad = 28, Parent = body })
	b.Click(function()
		if not open then
			no(b)
			return
		end
		Menus.Close()
		-- the sky turns white while the rocket flies
		local top = Hud.Top()
		local flash = New("Frame", { Size = UDim2.fromScale(1.2, 1.2), Position = UDim2.fromScale(-0.1, -0.1), BackgroundColor3 = WHITE, BackgroundTransparency = 1, ZIndex = 80, Parent = top })
		Sound.Play("Engine", 0.7, 1)
		Sound.Play("Whoosh", 0.7, 1)
		Kit.Tween(flash, 0.7, { BackgroundTransparency = 0 })
		task.wait(0.75)
		local to = G.Call("Fly")
		task.wait(0.5)
		Kit.Tween(flash, 0.9, { BackgroundTransparency = 1 })
		task.delay(1, flash.Destroy, flash)
		if to then
			workspace.CurrentCamera.CFrame = Config.LiftIn(to) * CFrame.new(0, 7, 12) * CFrame.Angles(-0.2, 0, 0)
			Sound.Play("Fanfare")
			Kit.Float(top, to == 2 and "WELCOME TO THE MOON!" or "BACK ON EARTH!", UDim2.fromScale(0.5, 0.34), Kit.Yellow, 90, 1.6)
		end
	end)
end

---------------------------------------------------------------- DAILY JOBS AND THE GIFT
function draw.Jobs()
	local s = G.State
	title.Text = "TODAY'S JOBS"
	for i, j in s.Jobs do
		local info
		for _, x in Config.Jobs do
			if x.Id == j.Id then
				info = x
			end
		end
		local done = j.Have >= j.Need
		local row = card(4 + (i - 1) * 92, 82, j.Paid and C(222, 250, 214) or WHITE)
		text({ Text = info.Text:format(j.Need), Size = UDim2.fromOffset(470, 34), Position = UDim2.fromOffset(22, 8), Parent = row })
		local track = New("Frame", { Size = UDim2.fromOffset(470, 24), Position = UDim2.fromOffset(22, 48), BackgroundColor3 = C(220, 216, 228), Parent = row }, { Kit.Corner(12) })
		New("Frame", { Size = UDim2.fromScale(math.max(0.05, j.Have / j.Need), 1), BackgroundColor3 = done and Kit.Green or Kit.Orange, Parent = track }, { Kit.Corner(12) })
		Kit.Label({ Text = j.Have .. " / " .. j.Need, Size = UDim2.new(1, 0, 1, -4), Position = UDim2.fromOffset(0, 2), Stroke = 2, ZIndex = 2, Parent = track })
		if j.Paid then
			text({ Text = "PAID ✓", Size = UDim2.new(1, -540, 0, 40), Position = UDim2.fromOffset(520, 20), TextColor3 = C(40, 150, 62), TextXAlignment = Enum.TextXAlignment.Center, Parent = row })
		else
			local b = Kit.Button({ Name = "Pay" .. i, Text = (done and "GET " or "") .. Config.Money(Config.JobPay(s.IPOs)), Color = done and Kit.Green or Kit.Gray, Size = UDim2.new(1, -532, 0, 62), Position = UDim2.fromOffset(520, 10), Radius = 16, TextPad = 18, Parent = row })
			b.Click(function()
				local pay = done and ask("JobPay", i)
				if pay then
					Sound.Play("Cash")
					win("+" .. Config.Money(pay))
				else
					no(b)
				end
			end)
		end
	end
	-- a gift for every day in a row
	text({ Text = "DAILY GIFT", Size = UDim2.new(1, -20, 0, 28), Position = UDim2.fromOffset(10, 288), TextXAlignment = Enum.TextXAlignment.Center, Parent = body })
	local nextDay = s.Gift and math.min(Config.GiftDays, s.Streak + 1) or 0
	for k = 1, Config.GiftDays do
		local got = k <= math.min(s.Streak, Config.GiftDays) and k ~= nextDay
		local box = New("Frame", { Size = UDim2.new(1 / 7, -10, 0, 62), Position = UDim2.new((k - 1) / 7, 5, 0, 322), BackgroundColor3 = got and Kit.Green or k == nextDay and Kit.Yellow or C(226, 222, 234), Parent = body }, { Kit.Corner(14), Kit.Stroke(3, Kit.Ink, true) })
		text({ Text = "Day " .. k, Size = UDim2.new(1, -10, 0, 22), Position = UDim2.fromOffset(5, 6), TextXAlignment = Enum.TextXAlignment.Center, Parent = box })
		text({ Text = got and "✓" or Config.Money(Config.GiftPay(s.IPOs, k)), Size = UDim2.new(1, -10, 0, 24), Position = UDim2.fromOffset(5, 32), TextXAlignment = Enum.TextXAlignment.Center, Parent = box })
	end
	local g = Kit.Button({ Name = "Gift", Text = s.Gift and "OPEN TODAY'S GIFT!" or "COME BACK TOMORROW FOR A GIFT", Color = s.Gift and Kit.Yellow or Kit.Gray, Size = UDim2.new(1, -8, 0, 68), Position = UDim2.new(0, 4, 1, -72), Radius = 20, TextPad = 24, Parent = body })
	g.Click(function()
		local pay = s.Gift and ask("Gift")
		if pay then
			Sound.Play("Fanfare")
			win("GIFT! +" .. Config.Money(pay), Kit.Yellow)
		else
			no(g)
		end
	end)
end

---------------------------------------------------------------- THE BELL
local function valueCard(y)
	local s = G.State
	local target = Config.Target(s.IPOs)
	local c = card(y, 104, Kit.Ink)
	Kit.Label({ Text = Config.StageName(s.IPOs):upper(), Size = UDim2.new(1, -40, 0, 32), Position = UDim2.fromOffset(20, 10), TextColor3 = Kit.Yellow, Parent = c })
	local track = New("Frame", { Size = UDim2.new(1, -40, 0, 42), Position = UDim2.fromOffset(20, 50), BackgroundColor3 = C(84, 74, 112), Parent = c }, { Kit.Corner(20) })
	New("Frame", { Size = UDim2.fromScale(math.clamp(s.Value / target, 0.05, 1), 1), BackgroundColor3 = s.Value >= target and Kit.Green or Kit.Purple, Parent = track }, { Kit.Corner(20) })
	Kit.Label({ Text = "Worth " .. Config.Money(s.Value) .. " of " .. Config.Money(target), Size = UDim2.new(1, -20, 1, -10), Position = UDim2.fromOffset(10, 5), ZIndex = 2, Parent = track })
	return s.Value >= target
end
function draw.Bell()
	local s = G.State
	title.Text = "TAKE YOUR COMPANY PUBLIC"
	valueCard(4)
	local ready, list = Config.Ready(s)
	-- the IPO checklist
	text({ Text = "ARE YOU READY FOR INVESTORS?", Size = UDim2.new(1, -20, 0, 26), Position = UDim2.fromOffset(10, 114), TextXAlignment = Enum.TextXAlignment.Center, Parent = body })
	local need = Config.TeamNeed(s.IPOs)
	local net = s.LastNet
	local lines = {
		Books = { "Clean books", "Find the mistake in your books", "CHECK", function()
			Menus.Check(0)
		end },
		Team = { "A real team", (list[3].Have or 0) .. " of " .. need .. " team levels", "HIRE", function()
			Menus.Show("Team")
		end },
		Profit = { "A day with a profit", net ~= 0 and "Last day: " .. (net > 0 and "+" or "") .. Config.Money(net) or "End a day with more cash in than out" },
	}
	for i = 2, 4 do
		local c = list[i]
		local l = lines[c.Id]
		local row = card(144 + (i - 2) * 68, 62, c.Done and C(222, 250, 214) or WHITE)
		row.Name = c.Id
		Kit.Label({ Text = c.Done and "✓" or "", Size = UDim2.fromOffset(40, 40), Position = UDim2.fromOffset(12, 11), TextColor3 = Kit.Green, ZIndex = 2, Parent = row })
		New("Frame", { Size = UDim2.fromOffset(40, 40), Position = UDim2.fromOffset(12, 11), BackgroundColor3 = c.Done and WHITE or C(232, 228, 236), Parent = row }, { Kit.Corner(10), Kit.Stroke(3, Kit.Ink, true) })
		text({ Text = l[1], Size = UDim2.fromOffset(400, 30), Position = UDim2.fromOffset(68, 5), Parent = row })
		text({ Text = l[2], Size = UDim2.fromOffset(440, 22), Position = UDim2.fromOffset(68, 35), TextColor3 = C(120, 112, 140), Parent = row })
		if not c.Done and l[3] then
			Kit.Button({ Name = "Do" .. c.Id, Text = l[3], Color = Kit.Orange, Size = UDim2.fromOffset(190, 50), Position = UDim2.new(1, -200, 0, 5), Radius = 14, TextPad = 14, Parent = row }).Click(l[4])
		end
	end
	text({ Text = "Everything sells for " .. Config.PriceBoost(s.IPOs + 1) .. "x, forever! You start over, but your team stays", Size = UDim2.new(1, -20, 0, 24), Position = UDim2.fromOffset(10, 350), TextColor3 = C(40, 150, 62), TextXAlignment = Enum.TextXAlignment.Center, Parent = body })
	local b = Kit.Button({ Name = "Ring", Text = ready and "RING THE BELL!" or list[1].Done and "FINISH THE CHECKLIST FIRST" or "GROW TO " .. Config.Money(Config.Target(s.IPOs)), Color = ready and Kit.Yellow or Kit.Gray, Size = UDim2.new(1, -8, 0, 80), Position = UDim2.new(0, 4, 1, -84), Radius = 24, TextPad = 28, Parent = body })
	b.Click(function()
		if not ready or not ask("Bell") then
			no(b)
		end
	end)
end

---------------------------------------------------------------- MY COMPANY AND SETTINGS
function draw.Company()
	local s = G.State
	title.Text = "MY COMPANY"
	valueCard(4)
	text({ Text = "Value = money you earned + the mines you own. Fill the bar, then ring the bell!", Size = UDim2.new(1, -20, 0, 26), Position = UDim2.fromOffset(10, 116), TextColor3 = C(120, 112, 140), TextXAlignment = Enum.TextXAlignment.Center, Parent = body })
	local function box(i, label, value)
		local c = New("Frame", { Size = UDim2.new(0.25, -10, 0, 78), Position = UDim2.new((i - 1) * 0.25, 5, 0, 152), BackgroundColor3 = WHITE, Parent = body }, { Kit.Corner(16), Kit.Stroke(3, Kit.Ink, true) })
		text({ Text = label, Size = UDim2.new(1, -16, 0, 22), Position = UDim2.fromOffset(8, 8), TextColor3 = C(120, 112, 140), TextXAlignment = Enum.TextXAlignment.Center, Parent = c })
		text({ Text = value, Size = UDim2.new(1, -16, 0, 38), Position = UDim2.fromOffset(8, 32), TextXAlignment = Enum.TextXAlignment.Center, Parent = c })
	end
	box(1, "Bells rung", tostring(s.IPOs))
	box(2, "Prices", Config.PriceBoost(s.IPOs) .. "x")
	box(3, "Deepest", s.Deepest .. " / " .. Config.Pit.Depth)
	box(4, "All-time money", Config.Money(s.AllTime))

	local function button(i, y, columns, label, color, fn, h)
		Kit.Button({ Name = label, Text = label, Color = color, Size = UDim2.new(1 / columns, -10, 0, h or 60), Position = UDim2.new((i - 1) / columns, 5, 0, y), Radius = 16, TextPad = 20, Parent = body }).Click(fn)
	end
	local function go(id)
		return function()
			Menus.Show(id)
		end
	end
	button(1, 246, 3, "DESIGN", Kit.Orange, go("Design"), 96)
	button(2, 246, 3, "HIRE A TEAM", Kit.Green, go("Team"), 96)
	button(3, 246, 3, "SETTINGS", Kit.Blue, go("Settings"), 96)
	if RunService:IsStudio() then
		text({ Text = "TEST BUTTONS (only in Studio)", Size = UDim2.new(1, -20, 0, 22), Position = UDim2.fromOffset(10, 356), TextColor3 = C(150, 144, 168), TextXAlignment = Enum.TextXAlignment.Center, Parent = body })
		button(1, 384, 11, "+$5K", Kit.Gray, function()
			G.Call("TestCash", 5000)
		end)
		button(2, 384, 11, "+$1M", Kit.Gray, function()
			G.Call("TestCash", 1e6)
		end)
		button(3, 384, 11, "NEWS", Kit.Gray, function()
			G.Call("TestNews")
		end)
		button(4, 384, 11, "REFILL PIT", Kit.Gray, function()
			G.Call("TestRefill")
		end)
		button(5, 384, 11, "BEAR", Kit.Gray, function()
			Menus.Close()
			G.Call("TestBear")
		end)
		button(7, 384, 11, "MOON", Kit.Gray, function()
			Menus.Close()
			G.Call("TestMoon")
		end)
		button(8, 384, 11, "TOOL", Kit.Gray, function()
			G.Call("TestTool")
		end)
		button(9, 384, 11, "BUBBLE", Kit.Gray, function()
			Menus.Close()
			G.Call("TestBubble")
		end)
		button(11, 384, 11, "PARTS", Kit.Gray, function()
			G.Call("TestParts")
		end)
		button(10, 384, 11, "DRILL", Kit.Gray, function()
			G.Call("TestDrill")
			Hud.Toast("The big drill is ready again", Kit.Green)
		end)
		button(6, 384, 11, "CAVE", Kit.Gray, function()
			Menus.Close()
			if not G.Call("TestCave") then
				Hud.Toast("Stand on rock in the pit first", Kit.Red)
			end
		end)
	end
end

local function back()
	Kit.Button({ Name = "Back", Text = "◀ BACK", Color = Kit.Blue, Size = UDim2.fromOffset(180, 58), Position = UDim2.new(0, 5, 1, -60), Radius = 16, TextPad = 18, Parent = body }).Click(function()
		Menus.Show("Company")
	end)
end
function draw.Settings()
	local s = G.State
	title.Text = "SETTINGS"
	back()
	local set = s.Settings
	local function save(name, value)
		set[name] = value
		G.Call("Setting", name, value)
		Menus.Refresh()
	end
	local function button(i, y, columns, label, color, fn)
		Kit.Button({ Name = label, Text = label, Color = color, Size = UDim2.new(1 / columns, -10, 0, 84), Position = UDim2.new((i - 1) / columns, 5, 0, y), Radius = 16, TextPad = 20, Parent = body }).Click(fn)
	end
	local packs, at = Sound.Packs, 1
	for i, p in packs do
		if p.Id == Sound.PackId() then
			at = i
		end
	end
	button(1, 20, 2, "SOUND: " .. packs[at].Name, Kit.Blue, function()
		local n = packs[at % #packs + 1].Id
		Sound.SetPack(n)
		Sound.Click(3)
		save("Click", n)
	end)
	button(2, 20, 2, set.Music and "MUSIC: ON" or "MUSIC: OFF", Kit.Blue, function()
		Sound.Music(not set.Music)
		save("Music", not set.Music)
	end)
	button(1, 120, 2, "SONG: " .. Sound.Song(), Kit.Blue, function()
		save("Song" .. Vibe.Name, Sound.NextSong())
	end)
	button(2, 120, 2, "VIBE: " .. Vibe.Name, Vibe.Name == "Dusk" and Kit.Purple or Kit.Orange, function()
		Vibe.Set(Vibe.Name == "Dusk" and "Regular" or "Dusk")
		save("Vibe", Vibe.Name)
	end)
end

-- your team: they walk around outside your building
function draw.Team()
	local s = G.State
	title.Text = "HIRE A TEAM"
	for i, p in Config.Staff do
		local level = s.Staff[p.Id] or 0
		local row = card(4 + (i - 1) * 98, 88)
		row.Name = p.Id
		picture("Staff" .. p.Id, row, UDim2.fromOffset(68, 72), UDim2.fromOffset(8, 8), p.Color, 0.75)
		text({ Text = p.Name .. (level > 0 and "  level " .. level or ""), Size = UDim2.fromOffset(330, 36), Position = UDim2.fromOffset(86, 8), Parent = row })
		local now = level > 0 and " (+" .. math.floor(level * p.Per * 100 + 0.5) .. "%)" or " (+" .. math.floor(p.Per * 100 + 0.5) .. "% each)"
		text({ Text = p.Job .. now, Size = UDim2.fromOffset(400, 26), Position = UDim2.fromOffset(86, 50), TextColor3 = C(120, 112, 140), Parent = row })
		if level < Config.StaffMax then
			local cost = Config.StaffCost(level)
			local b = Kit.Button({ Name = "Hire", Text = (level == 0 and "HIRE " or "TRAIN ") .. Config.Money(cost), Color = s.Cash >= cost and Kit.Green or Kit.Gray, Size = UDim2.new(1, -520, 0, 68), Position = UDim2.fromOffset(508, 10), Radius = 16, TextPad = 20, Parent = row })
			b.Click(function()
				if G.State.Cash >= cost and ask("Hire", i) then
					Sound.Play(level == 0 and "Fanfare" or "Upgrade")
					win(level == 0 and p.Name:upper() .. " HIRED!" or p.Name:upper() .. " LEVEL " .. level + 1 .. "!", p.Color)
				else
					no(b)
				end
			end)
		else
			text({ Text = "MAX LEVEL", Size = UDim2.new(1, -530, 0, 38), Position = UDim2.fromOffset(514, 24), TextColor3 = C(40, 150, 62), TextXAlignment = Enum.TextXAlignment.Center, Parent = row })
		end
	end
	back()
	text({ Text = "Your team stays with you, even after the bell", Size = UDim2.new(1, -220, 0, 28), Position = UDim2.new(0, 210, 1, -46), TextColor3 = C(120, 112, 140), Parent = body })
end

function draw.Design()
	local s = G.State
	title.Text = "DESIGN YOUR COMPANY"
	local d = s.Design
	local function set(what, value)
		if ask("Design", what, value) then
			Sound.Play("Goal")
		end
	end
	local paint = Config.Paints[d.Paint] or Kit.Ink
	local sign = card(4, 92, paint)
	Kit.Label({ Text = Config.CompanyName(s, player.DisplayName), Size = UDim2.new(1, -60, 0, 60), Position = UDim2.fromOffset(30, 16), Stroke = 4, Parent = sign })
	-- the two halves of the name
	for i, info in { { "First", Config.NameFirst }, { "Last", Config.NameLast } } do
		local what, list = info[1], info[2]
		local box = New("Frame", { Name = what, Size = UDim2.new(0.5, -8, 0, 66), Position = UDim2.new((i - 1) * 0.5, 4, 0, 108), BackgroundColor3 = WHITE, Parent = body }, { Kit.Corner(16), Kit.Stroke(3, Kit.Ink, true) })
		text({ Text = list[d[what]] or "Pick a name", Size = UDim2.new(1, -170, 0, 36), Position = UDim2.fromOffset(85, 15), TextXAlignment = Enum.TextXAlignment.Center, Parent = box })
		for _, side in { -1, 1 } do
			Kit.Button({ Name = side < 0 and "Prev" or "Next", Text = side < 0 and "◀" or "▶", Color = Kit.Blue, Size = UDim2.fromOffset(66, 54), Position = side < 0 and UDim2.fromOffset(8, 6) or UDim2.new(1, -74, 0, 6), Radius = 14, TextPad = 16, Parent = box }).Click(function()
				set(what, (math.max(1, d[what]) - 1 + (d[what] == 0 and 0 or side)) % #list + 1)
			end)
		end
	end
	for i, color in Config.Paints do
		local picked = d.Paint == i
		local b = Kit.Button({ Name = "Paint" .. i, Text = picked and "✓" or nil, Color = color, Size = UDim2.new(1 / 8, -10, 0, 62), Position = UDim2.new((i - 1) / 8, 5, 0, 190), Radius = 16, TextPad = 12, Parent = body })
		b.Click(function()
			set("Paint", i)
		end)
	end
	for i, m in Config.Mascots do
		local mine = Config.HasMascot(s, m)
		local b = Kit.Button({ Name = m.Id, Color = d.Mascot == i and Kit.Green or mine and Kit.Purple or Kit.Gray, Size = UDim2.new(1 / 3, -10, 0, 62), Position = UDim2.new((i - 1) % 3 / 3, 5, 0, 268 + (i - 1) // 3 * 68), Radius = 16, Parent = body })
		picture("Mascot" .. m.Id, b.Face, UDim2.fromOffset(46, 46), UDim2.fromOffset(6, 4), Kit.Cream, 0.75)
		Kit.Label({ Text = m.Name, Size = UDim2.new(1, -72, 0, mine and 34 or 28), Position = UDim2.fromOffset(60, mine and 10 or 3), Parent = b.Face })
		if not mine then
			Kit.Label({ Text = m.Bears and "Beat a bear market" or "Ring the bell " .. (m.Bells > 1 and m.Bells .. " times" or "once"), Size = UDim2.new(1, -72, 0, 18), Position = UDim2.fromOffset(60, 32), Stroke = 2, Parent = b.Face })
		end
		b.Click(function()
			if mine then
				set("Mascot", i)
			else
				no(b)
			end
		end)
	end
	back()
	text({ Text = "Go look at your building!", Size = UDim2.new(1, -220, 0, 28), Position = UDim2.new(0, 210, 1, -46), TextColor3 = C(120, 112, 140), Parent = body })
end

---------------------------------------------------------------- OPEN AND CLOSE
function Menus.Refresh()
	if Menus.Open and G.State and G.Market then
		local list = body:FindFirstChild("List")
		local scroll = list and list.CanvasPosition
		body:ClearAllChildren()
		draw[Menus.Open]()
		if scroll and body:FindFirstChild("List") then
			body.List.CanvasPosition = scroll
		end
	end
end
function Menus.Show(id)
	if Menus.Open == id or G.Mode ~= "Play" or not G.State or not G.Market then
		return
	end
	Menus.Open = id
	screen.Enabled = true
	G.MenuOpen = true
	G.Fire("Menu")
	Menus.Refresh()
	Kit.Pop(panel, 0.85)
end
function Menus.Close()
	if Menus.Open then
		Menus.Open = nil
		screen.Enabled = false
		G.MenuOpen = false
		G.Fire("Menu")
	end
end

local INSIDE = { Audit = true, Buyer = true, Team = true } -- screens you reach from a pad's own screen
local function padUnder()
	local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if r then
		for _, p in Config.Pads do
			local d = r.Position - p.Pos
			if Vector3.new(d.X, 0, d.Z).Magnitude < Config.PadRadius and math.abs(d.Y) < 10 then
				return p.Menu or p.Id
			end
		end
	end
	return nil
end

function Menus.Start()
	root, screen = Kit.Screen("Menus", 20)
	screen.Enabled = false
	panel = New("Frame", { Name = "Panel", Size = UDim2.fromOffset(860, 560), Position = UDim2.fromScale(0.5, 0.52), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Kit.Cream, Active = true, Parent = root }, { Kit.Corner(28), Kit.Stroke(5, Kit.Ink, true) })
	local head = New("Frame", { Size = UDim2.new(1, 0, 0, 74), BackgroundColor3 = Kit.Blue, Parent = panel }, { Kit.Corner(28) })
	title = Kit.Label({ Text = "", Size = UDim2.new(1, -330, 0, 46), Position = UDim2.fromOffset(28, 14), TextXAlignment = Enum.TextXAlignment.Left, Parent = head })
	local cash = Kit.Label({ Text = "", Size = UDim2.fromOffset(190, 40), Position = UDim2.new(1, -294, 0, 17), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = C(190, 255, 170), Parent = head })
	Kit.Button({ Name = "Close", Text = "X", Color = Kit.Red, Size = UDim2.fromOffset(66, 62), Position = UDim2.new(1, -82, 0, 7), Radius = 18, TextPad = 14, Parent = panel }).Click(function()
		left = padUnder()
		Menus.Close()
	end)
	body = New("Frame", { Name = "Body", Size = UDim2.new(1, -36, 1, -98), Position = UDim2.fromOffset(18, 86), BackgroundTransparency = 1, Parent = panel })

	local byPad = false
	G.On("OpenMenu", function(id)
		byPad = false
		Menus.Show(id)
	end)
	G.On("State", function()
		cash.Text = Config.Money(G.State.Cash)
		Menus.Refresh()
	end)
	G.On("Market", function()
		if Menus.Open == "Market" or Menus.Open == "Ride" then
			Menus.Refresh()
		end
	end)
	G.On("Mode", function()
		if G.Mode ~= "Play" then
			Menus.Close()
		end
	end)
	task.spawn(function()
		while true do
			task.wait(0.1)
			local pad = padUnder()
			if (pad == "Market" or pad == "Ride") and G.Bear and World.Now == 1 then
				pad = nil -- the bear is standing in the way
			end
			if not pad then
				left = nil
				if byPad then
					byPad = false
					Menus.Close()
				end
			elseif pad ~= left and (not Menus.Open or byPad and Menus.Open ~= pad and not INSIDE[Menus.Open]) and G.Mode == "Play" then
				left = nil
				byPad = true
				Menus.Show(pad)
				Sound.Click(2)
			end
		end
	end)
end

return Menus
