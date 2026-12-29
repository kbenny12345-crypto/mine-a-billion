-- What you see around you: crystals on ore blocks, swinging arms, the price board, pad signs and the guide arrow.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Config)
local G = require(script.Parent.G)
local Kit = require(script.Parent.Kit)

local World = {}
local New = Kit.New
local V = Vector3.new
local player = Players.LocalPlayer
local blocks = workspace:WaitForChild("Blocks")
World.Folder = New("Folder", { Name = "Effects", Parent = workspace })

---------------------------------------------------------------- BLOCKS
-- ore blocks are rock with crystals poking out, so you can spot them from far away
local SIDES = { V(1, 0, 0), V(-1, 0, 0), V(0, 1, 0), V(0, 0, 1), V(0, 0, -1), V(0, -1, 0) }
local function decorate(part)
	local ore = Config.Ore[part:GetAttribute("Ore") or ""]
	if ore then
		local rng = Random.new(tonumber(part.Name))
		for _, side in SIDES do
			local a = math.abs(side.Y) > 0.5 and V(1, 0, 0) or V(0, 1, 0)
			local b = side:Cross(a)
			for _ = 1, side.Y < 0 and 1 or 2 do
				local s = rng:NextNumber(1.2, 2.3)
				local at = part.Position + side * 2.75 + a * rng:NextNumber(-1.9, 1.9) + b * rng:NextNumber(-1.9, 1.9)
				New("Part", {
					Shape = ore.Squishy and Enum.PartType.Ball or Enum.PartType.Block, Size = V(s, s, s), Color = ore.Color:Lerp(Color3.new(1, 1, 1), rng:NextNumber(0, 0.18)),
					Material = (ore.Hot or ore.Id == "Aura") and Enum.Material.Neon or Enum.Material.SmoothPlastic,
					Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
					CFrame = CFrame.new(at) * CFrame.Angles(rng:NextNumber(0, 6), rng:NextNumber(0, 6), rng:NextNumber(0, 6)),
					Parent = part,
				})
			end
		end
		if ore.Hot then
			New("PointLight", { Color = ore.Color, Range = 12, Brightness = 1.4, Parent = part })
		end
	elseif part:GetAttribute("Boom") then
		part:GetAttributeChangedSignal("Lit"):Connect(function()
			-- run!
			local on = false
			while part.Parent do
				on = not on
				part.Color = on and Color3.new(1, 1, 1) or Config.Boom.Color
				part.Size = Vector3.one * (Config.Pit.Size + (on and 0.5 or 0))
				task.wait(0.08)
			end
		end)
		local g = New("BillboardGui", { Size = UDim2.fromScale(4, 4), LightInfluence = 0, MaxDistance = 70, Parent = part })
		Kit.Label({ Text = "!", Size = UDim2.fromScale(1, 1), Parent = g })
	end
end

-- a glowing piece of ore hops into your bag
function World.Fly(at, color)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local p = New("Part", { Size = V(1.4, 1.4, 1.4), Color = color, Material = Enum.Material.Neon, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Position = at, Parent = World.Folder })
	local start = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = (os.clock() - start) / 0.4
		if t >= 1 or not root.Parent then
			conn:Disconnect()
			p:Destroy()
			return
		end
		local goal = (root.CFrame * CFrame.new(0, 1, 1.2)).Position
		p.CFrame = CFrame.new(at:Lerp(goal, t * t) + V(0, math.sin(t * math.pi) * 4, 0)) * CFrame.Angles(t * 9, t * 7, 0)
		p.Size = Vector3.one * (1.4 - t * 0.8)
	end)
end

---------------------------------------------------------------- ARMS
local swings = {} -- [character] = when the last swing started
local beamPart = New("Part", { Name = "Laser", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Material = Enum.Material.Neon })
local beamUntil, beamAt = 0, nil
function World.Swing(character, at)
	if character then
		swings[character] = os.clock()
		if character == player.Character then
			beamAt, beamUntil = at, os.clock() + 0.22
		end
	end
end
local function shoulder(character)
	local arm = character:FindFirstChild("RightUpperArm") or character:FindFirstChild("Torso")
	return arm and (arm:FindFirstChild("RightShoulder") or arm:FindFirstChild("Right Shoulder"))
end
-- runs after the walking animation, so it can take over the right arm
local function pose()
	local now = os.clock()
	for character, since in swings do
		local t = now - since
		if t > 0.45 or not character.Parent then
			swings[character] = nil
		else
			local joint = shoulder(character)
			if joint then
				local kind = character:GetAttribute("ToolKind")
				local angle
				if kind == "Pick" then
					-- fast chop down, slow lift back up
					angle = t < 0.1 and 150 - t / 0.1 * 100 or 50 + math.min(1, (t - 0.1) / 0.2) * 100
				else
					angle = 78 + math.sin(now * 70) * 5 -- drills rattle
				end
				joint.Transform = CFrame.Angles(math.rad(angle), 0, 0)
			end
		end
	end
end
local function laser()
	local c = player.Character
	local tip = c and c:FindFirstChild("Tool") and c.Tool:FindFirstChild("Tip")
	if tip and beamAt and os.clock() < beamUntil and c:GetAttribute("ToolKind") == "Laser" then
		local d = beamAt - tip.Position
		local w = 0.35 + math.random() * 0.25
		beamPart.Size = V(w, w, math.max(0.1, d.Magnitude))
		beamPart.CFrame = CFrame.lookAt(tip.Position + d / 2, beamAt)
		beamPart.Color = Config.Tools[G.State.Tool].Color
		beamPart.Parent = World.Folder
	else
		beamPart.Parent = nil
	end
end

---------------------------------------------------------------- THE PRICE BOARD
local rows = {}
function World.Arrow(m) -- how good is this price?
	if m >= 1.25 then
		return "▲", Kit.Green
	elseif m <= 0.85 then
		return "▼", Kit.Red
	end
	return "=", Color3.fromRGB(200, 204, 224)
end
-- a little line of the last minute, drawn with frames
function World.Chart(parent, past, color)
	parent:ClearAllChildren()
	local w, h = parent.AbsoluteSize.X, parent.AbsoluteSize.Y
	if w < 2 then
		return
	end
	local function point(i)
		return Vector2.new((i - 1) / (#past - 1) * w, h - (math.clamp(past[i], 0.5, 3.2) - 0.5) / 2.7 * h)
	end
	for i = 1, #past - 1 do
		local a, b = point(i), point(i + 1)
		local d = b - a
		New("Frame", {
			Size = UDim2.fromScale((d.Magnitude + 2) / w, math.max(0.07, 3 / h)), Position = UDim2.fromScale((a.X + b.X) / 2 / w, (a.Y + b.Y) / 2 / h),
			AnchorPoint = Vector2.new(0.5, 0.5), Rotation = math.deg(math.atan2(d.Y, d.X)), BackgroundColor3 = color, Parent = parent,
		})
	end
end
local function buildBoard()
	local board = workspace:WaitForChild("Map"):WaitForChild("PriceBoard")
	local g = New("SurfaceGui", { Name = "PriceGui", Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 24, LightInfluence = 0, Adornee = board, ResetOnSpawn = false, Parent = player.PlayerGui })
	for i, o in Config.Ores do
		if o.Rock then
			continue
		end
		local row = New("Frame", { Size = UDim2.new(1 / 3, -12, 1 / 7, -8), Position = UDim2.new((i - 1) % 3 / 3, 6, (i - 1) // 3 / 7, 4), BackgroundColor3 = Color3.fromRGB(44, 40, 70), Parent = g }, { Kit.Corner(16) })
		New("Frame", { Size = UDim2.fromOffset(36, 36), Position = UDim2.new(0, 14, 0.5, -18), Rotation = 12, BackgroundColor3 = o.Color, Parent = row }, { Kit.Corner(12), Kit.Stroke(4, Color3.new(1, 1, 1), true) })
		local name = Kit.Label({ Text = o.Name, Size = UDim2.fromOffset(150, 34), Position = UDim2.new(0, 64, 0.5, -17), TextXAlignment = Enum.TextXAlignment.Left, Parent = row })
		local price = Kit.Label({ Text = "", Size = UDim2.new(0, 142, 0, 40), Position = UDim2.new(1, -150, 0.5, -20), TextXAlignment = Enum.TextXAlignment.Right, Parent = row })
		rows[o.Id] = { Row = row, Name = name, Price = price }
	end
end
local function refreshBoard()
	if not G.Market or not G.State then
		return
	end
	local boost = Config.SellBoost(G.State)
	for _, o in Config.Ores do
		if o.Rock then
			continue
		end
		local r, m = rows[o.Id], G.Market[o.Id].M
		local known = G.State.Found[o.Id]
		local arrow, color = World.Arrow(m)
		r.Name.Text = known and o.Name or "???"
		r.Price.Text = Config.Money(o.Price * m * boost) .. " " .. arrow
		r.Price.TextColor3 = color
	end
end

---------------------------------------------------------------- SIGNS AND THE GUIDE ARROW
local function buildPads()
	local signs = table.clone(Config.Pads)
	table.insert(signs, Config.Forest)
	for _, p in signs do
		local anchor = New("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = V(1, 1, 1), Position = p.Pos + V(0, p.High or 8, 0), Parent = World.Folder })
		local g = New("BillboardGui", { Size = UDim2.fromScale(13, 4.6), LightInfluence = 0, MaxDistance = 170, Parent = anchor })
		Kit.Label({ Text = p.Name, Size = UDim2.fromScale(1, 0.62), TextColor3 = p.Color:Lerp(Color3.new(1, 1, 1), 0.35), Stroke = 4, Parent = g })
		Kit.Label({ Text = p.Hint, Size = UDim2.fromScale(1, 0.36), Position = UDim2.fromScale(0, 0.64), Parent = g })
	end
end

local goal
local guide = New("Part", { Name = "Guide", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = V(1, 1, 1), Parent = World.Folder })
local toAtt = New("Attachment", { Parent = guide })
local beam = New("Beam", { Width0 = 1.6, Width1 = 2.6, FaceCamera = true, LightEmission = 0.2, LightInfluence = 0, Texture = "rbxasset://textures/ui/VR/VRPointerBeam.png", TextureSpeed = 1.6, TextureLength = 5, TextureMode = Enum.TextureMode.Static, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.35), NumberSequenceKeypoint.new(1, 0.2) }), Attachment1 = toAtt, Enabled = false, Parent = guide })
local chevron = New("BillboardGui", { Size = UDim2.fromScale(5, 5), MaxDistance = 400, LightInfluence = 0, Enabled = false, Parent = guide })
local chevronLabel = Kit.Label({ Text = "▼", Size = UDim2.fromScale(1, 1), TextColor3 = Kit.Yellow, Stroke = 4, Parent = chevron })
-- points the way to a pad, or away with nil
function World.Guide(position, color)
	goal = position
	if color then
		beam.Color = ColorSequence.new(color)
		chevronLabel.TextColor3 = color
	end
end

-- in a narrow hole the camera sits right behind you, so your body turns see-through and you can see the rock
local faded = 0
local function fade()
	local c = player.Character
	local head = c and c:FindFirstChild("Head")
	if not head then
		return
	end
	local away = (workspace.CurrentCamera.CFrame.Position - head.Position).Magnitude
	local want = head.Position.Y < 0 and math.clamp((10 - away) / 4, 0, 0.8) or 0
	if want == 0 and faded == 0 then
		return
	end
	faded = want
	for _, p in c:GetDescendants() do
		if p:IsA("BasePart") or p:IsA("Decal") then
			p.LocalTransparencyModifier = p.Parent and p.Parent.Name == "OreBag" and want * 1.25 or want
		end
	end
end

-- the Moon is far away on the same map, so hide it while you're on Earth (you could see it from the ride)
local function showMoon(on)
	for _, p in workspace:WaitForChild("Map"):WaitForChild("Moon"):GetDescendants() do
		if p:IsA("BasePart") then
			p.LocalTransparencyModifier = on and 0 or 1
		elseif p:IsA("SurfaceGui") then
			p.Enabled = on
		end
	end
end

-- which world are we in? Gravity, light and the guide arrow follow
World.Now = 1
local function checkWorld()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local w = root and Config.WorldAt(root.Position) or World.Now
	if w ~= World.Now then
		World.Now = w
		workspace.Gravity = Config.Worlds[w].Gravity
		showMoon(w == 2)
		G.Fire("World", w)
	end
end
-- on the Moon, the way to every shop except the market is the rocket
function World.PadFor(id)
	if World.Now == 2 then
		return Config.Pad[id == "Market" and "MoonMarket" or "MoonRocket"]
	end
	return id == "Forest" and Config.Forest or Config.Pad[id]
end

function World.Start()
	RunService:BindToRenderStep("SeeThrough", Enum.RenderPriority.Last.Value, fade)
	blocks.ChildAdded:Connect(decorate)
	for _, p in blocks:GetChildren() do
		decorate(p)
	end
	buildBoard()
	showMoon(false)
	buildPads()
	G.On("Market", refreshBoard)
	G.On("State", refreshBoard)
	-- other players' swings
	local function watch(other)
		local function character(c)
			c:GetAttributeChangedSignal("Swing"):Connect(function()
				World.Swing(c)
			end)
		end
		if other ~= player then
			other.CharacterAdded:Connect(character)
			if other.Character then
				character(other.Character)
			end
		end
	end
	Players.PlayerAdded:Connect(watch)
	for _, p in Players:GetPlayers() do
		watch(p)
	end
	RunService.PreSimulation:Connect(pose)

	local lamp = New("PointLight", { Name = "HeadLamp", Range = 34, Brightness = 0.7, Color = Color3.fromRGB(255, 246, 230) })
	RunService.RenderStepped:Connect(function()
		laser()
		checkWorld()
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root then
			lamp.Enabled = root.Position.Y < -4
			lamp.Brightness = World.Now == 2 and 0.35 or 0.7
			if lamp.Parent ~= root then
				lamp = lamp.Parent and lamp or lamp:Clone()
				lamp.Parent = root
			end
		end
		local att = root and root:FindFirstChild("RootAttachment")
		local on = goal ~= nil and att ~= nil and G.Mode == "Play" and root.Position.Y > -2 and (root.Position - goal).Magnitude > Config.PadRadius + 2
		beam.Enabled, chevron.Enabled = on, on
		if on then
			beam.Attachment0 = att
			guide.Position = goal + V(0, 2 + math.sin(os.clock() * 4) * 0.7, 0)
		end
	end)
end

return World
