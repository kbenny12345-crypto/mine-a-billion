-- Life around the pit: investors out for a walk, your staff at work, and a little ore train.
-- All of it is only on your own screen, so it costs the server nothing.
local RunService = game:GetService("RunService")
local Config = require(game:GetService("ReplicatedStorage").Config)
local G = require(script.Parent.G)
local Kit = require(script.Parent.Kit)
local World = require(script.Parent.World)

local Life = {}
local New = Kit.New
local V, CF = Vector3.new, CFrame.new
local C = Color3.fromRGB
local rng = Random.new()
local walkers = {}
local folder = New("Folder", { Name = "Life", Parent = workspace })
local SKIN = { C(255, 220, 180), C(230, 180, 130), C(170, 120, 80), C(110, 74, 50) }

local function block(size, color, material, parent)
	return New("Part", { Size = size, Color = color, Material = material or Enum.Material.SmoothPlastic, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Parent = parent or folder })
end

-- 'pick' returns the next place to walk to
local function person(suit, hat, pick, speed)
	local skin = SKIN[rng:NextInteger(1, #SKIN)]
	local model = New("Model", { Name = "Person", Parent = folder })
	local w = {
		Model = model, Pick = pick, Speed = speed, At = pick(), Wait = rng:NextNumber(0, 3), Phase = rng:NextNumber(0, 6), Face = 0,
		Body = block(V(1.8, 2, 1), suit, nil, model), Shirt = block(V(0.5, 1.5, 0.1), Color3.new(1, 1, 1), nil, model),
		Head = block(V(1.3, 1.3, 1.3), skin, nil, model), Hat = block(V(1.5, 0.5, 1.5), hat, nil, model),
		Eyes = block(V(0.8, 0.25, 0.1), C(30, 26, 40), nil, model),
		Left = block(V(0.8, 1.6, 0.9), suit:Lerp(Color3.new(), 0.3), nil, model), Right = block(V(0.8, 1.6, 0.9), suit:Lerp(Color3.new(), 0.3), nil, model),
	}
	w.Goal = w.At
	table.insert(walkers, w)
	return w
end
local function stroll(w, dt, scared)
	local d = V(w.Goal.X - w.At.X, 0, w.Goal.Z - w.At.Z)
	local moving = d.Magnitude > 0.6
	if moving then
		local speed = w.Speed * (scared and 3 or 1)
		w.At += d.Unit * math.min(d.Magnitude, speed * dt)
		w.Face = math.atan2(-d.X, -d.Z)
		w.Phase += dt * speed * 1.3
	else
		w.Wait -= dt * (scared and 9 or 1)
		if w.Wait <= 0 then
			w.Wait = rng:NextNumber(0.5, 4)
			w.Goal = w.Pick(w.At)
		end
	end
	local step = moving and math.sin(w.Phase) or 0
	local base = CF(w.At + V(0, math.abs(step) * 0.25, 0)) * CFrame.Angles(0, w.Face, 0)
	w.Body.CFrame = base * CF(0, 2.6, 0)
	w.Shirt.CFrame = base * CF(0, 2.7, -0.5)
	w.Head.CFrame = base * CF(0, 4.2, 0)
	w.Hat.CFrame = base * CF(0, 5, 0)
	w.Eyes.CFrame = base * CF(0, 4.3, -0.66)
	w.Left.CFrame = base * CF(-0.45, 1.6, 0) * CFrame.Angles(step * 0.7, 0, 0) * CF(0, -0.8, 0)
	w.Right.CFrame = base * CF(0.45, 1.6, 0) * CFrame.Angles(-step * 0.7, 0, 0) * CF(0, -0.8, 0)
end

-- investors follow the paths around the pit
local RING = { V(-61, 0.3, -60), V(61, 0.3, -60), V(61, 0.3, 60), V(-61, 0.3, 60) }
local function investor()
	local corner = rng:NextInteger(1, 4)
	local turn = rng:NextInteger(0, 1) * 2 - 1
	return function(at)
		local from = RING[corner]
		if at then
			corner = (corner - 1 + turn) % 4 + 1
		end
		local side = V(rng:NextNumber(-5, 5), 0, rng:NextNumber(-5, 5))
		return (at and RING[corner] or from:Lerp(RING[corner % 4 + 1], rng:NextNumber())) + side
	end
end

-- staff walk around in front of their company, one for every role you hired
local teams = {}
local function team(company)
	if not company:IsA("Model") then
		return
	end
	task.wait() -- the attributes arrive with the building
	local base = company:GetBoundingBox()
	local owner = company:GetAttribute("Owner")
	for _, p in Config.Plots do
		if (p.Position - V(base.X, 0, base.Z)).Magnitude < 24 then
			base = p
		end
	end
	local mine = {}
	teams[company] = mine
	for _, role in Config.Staff do
		if owner and (company:GetAttribute(role.Id) or 0) > 0 then
			local w = person(role.Color, C(255, 208, 64), function()
				return base * V(rng:NextNumber(-16, 10), 0.6, rng:NextNumber(-9, -4))
			end, 4)
			local g = New("BillboardGui", { Size = UDim2.fromScale(5, 1.1), StudsOffset = V(0, 2, 0), MaxDistance = 70, LightInfluence = 0, Parent = w.Head })
			Kit.Label({ Text = role.Name, Size = UDim2.fromScale(1, 1), TextColor3 = role.Color:Lerp(Color3.new(1, 1, 1), 0.4), Parent = g })
			table.insert(mine, w)
		end
	end
end
local function goHome(company)
	for _, w in teams[company] or {} do
		w.Model:Destroy()
		table.remove(walkers, table.find(walkers, w))
	end
	teams[company] = nil
end

-- the ore train circles the pit
local SIDE = 53
local function onTrack(s)
	s %= SIDE * 8
	local k, t = s // (SIDE * 2), s % (SIDE * 2) - SIDE
	return CFrame.Angles(0, -k * math.pi / 2, 0) * CF(t, 0.5, -SIDE) * CFrame.Angles(0, -math.pi / 2, 0)
end
local function train()
	for k = 0, 3 do
		local turn = CFrame.Angles(0, k * math.pi / 2, 0)
		for _, off in { -1, 1 } do
			block(V(SIDE * 2 + 2, 0.3, 0.3), C(150, 156, 172), Enum.Material.Metal).CFrame = turn * CF(0, 0.55, -SIDE + off)
		end
		for i = -8, 8 do
			block(V(0.9, 0.2, 3.4), C(120, 80, 50), Enum.Material.Wood).CFrame = turn * CF(i * 6.2, 0.35, -SIDE)
		end
	end
	local cars = {}
	for i = 0, 3 do
		local color = i == 0 and C(230, 70, 70) or C(60, 60, 84)
		local pieces = { { block(V(2.8, 1.8, 4), color, Enum.Material.Metal), CF(0, 1.6, 0) }, { block(V(3, 0.4, 4.2), C(40, 36, 56)), CF(0, 0.8, 0) } }
		if i == 0 then
			table.insert(pieces, { block(V(2.8, 2, 1.8), color), CF(0, 3, 1) })
			table.insert(pieces, { block(V(0.9, 1.8, 0.9), C(40, 36, 56)), CF(0, 3.2, -1.1) })
		else
			for n = 1, 3 do
				table.insert(pieces, { block(V(1.6, 1.6, 1.6), Config.Ores[i * 2 - 1].Color), CF(0, 2.6, -2.2 + n * 1.1) * CFrame.Angles(n, n * 2, 1) })
			end
		end
		table.insert(cars, pieces)
	end
	return cars
end

function Life.Start()
	for i = 1, 7 do
		person(({ C(50, 60, 110), C(80, 80, 96), C(120, 50, 60) })[i % 3 + 1], C(36, 32, 48), investor(), rng:NextNumber(4, 6))
	end
	local cars = train()
	local companies = workspace:WaitForChild("Companies")
	companies.ChildAdded:Connect(team)
	companies.ChildRemoved:Connect(goHome)
	for _, c in companies:GetChildren() do
		task.spawn(team, c)
	end
	local along = 0
	RunService.RenderStepped:Connect(function(dt)
		if workspace.CurrentCamera.CFrame.Position.Y < -12 or World.Now == 2 then
			return -- nobody can see them from down in the pit
		end
		for _, w in walkers do
			stroll(w, dt, G.Bear)
		end
		along += dt * (G.Bear and 34 or 13)
		for i, pieces in cars do
			local at = onTrack(along - i * 4.8)
			for _, p in pieces do
				p[1].CFrame = at * p[2]
			end
		end
	end)
end

return Life
