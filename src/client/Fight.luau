-- Everything you see and feel in a fight: hits, monster loot, and the bear market.
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")

local Config = require(game:GetService("ReplicatedStorage").Config)
local G = require(script.Parent.G)
local Sound = require(script.Parent.Sound)
local Kit = require(script.Parent.Kit)
local World = require(script.Parent.World)
local Hud = require(script.Parent.Hud)
local Dig = require(script.Parent.Dig)

local Fight = {}
local New = Kit.New
local V = Vector3.new
local C = Color3.fromRGB
local player = Players.LocalPlayer
local rng = Random.new()
local mobs = workspace:WaitForChild("Monsters")
local tint = New("ColorCorrectionEffect", { Name = "MarketMood", Parent = Lighting })
local bar, fill, label, clock, hearts
local mood = { Kind = "None", Ends = 0 }

local function boss()
	for _, m in mobs:GetChildren() do
		if m:GetAttribute("Boss") then
			return m
		end
	end
	return nil
end

-- a monster blinks white when you hit it
local function flash(body, crit)
	if body:FindFirstChild("Blink") then
		return
	end
	local h = New("Highlight", { Name = "Blink", FillColor = crit and Kit.Yellow or Color3.new(1, 1, 1), FillTransparency = 0.25, OutlineTransparency = 1, DepthMode = Enum.HighlightDepthMode.Occluded, Parent = body })
	task.delay(0.08, h.Destroy, h)
	Sound.Play("SquishyLow", crit and 0.9 or 0.7, 0.7)
end

local function slam(info)
	for _, spot in info.Spots do
		if info.Warn > 0 then -- run out of the circle!
			local wide = Config.Boss.Radius * 2
			local outer = New("Part", { Shape = Enum.PartType.Cylinder, Size = V(0.3, wide, wide), CFrame = CFrame.new(spot + V(0, 0.55, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = Kit.Red, Material = Enum.Material.Neon, Transparency = 0.6, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Parent = World.Folder })
			local inner = outer:Clone()
			inner.Size, inner.Transparency = V(0.4, 1, 1), 0.2
			inner.Parent = World.Folder
			Kit.Tween(inner, info.Warn, { Size = V(0.4, wide, wide) }, Enum.EasingStyle.Linear)
			task.delay(info.Warn, function()
				outer:Destroy()
				inner:Destroy()
			end)
		end
		task.delay(info.Warn, function()
			Dig.Chunks(spot + V(0, 1, 0), C(150, 120, 90), 14, 50)
		end)
	end
	task.delay(info.Warn, function()
		Sound.Play("Crash", 0.6, 0.9)
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root and root.Position.Y > -10 then
			Dig.Shake(math.clamp(1.4 - (root.Position - Config.Boss.Pos).Magnitude / 80, 0, 1))
		end
	end)
end

-- a ring rolls out over the ground: jump over it!
local function ring(info)
	local spokes, count = {}, 40
	for i = 1, count do
		spokes[i] = New("Part", { Material = Enum.Material.Neon, Color = Kit.Yellow, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Parent = World.Folder })
	end
	Sound.Play("Crash", 0.8, 0.8)
	Dig.Shake(0.3)
	local start = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local r = (os.clock() - start) * info.Speed
		if r > info.Reach then
			conn:Disconnect()
			for _, p in spokes do
				p:Destroy()
			end
			return
		end
		local wide = r * 2 * math.pi / count + 0.4
		for i, p in spokes do
			local turn = CFrame.Angles(0, i / count * math.pi * 2, 0)
			p.Size = V(wide, 1.6, 0.9)
			p.CFrame = CFrame.new(info.From + V(0, 1, 0)) * turn * CFrame.new(0, 0, r)
		end
	end)
end

local function hurt(from)
	Dig.Shake(0.7)
	Sound.Play("Slice", 0.6, 0.7)
	Kit.Float(Hud.Top(), "OUCH!", UDim2.fromScale(0.5, 0.45), Kit.Red, 74, 0.25)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if root then
		local away = V(root.Position.X - from.X, 0, root.Position.Z - from.Z)
		root.AssemblyLinearVelocity = (away.Magnitude > 0.5 and away.Unit or V(0, 0, 1)) * 38 + V(0, 34, 0)
	end
end

-- the bear is about to run down this lane: get out of it!
local function charge(info)
	local d = info.To - info.From
	local long = d.Magnitude + 8
	local lane = CFrame.lookAt(info.From + d / 2 + V(0, 0.6, 0), info.To + V(0, 0.6, 0))
	local outer = New("Part", { Size = V(info.Wide, 0.3, long), CFrame = lane, Color = Kit.Red, Material = Enum.Material.Neon, Transparency = 0.6, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Parent = World.Folder })
	local inner = outer:Clone()
	inner.Size, inner.Transparency, inner.CFrame = V(info.Wide, 0.4, 1), 0.2, lane * CFrame.new(0, 0, long / 2)
	inner.Parent = World.Folder
	Kit.Tween(inner, info.Warn, { Size = V(info.Wide, 0.4, long), CFrame = lane }, Enum.EasingStyle.Linear)
	Sound.Play("Horn", 0.7, 0.8)
	task.wait(info.Warn)
	outer:Destroy()
	inner:Destroy()
	Sound.Play("Whoosh", 0.7, 1)
	Dig.Shake(0.5)
end
local function bonk(at)
	Sound.Play("Crash", 0.7, 1)
	Dig.Shake(1)
	Dig.Kick(8)
	Dig.Chunks(at, Kit.Yellow, 20, 50)
	Kit.Float(Hud.Top(), "BONK! It missed everyone!", UDim2.fromScale(0.5, 0.5), Kit.Yellow, 70, 1)
end

-- a ball of bad news: hit it in the air and it flies back
local circles = {}
local function throw(info)
	local wide = Config.Boss.Radius * 1.6
	local outer = New("Part", { Shape = Enum.PartType.Cylinder, Size = V(0.3, wide, wide), CFrame = CFrame.new(info.Spot + V(0, 0.55, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = Kit.Orange, Material = Enum.Material.Neon, Transparency = 0.6, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Parent = World.Folder })
	local inner = outer:Clone()
	inner.Size, inner.Transparency = V(0.4, 1, 1), 0.2
	inner.Parent = World.Folder
	circles[info.Id] = { outer, inner }
	Kit.Tween(inner, info.Time, { Size = V(0.4, wide, wide) }, Enum.EasingStyle.Linear)
	Sound.Play("Whoosh", 0.8, 0.9)
	if info.UserId == player.UserId then
		Kit.Float(Hud.Top(), "BAD NEWS! HIT IT BACK!", UDim2.fromScale(0.5, 0.36), Kit.Orange, 72, 1)
	end
	task.wait(info.Time)
	if circles[info.Id] then
		circles[info.Id] = nil
		outer:Destroy()
		inner:Destroy()
		Dig.Chunks(info.Spot + V(0, 1, 0), Kit.Red, 16, 50)
		Sound.Play("Crash", 0.8, 0.8)
		Dig.Shake(0.4)
	end
end
local function returned(info)
	for _, p in circles[info.Id] or {} do
		p:Destroy()
	end
	circles[info.Id] = nil
	Dig.Chunks(info.At, Kit.Yellow, 16, 44)
	Sound.Play("Fanfare", 1.3, 0.6)
	Sound.Play("Crash", 1.2, 0.8)
	Dig.Shake(0.8)
	Dig.Kick(8)
	if info.UserId == player.UserId then
		Kit.Float(Hud.Top(), "RIGHT BACK AT YOU!", UDim2.fromScale(0.5, 0.36), Kit.Yellow, 84, 0.9)
	end
end

-- coins shower down when the bear is beaten
local function gold()
	for i = 1, 70 do
		task.delay(i * 0.025, function()
			local at = Config.Boss.Pos + V(rng:NextNumber(-34, 34), rng:NextNumber(34, 50), rng:NextNumber(-22, 22))
			local p = New("Part", { Shape = Enum.PartType.Cylinder, Size = V(0.35, 2, 2), Color = C(255, 208, 64), Material = Enum.Material.Foil, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Position = at, AssemblyAngularVelocity = rng:NextUnitVector() * 12, AssemblyLinearVelocity = V(0, -14, 0), Parent = World.Folder })
			task.delay(1.6, p.Destroy, p)
			if i % 6 == 0 then
				Sound.Play("Coin", 0.8 + rng:NextNumber() * 0.6, 0.5)
			end
		end)
	end
end

local function setMood(info)
	mood = { Kind = info.Kind, Ends = os.clock() + (info.Time or 0), Time = info.Time }
	G.Bear, G.Bull = info.Kind == "Bear", info.Kind == "Bull"
	Hud.Refresh()
	if info.Kind == "Bear" or info.Kind == "Bull" then
		G.BannerUntil = os.clock() + 2.8
	end
	local top = Hud.Top()
	if info.Kind == "Bear" then
		Kit.Tween(tint, 1, { TintColor = C(255, 196, 196), Saturation = -0.25 })
		if G.Mode == "Play" then
			Kit.Float(top, "BEAR MARKET!", UDim2.fromScale(0.5, 0.36), Kit.Red, 120, 1.8)
			Kit.Float(top, "A giant bear crashed the prices. Beat it together!", UDim2.fromScale(0.5, 0.5), Color3.new(1, 1, 1), 42, 2.4)
		end
		Sound.Play("Horn", 0.5, 1)
	elseif info.Kind == "Bull" then
		Kit.Tween(tint, 0.6, { TintColor = C(255, 246, 214), Saturation = 0.15 })
		Sound.Play("Fanfare")
		gold()
		if G.Mode == "Play" then
			Kit.Float(top, "BULL RUN!", UDim2.fromScale(0.5, 0.36), Kit.Yellow, 130, 1.8)
			Kit.Float(top, (info.Top and info.Top .. " hit the hardest! " or "") .. "Everything sells for double!", UDim2.fromScale(0.5, 0.5), Color3.new(1, 1, 1), 42, 2.6)
		end
	else
		Kit.Tween(tint, 1, { TintColor = Color3.new(1, 1, 1), Saturation = 0 })
		if info.Kind == "Lost" then
			Hud.Toast(info.Out and "The bear beat everyone! Prices stay low for a bit" or "The bear got away. Prices are still low!", Kit.Red)
		end
	end
end

local function refresh()
	local left = math.max(0, mood.Ends - os.clock())
	local b = mood.Kind == "Bear" and boss()
	local lives = player:GetAttribute("BearLives") or Config.Boss.Lives
	bar.Visible = (b ~= nil and b ~= false or mood.Kind == "Bull") and left > 0
	if not bar.Visible then
		return
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local under = root and (root.Position.Y < -2 or World.Now == 2)
	bar.Position = UDim2.new(0.5, 0, 0, 130)
	clock.Text = string.format("%d:%02d", left // 60, left % 60)
	hearts.Visible = b ~= nil and b ~= false and not under
	if b then
		bar.Position = UDim2.new(0.5, 0, 0, under and 130 or 82)
		label.Text = under and (World.Now == 2 and "BEAR ON EARTH! FLY HOME TO FIGHT" or "BEAR MARKET! GO UP TO FIGHT") or b:GetAttribute("Dizzy") and "IT'S DIZZY! HIT IT NOW!" or lives <= 0 and "YOU'RE OUT! CHEER FOR THE OTHERS" or "HIT THE YELLOW SPOTS!"
		hearts.Text = lives > 0 and string.rep("♥", lives) or "OUT"
		fill.BackgroundColor3 = b:GetAttribute("Dizzy") and Kit.Orange or Kit.Red
		fill.Size = UDim2.fromScale(math.clamp(b:GetAttribute("HP") / b:GetAttribute("Max"), 0.02, 1), 1)
	else
		label.Text = "BULL RUN! SELL NOW FOR 2X"
		fill.BackgroundColor3 = Kit.Orange
		fill.Size = UDim2.fromScale(math.clamp(left / mood.Time, 0.02, 1), 1)
	end
end

function Fight.Start()
	local root, screen = Kit.Screen("FightHud", 5)
	bar = New("Frame", { Name = "MoodBar", Size = UDim2.fromOffset(560, 46), Position = UDim2.new(0.5, 0, 0, 130), AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = Kit.Ink, Visible = false, Parent = root }, { Kit.Corner(23), Kit.Stroke(4, Kit.Ink, true) })
	fill = New("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Kit.Red, Parent = bar }, { Kit.Corner(23) })
	label = Kit.Label({ Text = "", Size = UDim2.new(1, -130, 1, -12), Position = UDim2.fromOffset(22, 6), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2, Parent = bar })
	clock = Kit.Label({ Text = "", Size = UDim2.fromOffset(80, 34), Position = UDim2.new(1, -98, 0, 6), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 2, Parent = bar })
	hearts = Kit.Label({ Name = "Lives", Text = "", Size = UDim2.fromOffset(110, 52), Position = UDim2.new(1, 12, 0, -3), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Kit.Red, Stroke = 4, Parent = bar })
	RunService.Heartbeat:Connect(function()
		screen.Enabled = G.Mode == "Play" and not G.MenuOpen
		refresh()
	end)
	G.On("MobHit", flash)
	G.On("Slam", slam)
	G.On("Ring", ring)
	G.On("Hurt", hurt)
	G.On("Charge", charge)
	G.On("Bonk", bonk)
	G.On("Throw", throw)
	G.On("Return", returned)
	G.On("Ambush", function(name)
		Sound.Play("Crash", 1.1, 0.7)
		Dig.Shake(0.5)
		Kit.Float(Hud.Top(), name:upper() .. "!", UDim2.fromScale(0.5, 0.36), Kit.Red, 70, 0.8)
	end)
	G.On("Mood", setMood)
	G.On("Poof", function(at)
		Dig.Chunks(at, C(230, 226, 240), 16, 34)
		Sound.Play("Drop", 0.6, 1)
	end)
	G.On("Timber", function(at) -- the trunk tips over
		local trunk = New("Part", { Size = V(3.2, 9, 3.2), Position = at, Color = C(150, 98, 58), Material = Enum.Material.Wood, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Parent = World.Folder })
		local turn = CFrame.Angles(0, rng:NextNumber(0, 6), 0)
		Kit.Tween(trunk, 0.5, { CFrame = CFrame.new(at - V(0, 2, 0)) * turn * CFrame.new(4, 0, 0) * CFrame.Angles(0, 0, -math.pi / 2) }, Enum.EasingStyle.Bounce)
		task.delay(0.9, trunk.Destroy, trunk)
		Dig.Chunks(at + V(0, 6, 0), C(90, 180, 90), 12, 26)
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root and (root.Position - at).Magnitude < 40 then
			Sound.Play("Crash", 1.3, 0.7)
			Dig.Shake(0.3)
		end
	end)
	G.On("Double", function(id)
		Hud.Toast("Your Scout found double " .. Config.Ore[id].Name .. "!", C(255, 110, 170))
	end)
	G.On("Loot", function(info)
		local ore = Config.Ore[info.Ore]
		for i = 1, math.min(info.N, 10) do
			task.delay(i * 0.09, World.Fly, info.At + V(rng:NextNumber(-2, 2), 0, rng:NextNumber(-2, 2)), ore.Color)
		end
		Sound.Play("Coin", 1.5, 1)
		Dig.FloatAt(info.At, "+" .. info.N .. " " .. ore.Name, ore.Color:Lerp(Color3.new(1, 1, 1), 0.3), 54, 0.9)
	end)
	G.On("Cave", function(id)
		G.BannerUntil = os.clock() + 2.4
		local name = id:upper()
		Sound.Play("Crash", 0.9, 0.8)
		Dig.Shake(0.8)
		Kit.Float(Hud.Top(), name .. " CAVE!", UDim2.fromScale(0.5, 0.34), Kit.Orange, 80, 1.6)
		Kit.Float(Hud.Top(), "Hit their yellow spots and grab the loot", UDim2.fromScale(0.5, 0.45), Color3.new(1, 1, 1), 38, 2)
	end)
	-- when a monster crouches to attack, a red ! pops up
	local function watch(m)
		m:GetAttributeChangedSignal("Dizzy"):Connect(function()
			if m:GetAttribute("Dizzy") then
				Sound.Play("Star")
				Kit.Float(Hud.Top(), "DIZZY!", UDim2.fromScale(0.5, 0.34), Kit.Yellow, 90, 0.9)
			end
		end)
		m:GetAttributeChangedSignal("Rage"):Connect(function()
			New("Highlight", { Name = "RageGlow", FillColor = Kit.Red, FillTransparency = 0.6, OutlineColor = Kit.Orange, DepthMode = Enum.HighlightDepthMode.Occluded, Parent = m })
			Sound.Play("Horn", 0.45, 1)
			Dig.Shake(1.2)
			Kit.Float(Hud.Top(), "NOW IT'S ANGRY!", UDim2.fromScale(0.5, 0.36), Kit.Red, 96, 1.1)
		end)
		m:GetAttributeChangedSignal("Angry"):Connect(function()
			if m:GetAttribute("Angry") then
				Dig.FloatAt(m.Position + V(0, 4, 0), "!", Kit.Red, 80, 0.3)
			end
		end)
	end
	mobs.ChildAdded:Connect(watch)
	for _, m in mobs:GetChildren() do
		watch(m)
	end
end

return Fight
