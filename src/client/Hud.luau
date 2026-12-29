-- Cash, company value, the bag, the 'what next' line, the DIG and GO UP buttons, and news.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Config)
local G = require(script.Parent.G)
local Sound = require(script.Parent.Sound)
local Kit = require(script.Parent.Kit)
local World = require(script.Parent.World)
local Dig = require(script.Parent.Dig)

local Hud = {}
local New = Kit.New
local player = Players.LocalPlayer
local root, screen, top
local setCash, cashPill, goalPill, goalBar, goalLabel
local valueBar, valueLabel, valuePill, bagPill, bagFill, bagLabel
local lastCash

function Hud.Top()
	return top
end
local function under() -- are we down in the pit?
	local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return r ~= nil and r.Position.Y < -1
end

---------------------------------------------------------------- WHAT NEXT?
local function nextBuy(s)
	local options = {}
	for _, g in Config.Gear do
		local n = g.List[s[g.Id] + 1]
		if n and (g.Id ~= "Vault" or s.Sold >= 4) then
			table.insert(options, { Name = n.Name, Cost = n.Cost, Pad = "Gear" })
		end
	end
	if s.Sold >= 3 then
		for i, m in Config.Mines do
			if not s.Mines[m.Id] then
				table.insert(options, { Name = m.Name, Cost = m.Cost, Pad = "Deals" })
				break
			end
		end
	end
	table.sort(options, function(a, b)
		return a.Cost < b.Cost
	end)
	return options[1]
end

local function goalNow(s)
	local count, cap = Config.Count(s.InBag), Config.Bags[s.Bag].Size
	local target = Config.Target(s.IPOs)
	if G.Bear and not under() and World.Now == 1 then
		return "Hit the bear's yellow spots!", 1, "Bear"
	elseif G.Bull and count > 0 then
		return "Double prices! Sell your ore now", 1, "Market"
	elseif G.Bubble and World.Now == 1 and (s.InBag[G.Bubble] or 0) + (s.InVault[G.Bubble] or 0) > 0 then
		return under() and "Go up and sell your " .. Config.Ore[G.Bubble].Name .. " before it pops!" or "Sell your " .. Config.Ore[G.Bubble].Name .. " before it pops!", 1, "Market"
	elseif G.Want and World.Now == 1 and (s.InBag.Wood or 0) < G.Want and count < cap then
		return under() and "Go up and chop wood in the FOREST" or "Chop wood in the FOREST  " .. (s.InBag.Wood or 0) .. " / " .. G.Want, (s.InBag.Wood or 0) / G.Want, "Forest"
	elseif G.Want and World.Now == 1 and not under() and Config.CanMake(s, G.WantFor) > 0 then
		return "You have the parts! Go to the WORKBENCH", 1, "Work"
	elseif s.Value >= target then
		local ready, list = Config.Ready(s)
		if ready then
			return "Worth " .. Config.Money(s.Value) .. "! RING THE BELL!", 1, "Bell"
		elseif not list[2].Done or not list[3].Done then
			return "Get ready for investors at THE BELL", 1, "Bell"
		end
		return "Finish a day with a profit, then ring the bell", 1, count >= cap and "Market" or nil
	elseif s.Dug == 0 and s.Sold == 0 then
		return "Jump in! Hold on a block to dig", 0, "Pit"
	elseif count >= cap and s.Sold > 0 and s.Rides == 0 and World.Now == 1 and not under() then
		return "Try the GOLDEN CART to sell for more!", 1, "Ride"
	elseif count >= cap then
		return under() and "Bag full! Tap GO UP" or "Bag full! Go to the MARKET", 1, "Market"
	elseif s.Sold == 0 then
		return count == 0 and "Fill your bag! Crystals pay the most" or "Fill your bag! Hit the yellow spot", count / cap, count == 0 and "Pit" or nil
	end
	local n = nextBuy(s)
	if n then
		if s.IPOs >= 1 and not s.Moon and s.Tool >= 3 and s.Cash < n.Cost then
			return "The Moon is open! Take the ROCKET", 1, "Rocket"
		end
		if s.Cash >= n.Cost then
			return n.Name .. " is ready to buy!", 1, n.Pad
		end
		if #s.Gadgets > 0 and not under() then
			return "Sell your " .. Config.Gadget[s.Gadgets[1].Id].Name .. " at the MARKET", 1, "Market"
		elseif s.Crafts == 0 and s.Rides > 0 and World.Now == 1 and not under() then
			return "Make something at the WORKBENCH!", 1, "Work"
		end
		if s.Drills == 0 and s.Rides > 0 and s.Tool >= Config.Drill.Tool and World.Now == 1 and not under() and s.Cash >= Config.DrillGoal(s) * Config.Drill.Deposit then
			return "Borrow THE BIG DRILL from the bank!", 1, "Drill"
		end
		return "Next: " .. n.Name .. "  " .. Config.Money(n.Cost), s.Cash / n.Cost, nil
	end
	return "Grow to " .. Config.Money(target) .. " and ring the bell", s.Value / target, nil
end

function Hud.Refresh()
	local s = G.State
	if not s or G.Mode ~= "Play" then
		return
	end
	setCash(s.Cash, lastCash == nil)
	if lastCash and s.Cash > lastCash + 20 then
		Kit.Pop(cashPill, 1.12)
	end
	lastCash = s.Cash

	local target = Config.Target(s.IPOs)
	valueLabel.Text = Config.Money(s.Value) .. " / " .. Config.Money(target)
	Kit.Tween(valueBar, 0.4, { Size = UDim2.fromScale(math.clamp(s.Value / target, 0.04, 1), 1) })

	local count, cap = Config.Count(s.InBag), Config.Bags[s.Bag].Size
	local full = count >= cap
	local text = count .. " / " .. cap
	if bagLabel.Text ~= text then
		bagLabel.Text = text
		Kit.Pop(bagPill, full and 1.25 or 1.05)
	end
	Kit.Tween(bagFill, 0.2, { Size = UDim2.fromScale(math.clamp(count / cap, 0.02, 1), 1) })
	bagFill.BackgroundColor3 = full and Kit.Red or Kit.Orange
end
local function refreshGoal()
	local s = G.State
	if not s then
		return
	end
	local text, progress, pad = goalNow(s)
	goalPill.Visible = pad ~= "Bear" -- the bear's own bar goes here
	if goalLabel.Text ~= text then
		goalLabel.Text = text
		Kit.Pop(goalPill, 1.08)
	end
	goalBar.Size = UDim2.fromScale(math.clamp(progress, 0, 1), 1)
	goalBar.BackgroundColor3 = progress >= 1 and Kit.Green or Kit.Orange
	if pad == "Bear" then
		World.Guide(nil)
	elseif pad == "Pit" then
		World.Guide(Config.Worlds[World.Now].Origin + Vector3.new(0, 0, 32), Kit.Yellow)
	elseif pad then
		local p = World.PadFor(pad)
		World.Guide(p.Pos, p.Color)
	else
		World.Guide(nil)
	end
end

---------------------------------------------------------------- MESSAGES
local toastNow
function Hud.Toast(text, color)
	if toastNow then
		toastNow:Destroy()
	end
	local pill = New("Frame", { Size = UDim2.fromOffset(470, 42), Position = UDim2.new(0.5, 0, 0, 200), AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = typeof(color) == "Color3" and color or Kit.Purple, Parent = top }, { Kit.Corner(21), Kit.Stroke(3, Kit.Ink, true) })
	toastNow = pill
	Kit.Label({ Text = text, Size = UDim2.new(1, -28, 1, -12), Position = UDim2.fromOffset(14, 6), Stroke = 2, Parent = pill })
	Kit.Pop(pill, 0.8)
	task.delay(3, pill.Destroy, pill)
end

-- news slides in under the goal line
local newsNow
local function showNews(n)
	if not G.State or G.State.Sold == 0 or G.Bubble or G.Bear or G.Bull or G.Mode ~= "Play" then
		return -- one thing at a time for new players
	end
	local since = os.clock()
	while G.MenuOpen and os.clock() - since < 20 do -- don't cover the menus
		task.wait(0.2)
	end
	if G.MenuOpen or G.Bubble or G.Bear or G.Mode ~= "Play" then
		return
	end
	if newsNow then
		newsNow:Destroy()
	end
	local ore = Config.Ore[n.Ore]
	local color = n.Up and (n.Viral and Kit.Purple or Color3.fromRGB(46, 150, 74)) or Color3.fromRGB(196, 62, 72)
	local card = New("Frame", { Name = "News", Size = UDim2.fromOffset(600, 72), Position = UDim2.new(0.5, 0, 0, -90), AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = color, Parent = top }, { Kit.Corner(20), Kit.Stroke(4, Kit.Ink, true) })
	newsNow = card
	New("Frame", { Size = UDim2.fromOffset(40, 40), Position = UDim2.new(0, 18, 0.5, -20), Rotation = 12, BackgroundColor3 = ore.Color, Parent = card }, { Kit.Corner(10), Kit.Stroke(3, Color3.new(1, 1, 1), true) })
	Kit.Label({ Text = n.Text, Size = UDim2.new(1, -92, 0, 30), Position = UDim2.fromOffset(74, 7), TextXAlignment = Enum.TextXAlignment.Left, Stroke = 2, Parent = card })
	Kit.Label({ Text = ore.Name .. (n.Up and (n.Viral and " is going VIRAL! ▲▲▲" or " price is climbing ▲") or " price is dropping ▼"), Size = UDim2.new(1, -92, 0, 24), Position = UDim2.fromOffset(74, 40), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Kit.Yellow, Stroke = 2, Parent = card })
	Kit.Tween(card, 0.4, { Position = UDim2.new(0.5, 0, 0, 122) }, Enum.EasingStyle.Back)
	Sound.Play(n.Up and "Order" or "Wrong", 1, 0.7)
	task.delay(6, function()
		if card.Parent then
			Kit.Tween(card, 0.3, { Position = UDim2.new(0.5, 0, 0, -90) })
			task.wait(0.3)
			card:Destroy()
		end
	end)
end

-- end of the day: money in, money out
local function showReport(r)
	while G.MenuOpen or G.Mode ~= "Play" do
		task.wait(0.3)
	end
	local function sum(t)
		local n = 0
		for _, v in t do
			n += v
		end
		return n
	end
	local card = New("TextButton", { Name = "Report", Text = "", AutoButtonColor = false, Size = UDim2.fromOffset(300, r.Bonus > 0 and 236 or 196), Position = UDim2.new(1, 320, 0, 96), AnchorPoint = Vector2.new(1, 0), BackgroundColor3 = Kit.Cream, Parent = top }, { Kit.Corner(20), Kit.Stroke(4, Kit.Ink, true) })
	local function line(y, a, b, color, h)
		Kit.Label({ Text = a, Size = UDim2.new(0.55, -18, 0, h or 28), Position = UDim2.fromOffset(18, y), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Kit.Ink, Stroke = 0, Parent = card })
		Kit.Label({ Text = b, Size = UDim2.new(0.45, -18, 0, h or 28), Position = UDim2.new(0.55, 0, 0, y), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = color, Stroke = 0, Parent = card })
	end
	local green, red = Color3.fromRGB(40, 150, 62), Color3.fromRGB(206, 58, 66)
	Kit.Label({ Text = "DAY " .. r.Day .. " CASH FLOW", Size = UDim2.new(1, -36, 0, 34), Position = UDim2.fromOffset(18, 12), TextColor3 = Kit.Ink, Stroke = 0, Parent = card })
	line(56, "Cash in", "+" .. Config.Money(sum(r.In)), green)
	line(90, "Cash out", "-" .. Config.Money(sum(r.Out)), red)
	New("Frame", { Size = UDim2.new(1, -36, 0, 3), Position = UDim2.fromOffset(18, 126), BackgroundColor3 = Kit.Ink, Parent = card })
	line(138, "Net cash", Config.Money(r.Profit), r.Profit >= 0 and green or red, 36)
	if r.Bonus > 0 then
		line(188, "Happy investors", "+" .. Config.Money(r.Bonus), green)
	end
	Sound.Play("Star")
	Kit.Tween(card, 0.45, { Position = UDim2.new(1, -16, 0, 96) }, Enum.EasingStyle.Back)
	local gone = false
	local function close()
		if not gone then
			gone = true
			Kit.Tween(card, 0.3, { Position = UDim2.new(1, 320, 0, 96) })
			task.delay(0.32, card.Destroy, card)
		end
	end
	card.Activated:Connect(close)
	task.delay(8, close)
end

---------------------------------------------------------------- BUILD IT
function Hud.Start()
	root, screen = Kit.Screen("Hud", 4)
	top = Kit.Screen("Popups", 30)

	cashPill = New("Frame", { Name = "Cash", Size = UDim2.fromOffset(270, 62), Position = UDim2.new(0.5, 0, 0, 10), AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = Color3.new(1, 1, 1), Parent = root }, {
		Kit.Corner(31), Kit.Stroke(4, Kit.Ink, true),
		New("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(150, 236, 110), Color3.fromRGB(70, 190, 80)) }),
	})
	setCash = Kit.Counter(Kit.Label({ Text = "$0", Size = UDim2.new(1, -30, 1, -14), Position = UDim2.fromOffset(15, 7), Parent = cashPill }), Config.Money)

	goalPill = New("Frame", { Name = "Next", Size = UDim2.fromOffset(450, 38), Position = UDim2.new(0.5, 0, 0, 82), AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = Kit.Ink, Parent = root }, { Kit.Corner(19), Kit.Stroke(3, Kit.Ink, true) })
	goalBar = New("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Kit.Orange, Parent = goalPill }, { Kit.Corner(19) })
	goalLabel = Kit.Label({ Text = "", Size = UDim2.new(1, -24, 1, -10), Position = UDim2.fromOffset(12, 5), ZIndex = 2, Stroke = 2, Parent = goalPill })

	-- your company: tap it to see more
	valuePill = New("TextButton", { Name = "Company", Text = "", AutoButtonColor = false, Size = UDim2.fromOffset(280, 66), Position = UDim2.new(1, -16, 0, 14), AnchorPoint = Vector2.new(1, 0), BackgroundColor3 = Kit.Ink, Parent = root }, { Kit.Corner(20), Kit.Stroke(4, Color3.new(1, 1, 1), true) })
	Kit.Label({ Text = "COMPANY VALUE", Size = UDim2.new(1, -20, 0, 22), Position = UDim2.fromOffset(10, 6), TextColor3 = Kit.Yellow, Stroke = 2, Parent = valuePill })
	local track = New("Frame", { Size = UDim2.new(1, -24, 0, 26), Position = UDim2.fromOffset(12, 32), BackgroundColor3 = Color3.fromRGB(84, 74, 112), Parent = valuePill }, { Kit.Corner(13) })
	valueBar = New("Frame", { Size = UDim2.fromScale(0.04, 1), BackgroundColor3 = Kit.Purple, Parent = track }, { Kit.Corner(13) })
	valueLabel = Kit.Label({ Text = "", Size = UDim2.new(1, -10, 1, -4), Position = UDim2.fromOffset(5, 2), ZIndex = 2, Stroke = 2, Parent = track })
	valuePill.Activated:Connect(function()
		Sound.Click(0)
		G.Fire("OpenMenu", "Company")
	end)

	bagPill = New("Frame", { Name = "Bag", Size = UDim2.fromOffset(190, 74), Position = UDim2.fromOffset(16, 84), BackgroundColor3 = Kit.Ink, Parent = root }, { Kit.Corner(20), Kit.Stroke(4, Color3.new(1, 1, 1), true) })
	Kit.Label({ Text = "BAG", Size = UDim2.new(1, -20, 0, 22), Position = UDim2.fromOffset(10, 6), TextColor3 = Kit.Yellow, Stroke = 2, Parent = bagPill })
	local bagTrack = New("Frame", { Size = UDim2.new(1, -24, 0, 32), Position = UDim2.fromOffset(12, 32), BackgroundColor3 = Color3.fromRGB(84, 74, 112), Parent = bagPill }, { Kit.Corner(14) })
	bagFill = New("Frame", { Size = UDim2.fromScale(0.02, 1), BackgroundColor3 = Kit.Orange, Parent = bagTrack }, { Kit.Corner(14) })
	bagLabel = Kit.Label({ Text = "", Size = UDim2.new(1, -10, 1, -4), Position = UDim2.fromOffset(5, 2), ZIndex = 2, Stroke = 2, Parent = bagTrack })

	-- right thumb, above the jump button
	local dig = Kit.Button({ Name = "Dig", Text = "DIG", Color = Kit.Orange, Size = UDim2.fromOffset(150, 120), Position = UDim2.new(1, -30, 1, -190), AnchorPoint = Vector2.new(1, 1), Radius = 34, TextPad = 40, Parent = root })
	dig.Button.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			Dig.Button(true)
			local conn
			conn = UserInputService.InputEnded:Connect(function(over)
				if over == input then
					conn:Disconnect()
					Dig.Button(false)
				end
			end)
		end
	end)
	local up = Kit.Button({ Name = "GoUp", Text = "GO UP ▲", Color = Kit.Blue, Size = UDim2.fromOffset(190, 66), Position = UDim2.fromOffset(16, 172), Radius = 20, TextPad = 18, Parent = root })
	up.Click(function()
		if G.Call("Lift") then
			Sound.Play("Whoosh")
			local cam = workspace.CurrentCamera
			cam.CFrame = Config.LiftIn(World.Now) * CFrame.new(0, 6, 12) * CFrame.Angles(-0.25, 0, 0) -- face the shops
			Kit.Burst(top, UDim2.fromScale(0.5, 0.5), Kit.Blue, 16, 320)
		end
	end)

	local jobs = Kit.Button({ Name = "Jobs", Text = "JOBS", Color = Kit.Purple, Size = UDim2.fromOffset(190, 66), Position = UDim2.fromOffset(16, 172), Radius = 20, TextPad = 18, Parent = root })
	jobs.Click(function()
		G.Fire("OpenMenu", "Jobs")
	end)
	local dot = New("Frame", { Name = "Ready", Size = UDim2.fromOffset(30, 30), Position = UDim2.new(1, -20, 0, -10), BackgroundColor3 = Kit.Red, ZIndex = 3, Visible = false, Parent = jobs.Button }, { Kit.Corner(15), Kit.Stroke(3, Color3.new(1, 1, 1), true) })
	Kit.Label({ Text = "!", Size = UDim2.fromScale(1, 1), Stroke = 0, ZIndex = 4, Parent = dot })

	local pulse = 0
	RunService.Heartbeat:Connect(function(dt)
		if not screen.Enabled then
			return
		end
		local below = under()
		up.Button.Visible = below
		local s = G.State
		jobs.Button.Visible = not below and s ~= nil and (s.Sold >= 2 or s.Gift)
		if jobs.Button.Visible then
			local ready = s.Gift
			for _, j in s.Jobs do
				ready = ready or j.Have >= j.Need and not j.Paid
			end
			dot.Visible = ready
		end
		dig.Button.Visible = below and -- (the bear has to be tapped on its yellow spots)
			 UserInputService.PreferredInput == Enum.PreferredInput.Touch
		pulse += dt
		if pulse > 0.25 then
			pulse = 0
			refreshGoal()
		end
	end)

	local function visible()
		screen.Enabled = G.Mode == "Play" and not G.MenuOpen
		if screen.Enabled then
			Hud.Refresh()
		end
	end
	visible()
	G.On("Mode", visible)
	G.On("Menu", visible)
	G.On("State", Hud.Refresh)
	G.On("Toast", Hud.Toast)
	G.On("News", showNews)
	G.On("Report", showReport)
	local function full()
		Sound.Play("Wrong", 1, 0.7)
		Kit.Pop(bagPill, 1.3)
		Kit.Float(top, "BAG FULL!", UDim2.fromScale(0.5, 0.4), Kit.Red, 70, 0.5)
		Kit.Pop(up.Button, 1.25)
	end
	G.On("Full", full)
	G.On("BagFull", function()
		Sound.Play("Goal")
		Kit.Float(top, "BAG FULL! GO SELL!", UDim2.fromScale(0.5, 0.4), Kit.Orange, 70, 1)
		Kit.Pop(up.Button, 1.25)
	end)
	local burnAt = 0
	G.On("Burn", function()
		if os.clock() - burnAt > 0.4 then
			burnAt = os.clock()
			Sound.Play("Slice", 0.6, 0.5)
			Dig.Shake(0.3)
			Kit.Float(top, "HOT! HOT!", UDim2.fromScale(0.5, 0.45), Kit.Red, 60, 0.2)
		end
	end)
	G.On("JobDone", function()
		Sound.Play("Goal")
		Hud.Toast("Job done! Tap JOBS to get paid", Kit.Green)
	end)
	G.On("NewOre", function(id)
		local ore = Config.Ore[id]
		local wait = math.max(0, (G.BannerUntil or 0) - os.clock())
		G.BannerUntil = os.clock() + wait + 2.2
		task.wait(wait)
		Sound.Play("Fanfare", 1.1, 0.8)
		Kit.Float(top, "NEW ORE: " .. ore.Name:upper() .. "!", UDim2.fromScale(0.5, 0.32), ore.Color:Lerp(Color3.new(1, 1, 1), 0.2), 74, 1.6)
		Kit.Float(top, "Used for " .. ore.For, UDim2.fromScale(0.5, 0.42), Color3.new(1, 1, 1), 40, 1.8)
		Kit.Burst(top, UDim2.fromScale(0.5, 0.32), ore.Color, 20, 320)
	end)
end

return Hud
