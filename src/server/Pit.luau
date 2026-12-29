-- The shared pit. Blocks only exist once they can be seen, so a 60-layer pit stays light.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Config)
local P = Config.Pit

local Pit = {
	Dug = { 0, 0 }, -- in each world, since the last refill
	OnBreak = nil, -- function(player, block, position, byBoom)
	OnBoom = nil, -- function(position)
	CanBreak = nil, -- function(player, block): is their tool strong enough?
}
local rng = Random.new()
local grid = {} -- [key] = block, or false once dug out
local folder = Instance.new("Folder")
folder.Name = "Blocks"
folder.Parent = workspace

local SIDES = { { 1, 0, 0 }, { -1, 0, 0 }, { 0, 1, 0 }, { 0, -1, 0 }, { 0, 0, 1 }, { 0, 0, -1 } }

local function inside(x, d, z)
	return x >= 0 and z >= 0 and d >= 0 and x < P.N and z < P.N and d < P.Depth
end

local function rollOre(d, world)
	local total, options = 0, {}
	for _, o in Config.Ores do
		if d >= o.From and (o.World or 1) == world then
			local w = math.exp(-((d - o.Peak) / 7) ^ 2)
			total += w
			table.insert(options, { o, w })
		end
	end
	local r = rng:NextNumber() * total
	for _, pair in options do
		r -= pair[2]
		if r <= 0 then
			return pair[1]
		end
	end
	return options[#options][1]
end

local function make(x, d, z, world, vein, rich)
	local key = Config.Key(x, d, z, world)
	if not inside(x, d, z) or grid[key] ~= nil then
		return
	end
	local rock = Config.RockAt(d, world)
	local block = { Key = key, Depth = d, World = world, HP = rock.HP, Rock = rock.Id }
	local color, material = rock.Color, rock.Material
	if d >= 3 and rng:NextNumber() < P.BoomChance then
		block.Boom = true
		block.HP = Config.Boom.HP + d * Config.Boom.HPPerLayer
		color, material = Config.Boom.Color, Enum.Material.Neon
	elseif vein and d >= vein.From and rng:NextNumber() < P.Vein then
		block.Ore = vein
	elseif rng:NextNumber() < (rich and 0.75 or P.OreChance) then
		block.Ore = rollOre(d, world)
	end
	if block.Ore then
		block.HP = math.max(block.Ore.HP, rock.HP)
	end
	block.Max = block.HP
	block.Need = math.max(rock.Need, block.Ore and block.Ore.Need or 1)
	local part = Instance.new("Part")
	part.Name = tostring(key)
	part.Size = Vector3.one * P.Size
	part.Position = Config.CellPos(x, d, z, world)
	part.Anchored = true
	part.CastShadow = false
	part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	part.Material = material
	local shade = rng:NextNumber(-0.07, 0.07) -- so the walls don't look flat
	part.Color = shade > 0 and color:Lerp(Color3.new(1, 1, 1), shade) or color:Lerp(Color3.new(), -shade)
	part:SetAttribute("HP", block.HP)
	part:SetAttribute("Max", block.Max)
	part:SetAttribute("Need", block.Need)
	if block.Ore then
		part:SetAttribute("Ore", block.Ore.Id)
	elseif block.Boom then
		part:SetAttribute("Boom", true)
	end
	block.Part = part
	grid[key] = block
	part.Parent = folder
end

function Pit.Block(key)
	return grid[key] or nil
end

-- the big drill takes a block out in one go. Returns what was inside
function Pit.Smash(key, need)
	local block = grid[key]
	if not block then
		return nil
	end
	grid[key] = false
	local x, d, z, world = Config.Cell(key)
	Pit.Dug[world] += 1
	block.Part:Destroy()
	for _, s in SIDES do
		make(x + s[1], d + s[2], z + s[3], world, block.Ore)
	end
	if block.Need > need then
		return nil -- too hard: the drill gets through, but it only makes dust
	end
	return block.Ore and block.Ore.Id or not block.Boom and block.Rock or nil, block
end
-- has this block been dug out already?
function Pit.Open(key)
	return grid[key] == false
end

local explode
local function clear(player, block, byBoom)
	if grid[block.Key] ~= block then
		return
	end
	grid[block.Key] = false
	local x, d, z, world = Config.Cell(block.Key)
	Pit.Dug[world] += 1
	local at = block.Part.Position
	block.Part:Destroy()
	for _, s in SIDES do
		make(x + s[1], d + s[2], z + s[3], world, block.Ore)
	end
	if Pit.OnBreak then
		Pit.OnBreak(player, block, at, byBoom)
	end
end

local function light(player, block)
	if block.Lit then
		return
	end
	block.Lit = true
	block.Part:SetAttribute("Lit", true) -- every screen flashes it
	task.delay(Config.Boom.Fuse, function()
		if grid[block.Key] == block then
			explode(player, block)
		end
	end)
end

function explode(player, block)
	local x, d, z, world = Config.Cell(block.Key)
	local r = Config.Boom.Radius
	local at = block.Part.Position
	clear(player, block, true)
	for dx = -r, r do
		for dd = -r, r do
			for dz = -r, r do
				if dx * dx + dd * dd + dz * dz <= r * r + 0.5 and inside(x + dx, d + dd, z + dz) then
					-- the blast digs through blocks nobody has seen yet, too
					make(x + dx, d + dd, z + dz, world)
					local b = grid[Config.Key(x + dx, d + dd, z + dz, world)]
					if b and not Pit.CanBreak(player, b) then
						continue -- too hard, even for a bomb
					end
					if b and b.Boom then
						light(player, b)
					elseif b then
						clear(player, b, true)
					end
				end
			end
		end
	end
	if Pit.OnBoom then
		Pit.OnBoom(at)
	end
end

function Pit.Hit(player, block, damage)
	if block.Lit or grid[block.Key] ~= block or not Pit.CanBreak(player, block) then
		return
	end
	block.HP -= damage
	if block.HP > 0.001 then
		block.Part:SetAttribute("HP", block.HP)
	elseif block.Boom then
		light(player, block)
	else
		clear(player, block, false)
	end
end

-- the blocks touching this one (for tools that splash)
function Pit.Around(block)
	local x, d, z, world = Config.Cell(block.Key)
	local list = {}
	for _, s in SIDES do
		local b = inside(x + s[1], d + s[2], z + s[3]) and grid[Config.Key(x + s[1], d + s[2], z + s[3], world)]
		if b then
			table.insert(list, b)
		end
	end
	return list
end

-- hollows out a cave right under a block and returns the middle of its floor
function Pit.Cave(block)
	local x, d, z, world = Config.Cell(block.Key)
	if d + 5 >= P.Depth then
		return nil
	end
	local cx, cz = math.clamp(x, 2, P.N - 3), math.clamp(z, 2, P.N - 3)
	local cells = {}
	for dx = -2, 2 do
		for dz = -2, 2 do
			for dd = 1, 3 do
				if math.abs(dx) + math.abs(dz) < 4 or (cx + dx == x and cz + dz == z) then
					local key = Config.Key(cx + dx, d + dd, cz + dz, world)
					if grid[key] then
						grid[key].Part:Destroy()
					end
					grid[key] = false
					table.insert(cells, { cx + dx, d + dd, cz + dz })
				end
			end
		end
	end
	for _, c in cells do
		for _, s in SIDES do
			make(c[1] + s[1], c[2] + s[2], c[3] + s[3], world, nil, true)
		end
	end
	local lamp = Instance.new("Part")
	lamp.Name, lamp.Shape, lamp.Size = "CaveLamp", Enum.PartType.Ball, Vector3.one * 1.6
	lamp.Material, lamp.Color = Enum.Material.Neon, Color3.fromRGB(255, 200, 110)
	lamp.Anchored, lamp.CanCollide, lamp.CanQuery, lamp.CanTouch = true, false, false, false
	lamp.Position = Config.CellPos(cx, d + 1, cz, world) + Vector3.new(0, 1, 0)
	local light = Instance.new("PointLight")
	light.Range, light.Brightness, light.Color, light.Parent = 34, 1.6, lamp.Color, lamp
	lamp.Parent = folder
	return Config.CellPos(cx, d + 3, cz, world)
end

function Pit.Fill(world)
	for key in grid do
		if select(4, Config.Cell(key)) == world then
			grid[key] = nil
		end
	end
	Pit.Dug[world] = 0
	local old = folder:GetChildren()
	for i, part in old do
		if Config.WorldAt(part.Position) == world then
			part:Destroy()
		end
		if i % 800 == 0 then
			task.wait()
		end
	end
	for x = 0, P.N - 1 do
		for z = 0, P.N - 1 do
			make(x, 0, z, world)
		end
	end
end

return Pit
