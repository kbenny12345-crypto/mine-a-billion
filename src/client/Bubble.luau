-- THE BUBBLE: one price blows up over the pit. When it touches the ring it pops, and the ore rains down.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Config)
local G = require(script.Parent.G)
local Sound = require(script.Parent.Sound)
local Kit = require(script.Parent.Kit)
local World = require(script.Parent.World)
local Hud = require(script.Parent.Hud)
local Dig = require(script.Parent.Dig)

local Bubble = {}
local New = Kit.New
local V = Vector3.new
local B = Config.Bubble
local player = Players.LocalPlayer
local now -- { Ore, Start, Time, Ball, Folder, Label }
local bar, fill, label, screen

local function solid(props)
	props.Anchored, props.CanCollide, props.CanQuery, props.CanTouch, props.CastShadow = true, false, false, false, false
	return New("Part", props)
end
local function clear()
	if now then
		now.Folder:Destroy()
		now = nil
	end
	G.Bubble = nil
end

local function blow(info)
	clear()
	local ore = Config.Ore[info.Ore]
	local folder = New("Folder", { Name = "Bubble", Parent = workspace })
	local ball = solid({ Shape = Enum.PartType.Ball, Size = Vector3.one * B.Small * 2, Position = B.Pos, Color = ore.Color, Material = Enum.Material.SmoothPlastic, Transparency = 0.3, Reflectance = 0.1, Parent = folder })
	local core = solid({ Shape = Enum.PartType.Ball, Size = Vector3.one * B.Small, Position = B.Pos, Color = ore.Color:Lerp(Color3.new(1, 1, 1), 0.3), Material = Enum.Material.Neon, Transparency = 0.1, Parent = folder })
	local wide = B.Big * 2 * math.pi / 36 + 0.3
	for i = 1, 36 do -- the ring it must not touch, flat and standing up
		local a = i / 36 * math.pi * 2
		solid({ Size = V(wide, 0.8, 0.8), CFrame = CFrame.new(B.Pos) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, B.Big), Color = Kit.Yellow, Material = Enum.Material.Neon, Parent = folder })
		solid({ Size = V(wide, 0.8, 0.8), CFrame = CFrame.new(B.Pos) * CFrame.Angles(0, 0, a) * CFrame.new(0, B.Big, 0), Color = Kit.Yellow, Material = Enum.Material.Neon, Parent = folder })
	end
	local g = New("BillboardGui", { Size = UDim2.fromScale(26, 12), LightInfluence = 0, MaxDistance = 500, AlwaysOnTop = false, StudsOffsetWorldSpace = V(0, B.Big + 8, 0), Parent = ball })
	local tag = Kit.Label({ Text = "", Size = UDim2.fromScale(1, 0.5), TextColor3 = ore.Color:Lerp(Color3.new(1, 1, 1), 0.35), Stroke = 5, Parent = g })
	local size = Kit.Label({ Text = "", Size = UDim2.fromScale(1, 0.5), Position = UDim2.fromScale(0, 0.5), Stroke = 5, Parent = g })
	tag.Text = ore.Name:upper() .. " BUBBLE"
	now = { Ore = info.Ore, Info = ore, Start = os.clock(), Time = info.Time, Ball = ball, Core = core, Folder = folder, Size = size, Beat = 0 }
	G.Bubble = info.Ore
	if World.Now == 1 and G.Mode == "Play" and G.State and G.State.Sold > 0 then
		Sound.Play("Fanfare", 0.9, 0.8)
		Kit.Float(Hud.Top(), ore.Name:upper() .. " BUBBLE!", UDim2.fromScale(0.5, 0.34), ore.Color:Lerp(Color3.new(1, 1, 1), 0.2), 100, 1.8)
		Kit.Float(Hud.Top(), "The price keeps going up. Sell before it pops!", UDim2.fromScale(0.5, 0.47), Color3.new(1, 1, 1), 42, 2.4)
	end
end

-- pieces fall all around you: run and catch them
local function rain(ore)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root or World.Now ~= 1 or G.Mode ~= "Play" then
		return
	end
	local pieces, start = {}, os.clock()
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { World.Folder, player.Character }
	local home = root.Position
	for i = 1, 26 do
		local at = V(math.clamp(home.X + math.random(-42, 42), -56, 56), 0, math.clamp(home.Z + math.random(-42, 42), -56, 88))
		local from = home.Y < -4 and home.Y + 10 or B.Pos.Y
		if home.Y < -4 then -- down in a hole, keep it close
			at = V(home.X + math.random(-9, 9), 0, home.Z + math.random(-9, 9))
		end
		local hit = workspace:Raycast(V(at.X, from, at.Z), V(0, -200, 0), params)
		if hit then
			local p = solid({ Name = "Piece", Size = V(2, 2, 2), Position = V(at.X, from + math.random(0, 14), at.Z), Color = ore.Color, Material = Enum.Material.SmoothPlastic, Parent = World.Folder })
			table.insert(pieces, { Part = p, Floor = hit.Position.Y + 2 })
		end
	end
	local caught = 0
	local conn
	conn = RunService.Heartbeat:Connect(function(dt)
		local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local over = os.clock() - start > 16 or caught >= B.Catch or G.Mode ~= "Play"
		for i = #pieces, 1, -1 do
			local p = pieces[i]
			local at = p.Part.Position
			p.Part.CFrame = CFrame.new(at.X, math.max(p.Floor, at.Y - 26 * dt), at.Z) * CFrame.Angles(0, os.clock() * 3 + i, 0.6)
			if not over and r and (r.Position - at).Magnitude < 5.5 and caught < B.Catch then
				caught += 1
				table.remove(pieces, i)
				p.Part:Destroy()
				Sound.Play("Coin", 1 + caught * 0.1, 0.9)
				task.spawn(G.Call, "Catch")
			end
		end
		if over then
			conn:Disconnect()
			for _, p in pieces do
				p.Part:Destroy()
			end
			if caught >= B.Catch then
				Hud.Toast("You caught them all! Hold them until the price is back up", Kit.Green)
			end
		end
	end)
end

local function pop(info)
	local ore = Config.Ore[info.Ore]
	clear()
	if World.Now ~= 1 then
		return
	end
	Sound.Play("Poppy", 0.5, 1)
	Sound.Play("Crash", 0.7, 1)
	Dig.Shake(1)
	for i = 1, 5 do
		local d = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5).Unit
		Dig.Chunks(B.Pos + d * 18, ore.Color, 12, 70)
	end
	local ring = solid({ Shape = Enum.PartType.Ball, Size = Vector3.one * B.Big * 2, Position = B.Pos, Color = ore.Color, Material = Enum.Material.Neon, Transparency = 0.4, Parent = World.Folder })
	Kit.Tween(ring, 0.35, { Size = Vector3.one * B.Big * 3.4, Transparency = 1 })
	task.delay(0.4, ring.Destroy, ring)
	if G.Mode == "Play" and G.State and G.State.Sold > 0 then
		Kit.Float(Hud.Top(), "POP!", UDim2.fromScale(0.5, 0.32), Kit.Red, 130, 0.9)
		Kit.Float(Hud.Top(), ore.Name .. " crashed! Catch the falling pieces!", UDim2.fromScale(0.5, 0.47), Color3.new(1, 1, 1), 44, 2)
		rain(ore)
	end
end

function Bubble.Start()
	local root
	root, screen = Kit.Screen("BubbleHud", 5)
	bar = New("Frame", { Name = "BubbleBar", Size = UDim2.fromOffset(560, 46), Position = UDim2.new(0.5, 0, 0, 130), AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = Kit.Ink, Visible = false, Parent = root }, { Kit.Corner(23), Kit.Stroke(4, Kit.Ink, true) })
	fill = New("Frame", { Size = UDim2.fromScale(0.02, 1), BackgroundColor3 = Kit.Purple, Parent = bar }, { Kit.Corner(23) })
	label = Kit.Label({ Text = "", Size = UDim2.new(1, -40, 1, -12), Position = UDim2.fromOffset(20, 6), ZIndex = 2, Parent = bar })
	RunService.RenderStepped:Connect(function()
		local s = G.State
		bar.Visible = now ~= nil and World.Now == 1 and s ~= nil and s.Sold > 0
		screen.Enabled = G.Mode == "Play" and not G.MenuOpen
		if not now then
			return
		end
		local t = os.clock() - now.Start
		local u = math.clamp(t / now.Time, 0, 1)
		local k = Config.BubbleSize(u)
		local r = B.Small + (B.Big - B.Small) * k
		local wobble = 1 + math.sin(t * (4 + u * 14)) * (0.01 + u * 0.025)
		now.Ball.Size = Vector3.one * r * 2 * math.min(wobble, B.Big / r)
		now.Core.Size = now.Ball.Size * 0.5
		if u > 0.8 then
			now.Ball.Color = now.Info.Color:Lerp(Kit.Red, math.abs(math.sin(t * 10)) * 0.7)
		end
		local m = G.Market and G.Market[now.Ore].M or 1
		now.Size.Text = string.format("x%.1f", m)
		label.Text = string.format("%s x%.1f   %s", now.Info.Name:upper(), m, u > 0.8 and "ABOUT TO POP!" or "SELL BEFORE IT POPS")
		fill.Size = UDim2.fromScale(math.max(0.03, k), 1)
		fill.BackgroundColor3 = Kit.Purple:Lerp(Kit.Red, u)
		if t - now.Beat > 1.2 - u then
			now.Beat = t
			if bar.Visible and G.Mode == "Play" then
				Sound.Play("Squishy", 0.6 + u * 0.8, 0.35)
			end
		end
	end)
	G.On("Bubble", blow)
	G.On("Pop", pop)
	G.On("Mode", function()
		if now then
			now.Folder.Parent = G.Mode ~= "Show" and workspace or nil
		end
	end)
end

return Bubble
