-- Builds the things that show off your progress: the tool in your hand, the bag on your back, and your company's building.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Config)

local Builder = {}
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local C = Color3.fromRGB
local M = Enum.Material
local INK, WOOD, STEEL, GOLD = C(46, 38, 66), C(150, 98, 56), C(196, 204, 220), C(255, 208, 64)

local function part(parent, size, cf, color, material, shape)
	local p = Instance.new("Part")
	p.Size, p.CFrame, p.Color = size, cf, color
	p.Material = material or M.SmoothPlastic
	p.Shape = shape or Enum.PartType.Block
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Anchored = true
	p.Parent = parent
	return p
end
local function sign(p, face, text, color, back)
	local g = Instance.new("SurfaceGui")
	g.Face, g.SizingMode, g.PixelsPerStud = face, Enum.SurfaceGuiSizingMode.PixelsPerStud, 40
	g.LightInfluence = 0
	local l = Instance.new("TextLabel")
	l.Size, l.Position, l.AnchorPoint = UDim2.new(1, -16, 1, -12), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5)
	l.BackgroundTransparency = 1
	l.Font, l.TextScaled, l.Text, l.TextColor3 = Enum.Font.FredokaOne, true, text, color or Color3.new(1, 1, 1)
	local s = Instance.new("UIStroke")
	s.Thickness, s.Color, s.Parent = 3, back or INK, l
	l.Parent = g
	g.Parent = p
	return l
end

---------------------------------------------------------------- WORN GEAR
-- pieces are placed around 'limb' and welded to it
local function wear(character, name, limbName, pieces)
	local old = character:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	local limb = character:FindFirstChild(limbName)
	if not limb then
		return nil
	end
	local model = Instance.new("Model")
	model.Name = name
	for _, info in pieces do
		local p = part(nil, info[1], limb.CFrame * info[2], info[3], info[4], info[5])
		p.Name = info[6] or "Bit"
		p.Anchored, p.Massless = false, true
		p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
		local w = Instance.new("Weld")
		w.Part0, w.Part1, w.C0, w.Parent = limb, p, info[2], p
		p.Parent = model
	end
	model.Parent = character
	return model
end

-- in the hand: -Z is up when the arm points forward, -Y is away from the arm
function Builder.Tool(character, tier)
	local t = Config.Tools[tier]
	local pieces = {}
	local ball, cyl = Enum.PartType.Ball, Enum.PartType.Cylinder
	local down = A(0, 0, math.pi / 2) -- cylinders lie along the arm
	if t.Kind == "Pick" then
		local big = t.Splash and 1.5 or 1
		pieces = {
			{ V(0.32, 0.32, 3.4), CF(0, 0, -1), WOOD, M.Wood },
			{ V(0.6, 0.9 * big, 0.7 * big), CF(0, 0, -2.6), t.Color, M.Metal },
			{ V(0.42, 1.4 * big, 0.42 * big), CF(0, -0.9 * big, -2.5) * A(0.35, 0, 0), t.Color, M.Metal, nil, "Tip" },
			{ V(0.42, 1.4 * big, 0.42 * big), CF(0, 0.9 * big, -2.5) * A(-0.35, 0, 0), t.Color, M.Metal },
		}
		if t.Splash then
			table.insert(pieces, { V(1.7, 1.7, 1.7), CF(0, 0, -2.6), Color3.new(1, 1, 1), M.ForceField, ball })
		end
	elseif t.Kind == "Drill" then
		pieces = {
			{ V(1.1, 1.8, 1.1), CF(0, -0.9, 0), t.Color, M.SmoothPlastic },
			{ V(1.2, 0.3, 1.2), CF(0, -0.4, 0), INK },
			{ V(0.3, 0.3, 2.2), CF(0, -0.2, 0), INK },
			{ V(0.8, 0.8, 0.8), CF(0, -2.1, 0) * down, STEEL, M.Metal, cyl },
			{ V(0.9, 0.5, 0.5), CF(0, -2.8, 0) * down, STEEL, M.Metal, cyl },
			{ V(0.7, 0.24, 0.24), CF(0, -3.4, 0) * down, GOLD, M.Metal, cyl, "Tip" },
		}
	else
		pieces = {
			{ V(0.9, 2.2, 1), CF(0, -1, 0), C(236, 240, 250), M.SmoothPlastic },
			{ V(0.4, 1.2, 0.5), CF(0, -0.9, -0.7), INK },
			{ V(0.3, 1.3, 1.3), CF(0, -1.5, 0) * down, t.Color, M.Neon, cyl },
			{ V(0.3, 1.1, 1.1), CF(0, -2.2, 0) * down, t.Color, M.Neon, cyl },
			{ V(0.7, 0.7, 0.7), CF(0, -2.8, 0), t.Splash and C(20, 10, 40) or t.Color, t.Splash and M.SmoothPlastic or M.Neon, ball, "Tip" },
		}
		if t.Splash then
			table.insert(pieces, { V(0.12, 1.7, 1.7), CF(0, -2.8, 0) * A(0.5, 0, 0) * down, t.Color, M.Neon, cyl })
		end
	end
	return wear(character, "Tool", "RightHand", pieces) or wear(character, "Tool", "Right Arm", pieces)
end

function Builder.Bag(character, tier)
	local b = Config.Bags[tier]
	local s = 1 + (tier - 1) * 0.16
	local dark = b.Color:Lerp(Color3.new(), 0.3)
	local pieces = {
		{ V(1.5 * s, 1.7 * s, 0.9 * s), CF(0, 0, 0.5 + 0.45 * s), b.Color, tier >= 5 and M.Metal or M.Fabric, nil, "Body" },
		{ V(1.55 * s, 0.35 * s, 0.95 * s), CF(0, 0.7 * s, 0.5 + 0.47 * s), dark },
		{ V(0.9 * s, 0.7 * s, 0.3), CF(0, -0.35 * s, 0.55 + 0.9 * s), dark },
		{ V(0.25, 1.7, 1.15), CF(0.6, 0.1, 0), dark },
		{ V(0.25, 1.7, 1.15), CF(-0.6, 0.1, 0), dark },
		-- the pile of ore that grows as the bag fills up
		{ V(0.1, 0.1, 0.1), CF(0, 0.8 * s, 0.5 + 0.45 * s), GOLD, M.Foil, Enum.PartType.Ball, "Pile" },
	}
	local model = wear(character, "OreBag", "UpperTorso", pieces) or wear(character, "OreBag", "Torso", pieces)
	if model then
		model:SetAttribute("Scale", s)
	end
	return model
end
function Builder.Pile(character, full, color)
	local model = character and character:FindFirstChild("OreBag")
	local pile = model and model:FindFirstChild("Pile")
	if pile then
		local size = 0.1 + 1.5 * model:GetAttribute("Scale") * full
		pile.Size = Vector3.one * size
		pile.Transparency = full <= 0 and 1 or 0
		pile.Color = color or pile.Color
	end
end

---------------------------------------------------------------- YOUR COMPANY
local GLASS = C(130, 206, 255)
local function windows(parent, at, w, h, depth, rows, columns, color)
	for r = 1, rows do
		for c = 1, columns do
			local x = (c - (columns + 1) / 2) * (w / columns)
			local y = (r - 0.5) * (h / rows)
			local lit = (r * 7 + c * 3) % 5 == 0
			part(parent, V(w / columns * 0.68, h / rows * 0.6, 0.4), at * CF(x, y, -depth / 2 - 0.1), lit and C(255, 232, 150) or color or GLASS, lit and M.Neon or M.SmoothPlastic)
		end
	end
end

-- a statue for the front of the building. 'p' places a part
local function statue(p, id, at)
	local ball, cyl = Enum.PartType.Ball, Enum.PartType.Cylinder
	p(V(5, 1.6, 5), at * CF(0, 0.8, 0), C(236, 232, 224), M.Marble)
	p(V(4, 0.8, 4), at * CF(0, 2, 0), GOLD, M.Foil)
	at *= CF(0, 2.4, 0)
	if id == "Pick" then
		p(V(0.7, 6, 0.7), at * CF(0, 3, 0) * A(0, 0, 0.3), WOOD, M.Wood)
		p(V(5, 1, 0.9), at * CF(-0.8, 5.6, 0) * A(0, 0, 0.3), STEEL, M.Metal)
	elseif id == "Duck" then
		p(V(3.4, 3.4, 3.4), at * CF(0, 1.6, 0.3), C(255, 220, 50), nil, ball)
		p(V(2.3, 2.3, 2.3), at * CF(0, 4, -0.7), C(255, 220, 50), nil, ball)
		p(V(1.1, 0.4, 1.1), at * CF(0, 3.8, -2), C(255, 140, 40))
		for _, x in { -0.6, 0.6 } do
			p(V(0.4, 0.4, 0.4), at * CF(x, 4.5, -1.65), INK, nil, ball)
		end
	elseif id == "Rocket" then
		p(V(5, 2.2, 2.2), at * CF(0, 3.4, 0) * A(0, 0, math.pi / 2), Color3.new(1, 1, 1), nil, cyl)
		p(V(2.2, 2.2, 2.2), at * CF(0, 5.9, 0), C(255, 80, 90), nil, ball)
		p(V(1, 1, 1), at * CF(0, 4.2, -0.9), GLASS, M.Neon, ball)
		for i = 0, 2 do
			p(V(0.4, 2.2, 1.6), at * A(0, i * math.pi * 2 / 3, 0) * CF(0, 1.2, 1.4), C(255, 80, 90))
		end
	elseif id == "Gem" then
		p(V(3, 3, 3), at * CF(0, 3, 0) * A(math.rad(45), 0, math.rad(35)), C(170, 240, 255), M.Glass)
		p(V(2, 2, 2), at * CF(0, 3, 0) * A(math.rad(45), 0, math.rad(35)), C(210, 250, 255), M.Neon)
	elseif id == "Bear" then
		p(V(2.6, 3, 2), at * CF(0, 1.7, 0), GOLD, M.Foil)
		p(V(2.2, 2, 2), at * CF(0, 4.2, 0), GOLD, M.Foil)
		p(V(1.1, 0.8, 0.8), at * CF(0, 3.9, -1.2), GOLD, M.Foil)
		p(V(0.5, 1.8, 0.2), at * CF(0, 1.9, -1.1), C(230, 60, 70))
		for _, x in { -0.9, 0.9 } do
			p(V(0.9, 0.9, 0.9), at * CF(x, 5.3, 0), GOLD, M.Foil, ball)
			p(V(0.3, 0.4, 0.2), at * CF(x * 0.5, 4.6, -1.05), INK)
		end
	else
		p(V(1.4, 4.4, 4.4), at * CF(0, 1.4, 0) * A(0, 0, math.pi / 2), GOLD, M.Foil, cyl)
		for i = 0, 5 do
			local a = i / 6 * math.pi * 2
			p(V(0.7, 2, 0.7), at * CF(math.cos(a) * 1.8, 2.9, math.sin(a) * 1.8), GOLD, M.Foil)
			p(V(0.8, 0.8, 0.8), at * CF(math.cos(a) * 1.8, 4.2, math.sin(a) * 1.8), C(255, 70, 110), M.Neon, ball)
		end
	end
end

-- plot faces -Z. The building grows every time you ring the bell.
function Builder.Company(at, name, ipos, mines, design)
	local m = Instance.new("Model")
	m.Name = "Company"
	local function p(size, cf, color, material, shape)
		return part(m, size, at * cf, color, material, shape)
	end
	local bright = { C(255, 150, 70), C(84, 170, 255), C(150, 110, 255), C(255, 96, 130), C(70, 214, 170), GOLD }
	local color = Config.Paints[design.Paint] or bright[math.min(ipos, 5) + 1]
	p(V(38, 0.6, 38), CF(0, 0.3, 0), C(222, 214, 200), M.Concrete)
	p(V(38, 0.8, 1), CF(0, 0.4, -18.5), color)
	local back = CF(0, 0.6, 7)
	local signAt, signW
	if ipos == 0 then -- a garage
		p(V(16, 9, 12), back * CF(0, 4.5, 0), color)
		p(V(18, 1.2, 14), back * CF(0, 9.6, 0) * A(0.08, 0, 0), INK)
		for i = 0, 4 do
			p(V(9, 1.2, 0.4), back * CF(-1.5, 1 + i * 1.35, -6.1), i % 2 == 0 and C(240, 240, 246) or C(214, 216, 228))
		end
		p(V(2.4, 5, 0.4), back * CF(5.6, 2.5, -6.1), WOOD, M.Wood)
		signAt, signW = back * CF(0, 12, -5.6), 16
	else
		-- towers get taller, with a roof that shows how far you got
		local floors = ({ 3, 6, 10, 15, 20 })[math.min(ipos, 5)]
		local h, w = floors * 5, 15 + math.min(ipos, 5) * 1.4
		p(V(w + 4, 5, 17), back * CF(0, 2.5, 0), C(244, 240, 232))
		p(V(w, h, 14), back * CF(0, 5 + h / 2, 0), color, ipos >= 5 and M.Foil or M.SmoothPlastic)
		windows(m, at * back * CF(0, 5, 0), w - 1, h, 14, floors, 5)
		p(V(5, 4, 0.6), back * CF(0, 2, -8.6), GLASS, M.Glass)
		p(V(9, 0.7, 4), back * CF(0, 4.6, -10), color)
		p(V(w + 1.5, 1.2, 15.5), back * CF(0, 5.6 + h, 0), INK)
		local roof = back * CF(0, 6.2 + h, 0)
		if ipos == 1 then
			p(V(4, 3, 4), roof * CF(3, 1.5, 2), STEEL, M.Metal)
		elseif ipos == 2 then
			p(V(0.8, 12, 0.8), roof * CF(0, 6, 0), STEEL, M.Metal)
			p(V(2, 2, 2), roof * CF(0, 12.5, 0), C(255, 70, 70), M.Neon, Enum.PartType.Ball)
		elseif ipos == 3 then
			p(V(1, 13, 13), roof * CF(0, 0.6, 0) * A(0, 0, math.pi / 2), C(60, 70, 90), nil, Enum.PartType.Cylinder)
			p(V(7, 0.3, 1.4), roof * CF(0, 1.2, 0), Color3.new(1, 1, 1))
		else
			p(V(14, 5, 5), roof * CF(0, 7, 0) * A(0, 0, math.pi / 2), Color3.new(1, 1, 1), nil, Enum.PartType.Cylinder)
			p(V(5, 5, 5), roof * CF(0, 14, 0), C(255, 80, 90), nil, Enum.PartType.Ball)
			for i = 0, 2 do
				p(V(0.6, 5, 4), roof * A(0, i * math.pi * 2 / 3, 0) * CF(0, 2.5, 3.4), C(255, 80, 90))
			end
		end
		signAt, signW = back * CF(0, 8.6, -8.4), w + 3
	end
	local board = p(V(signW, 4.4, 0.6), signAt, INK)
	sign(board, Enum.NormalId.Front, name, GOLD)
	statue(p, Config.Mascots[design.Mascot].Id, CF(15, 0.6, -5.5))
	-- one little headframe for each mine you own, along the front
	for i, info in Config.Mines do
		local level = mines[info.Id] or 0
		if level > 0 then
			local ore = Config.Ore[info.Ore]
			local spot = CF(-16 + (i - 1) * 8, 0.6, -13)
			for _, sx in { -1, 1 } do
				p(V(0.5, 6.2, 0.5), spot * CF(sx * 1.2, 3, 0) * A(0, 0, sx * 0.18), WOOD, M.Wood)
			end
			p(V(0.5, 2.6, 2.6), spot * CF(0, 6, 0) * A(0, math.pi / 2, 0), STEEL, M.Metal, Enum.PartType.Cylinder)
			p(V(3.4, 1.6, 2.6), spot * CF(0, 1.4, 0), INK, M.Metal)
			for k = 1, level do -- more crew, more ore in the cart
				p(V(1, 1, 1), spot * CF(-1.2 + (k - 1) * 0.6, 2.4 + (k % 2) * 0.3, (k % 3 - 1) * 0.6) * A(k, k * 2, 0), ore.Color, M.Neon)
			end
			sign(p(V(6.4, 1.5, 0.3), spot * CF(0, 8.4, 0), ore.Color:Lerp(INK, 0.55)), Enum.NormalId.Front, info.Name)
		end
	end
	return m
end

---------------------------------------------------------------- THE ROCKET
function Builder.Rocket(at, parent)
	local m = Instance.new("Model")
	m.Name = "Rocket"
	local ball, cyl, up = Enum.PartType.Ball, Enum.PartType.Cylinder, A(0, 0, math.pi / 2)
	local red, white = C(255, 80, 96), C(248, 248, 255)
	local function p(size, cf, color, material, shape)
		return part(m, size, at * cf, color, material, shape)
	end
	p(V(1, 20, 20), CF(0, 0.5, 0) * up, C(70, 70, 92), M.Metal, cyl)
	p(V(18, 9, 9), CF(0, 14, 0) * up, white, nil, cyl)
	p(V(3, 9.3, 9.3), CF(0, 9, 0) * up, red, nil, cyl)
	p(V(9, 9, 9), CF(0, 23, 0), red, nil, ball)
	p(V(4, 5, 5), CF(0, 26.5, 0) * up, red, nil, cyl)
	p(V(5, 5, 5), CF(0, 28.5, 0), red, nil, ball)
	p(V(4.4, 4.4, 4.4), CF(0, 17, -3), GOLD, M.Foil, ball)
	p(V(3.4, 3.4, 3.4), CF(0, 17, -3.8), GLASS, M.Neon, ball)
	p(V(3, 6, 6), CF(0, 4, 0) * up, C(60, 60, 80), M.Metal, cyl)
	for i = 0, 2 do
		p(V(1, 9, 6), A(0, i * math.pi * 2 / 3 + math.pi, 0) * CF(0, 5.5, 6), red)
	end
	m.Parent = parent
	return m
end

---------------------------------------------------------------- RIDE THE MARKET
local function wear(character, name)
	local old = character and character:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return nil
	end
	local m = Instance.new("Model")
	m.Name = name
	return m, function(size, cf, color, material, shape)
		local p = part(m, size, root.CFrame * cf, color, material, shape)
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, false, true
		local w = Instance.new("Weld")
		w.Part0, w.Part1, w.C0, w.Parent = root, p, cf, p
		return p
	end
end
function Builder.Unwear(character, name)
	local m = character and character:FindFirstChild(name)
	if m then
		m:Destroy()
	end
end
function Builder.Cart(character, color)
	local m, p = wear(character, "Cart")
	if not m then
		return
	end
	p(V(5, 0.6, 7), CF(0, -3, 0), INK, M.Metal)
	for _, x in { -1, 1 } do
		p(V(0.5, 2.4, 7), CF(x * 2.4, -1.7, 0) * A(0, 0, -x * 0.12), GOLD, M.Foil)
		p(V(4.6, 2.4, 0.5), CF(0, -1.7, x * 3.3), GOLD, M.Foil)
		for _, z in { -2.2, 2.2 } do
			p(V(0.6, 1.6, 1.6), CF(x * 2.3, -3.5, z), STEEL, M.Metal, Enum.PartType.Cylinder)
		end
	end
	for i = 1, 8 do
		p(V(1.4, 1.4, 1.4), CF(i % 2 * 2.6 - 1.3, -1.1, i * 0.75 - 3.2) * A(i, i * 2, 0), color or GOLD)
	end
	m.Parent = character
end
-- the big drill. You sit on top, and the part called Spin turns on every screen
local function bigDrill(p)
	local up, cyl = A(0, 0, math.pi / 2), Enum.PartType.Cylinder
	local orange = C(255, 120, 50)
	p(V(2.4, 10, 10), CF(0, -3.4, 0) * up, orange, nil, cyl)
	p(V(0.7, 10.6, 10.6), CF(0, -2.4, 0) * up, INK, M.Metal, cyl)
	p(V(0.8, 9, 9), CF(0, -2.3, 0) * up, orange, nil, cyl)
	p(V(0.7, 10.6, 10.6), CF(0, -4.6, 0) * up, GOLD, M.Foil, cyl)
	for i = 0, 5 do -- the drill bit
		local w = 9 - i * 1.6
		p(V(1.3, w, w), CF(0, -5.6 - i * 1.25, 0) * up, i % 2 == 0 and STEEL or C(120, 126, 150), M.Metal, cyl)
		p(V(w + 1, 0.7, 1.1), CF(0, -5.6 - i * 1.25, 0) * A(0, i * 0.7, 0.12), GOLD, M.Metal).Name = "Spin"
	end
	for _, x in { -1, 1 } do
		p(V(3.2, 1.1, 1.1), CF(x * 3.4, -0.9, 3) * up, STEEL, M.Metal, cyl)
		p(V(0.6, 1.4, 1.4), CF(x * 3.4, 0.8, 3) * up, INK, M.Metal, cyl)
		p(V(1.4, 1.4, 0.5), CF(x * 2.6, -1.4, -4.4), C(255, 250, 200), M.Neon)
	end
	p(V(4, 2.6, 0.6), CF(0, -1, 3.2), INK) -- seat
end
function Builder.Drill(character)
	local m, p = wear(character, "Drill")
	if m then
		bigDrill(p)
		local lamp = Instance.new("PointLight")
		lamp.Range, lamp.Brightness, lamp.Color, lamp.Parent = 40, 1.6, C(255, 236, 200), p(V(1, 1, 1), CF(0, 6, 3), GOLD)
		lamp.Parent.Transparency = 1
		m.Parent = character
	end
end
function Builder.ParkedDrill(cf)
	local m = Instance.new("Model")
	m.Name = "BigDrill"
	bigDrill(function(size, at, color, material, shape)
		return part(m, size, cf * at, color, material, shape)
	end)
	return m
end
function Builder.Chute(character)
	local m, p = wear(character, "Chute")
	if not m then
		return
	end
	local top = p(V(17, 9, 17), CF(0, 11, 0), GOLD, M.Foil)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = top
	for i = 0, 3 do
		local a = i * math.pi / 2 + math.pi / 4
		local from, to = V(0, 1.2, 0), V(math.cos(a) * 6.5, 9, math.sin(a) * 6.5)
		p(V(0.16, 0.16, (to - from).Magnitude), CFrame.lookAt((from + to) / 2, to), Color3.new(1, 1, 1))
	end
	m.Parent = character
end

---------------------------------------------------------------- PICTURES FOR THE SHOPS
-- little models of everything you can buy. Each player's screen films them for the shop buttons
function Builder.Previews(parent)
	local folder = Instance.new("Folder")
	folder.Name = "Previews"
	local function model(name)
		local m = Instance.new("Model")
		m.Name = name
		m.Parent = folder
		return m, function(size, cf, color, material, shape)
			return part(m, size, cf, color, material, shape)
		end
	end
	local function worn(name, limbName, make, tier) -- borrow the real thing from a pretend body
		local body = Instance.new("Model")
		local limb = part(body, V(1, 1, 1), CF(), INK)
		limb.Name = limbName
		local m = make(body, tier)
		for _, w in m:GetDescendants() do
			if w:IsA("Weld") then
				w:Destroy()
			end
		end
		local pile = m:FindFirstChild("Pile")
		if pile then
			pile:Destroy()
		end
		m.Name = name
		m.Parent = folder
		body:Destroy()
	end
	for i in Config.Tools do
		worn("Tool" .. i, "RightHand", Builder.Tool, i)
	end
	for i in Config.Bags do
		worn("Bag" .. i, "UpperTorso", Builder.Bag, i)
	end
	for i in Config.Vaults do
		local _, p = model("Vault" .. i)
		local s = 2 + i * 0.6
		local color = ({ C(214, 160, 100), C(90, 150, 220), C(120, 130, 150), C(190, 200, 220), GOLD })[i]
		p(V(s * 1.2, s, s), CF(), color, i == 1 and M.Cardboard or M.Metal)
		if i == 1 then
			p(V(s * 1.28, s * 0.25, s * 1.08), CF(0, s * 0.45, 0), color:Lerp(INK, 0.2), M.Cardboard)
		else
			p(V(s, s * 0.82, 0.2), CF(0, 0, -s / 2), color:Lerp(INK, 0.3), M.Metal)
			p(V(0.3, s * 0.45, s * 0.45), CF(0, 0, -s / 2 - 0.2) * A(0, math.pi / 2, 0), STEEL, M.Metal, Enum.PartType.Cylinder)
			p(V(s * 0.6, 0.18, 0.18), CF(0, 0, -s / 2 - 0.45), INK)
			p(V(0.18, s * 0.6, 0.18), CF(0, 0, -s / 2 - 0.45), INK)
		end
	end
	do -- what you can make at the workbench
		local up, cyl, ball = A(0, 0, math.pi / 2), Enum.PartType.Cylinder, Enum.PartType.Ball
		local copper, blue = C(255, 140, 66), C(86, 196, 255)
		local _, p = model("GadgetChime")
		p(V(0.7, 4.4, 4.4), CF(0, 3, 0) * up, WOOD, M.Wood, cyl)
		p(V(1.4, 0.2, 0.2), CF(0, 4, 0) * up, INK, nil, cyl)
		for i = 0, 5 do
			local a, long = i / 6 * math.pi * 2, 2.4 + i * 0.35
			p(V(long, 0.6, 0.6), CF(math.cos(a) * 1.6, 2.4 - long / 2, math.sin(a) * 1.6) * up, copper, M.Foil, cyl)
		end
		p(V(1.1, 1.1, 1.1), CF(0, 0.6, 0), WOOD, M.Wood, ball)
		p(V(0.2, 1.8, 1.8), CF(0, -2, 0) * A(0, math.pi / 2, 0), GOLD, M.Foil, cyl)
		_, p = model("GadgetRobot")
		p(V(3, 2.6, 2.2), CF(0, 0, 0), WOOD, M.Wood)
		p(V(3.4, 2.4, 2.6), CF(0, 2.7, 0), blue)
		p(V(2.7, 1.5, 0.2), CF(0, 2.7, -1.35), INK)
		for _, x in { -1, 1 } do
			p(V(0.6, 0.6, 0.3), CF(x * 0.65, 2.85, -1.45), C(140, 255, 220), M.Neon, ball)
			p(V(0.8, 2.2, 0.8), CF(x * 2, -0.1, 0) * A(0, 0, x * 0.25), copper, M.Foil)
			p(V(1, 1.1, 1.3), CF(x * 0.8, -1.8, -0.1), INK)
		end
		p(V(0.9, 0.2, 0.2), CF(0, 4.3, 0) * up, INK, nil, cyl)
		p(V(0.7, 0.7, 0.7), CF(0, 4.9, 0), copper, M.Neon, ball)
		p(V(1.3, 0.9, 0.2), CF(0, 0.1, -1.15), GOLD, M.Foil)
		_, p = model("GadgetPhones")
		for i = 0, 8 do
			local a = i / 8 * math.pi
			p(V(1.1, 0.6, 1.1), CF(math.cos(a) * 2.4, 1 + math.sin(a) * 2.4, 0) * A(0, 0, a + math.pi / 2), GOLD, M.Foil)
		end
		for _, x in { -1, 1 } do
			p(V(1, 2.8, 2.8), CF(x * 2.5, -0.2, 0), GOLD, M.Foil, cyl)
			p(V(0.7, 2.3, 2.3), CF(x * 1.8, -0.2, 0), C(120, 255, 150), nil, cyl)
			p(V(0.2, 1.7, 1.7), CF(x * 3.05, -0.2, 0), WOOD, M.Wood, cyl)
		end
	end
	for _, m in Config.Mascots do
		local _, p = model("Mascot" .. m.Id)
		statue(p, m.Id, CF())
	end
	for _, info in Config.Mines do
		local _, p = model("Mine" .. info.Id)
		local color = Config.Ore[info.Ore].Color
		for _, sx in { -1, 1 } do
			p(V(0.5, 6.2, 0.5), CF(sx * 1.2, 3, 0) * A(0, 0, sx * 0.18), WOOD, M.Wood)
		end
		p(V(0.5, 2.6, 2.6), CF(0, 6, 0) * A(0, math.pi / 2, 0), STEEL, M.Metal, Enum.PartType.Cylinder)
		p(V(3.6, 1.8, 2.8), CF(0, 1, -1), INK, M.Metal)
		for k = 1, 5 do
			p(V(1.2, 1.2, 1.2), CF(-1.5 + k * 0.5, 2.1 + (k % 2) * 0.4, -1 + (k % 3 - 1) * 0.6) * A(k, k * 2, 0), color)
		end
	end
	for _, info in Config.Staff do
		local _, p = model("Staff" .. info.Id)
		p(V(1.8, 2, 1), CF(0, 0, 0), info.Color)
		p(V(0.5, 1.5, 0.1), CF(0, 0.1, -0.5), Color3.new(1, 1, 1))
		p(V(1.4, 1.4, 1.4), CF(0, 1.7, 0), C(240, 200, 160))
		p(V(1.7, 0.6, 1.7), CF(0, 2.5, 0), GOLD)
		p(V(1.9, 0.2, 2.1), CF(0, 2.25, -0.2), GOLD)
		for _, x in { -1, 1 } do
			p(V(0.22, 0.32, 0.1), CF(x * 0.32, 1.8, -0.72), INK)
			p(V(0.6, 1.8, 0.7), CF(x * 1.2, 0, 0) * A(0, 0, x * 0.15), info.Color:Lerp(INK, 0.15))
		end
		p(V(0.6, 0.12, 0.1), CF(0, 1.4, -0.72), INK)
	end
	Builder.Rocket(CF(), folder)
	-- the Moon itself
	local _, p = model("Moon")
	p(V(10, 10, 10), CF(), C(214, 214, 228), M.Sandstone, Enum.PartType.Ball)
	local r = Random.new(3)
	for _ = 1, 12 do
		local d = (r:NextUnitVector() + V(0, 0, -0.7)).Unit
		local s = r:NextNumber(1.2, 3)
		p(V(s, s, s), CF(d * (5.15 - s * 0.42)), C(168, 168, 190), M.Sandstone, Enum.PartType.Ball)
	end
	folder.Parent = parent
end

return Builder
