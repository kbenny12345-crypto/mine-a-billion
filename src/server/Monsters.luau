-- Monsters in the caves, and the giant bear that crashes the market.
-- Every monster is one solid "Body" box that you hit, with a suit and a face welded onto it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Config = require(ReplicatedStorage.Config)

local Monsters = {
	Boss = nil, -- the giant bear while it is here
	OnKill = nil, -- function(mob, damage by player)
	OnHurt = nil, -- function(player, amount, from)
	OnSlam = nil, -- function(spots): the client draws the warning circles
	OnRing = nil, -- function(from, speed, reach): the client draws it rolling out
	OnTimber = nil, -- function(tree, at): somebody chopped it down
	OnThrow = nil, -- function(info): a ball of bad news is coming
	OnReturn = nil, -- function(player, info): somebody hit it back
	OnCharge = nil, -- function(info)
	OnBonk = nil, -- function(at)
	OnChunk = nil, -- function(damage by player): it drops something
	OnBoss = nil, -- function(won, damage by player, everybody is out)
}
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local C = Color3.fromRGB
local rng = Random.new()
local mobs, nextId = {}, 0
local folder = Instance.new("Folder")
folder.Name = "Monsters"
folder.Parent = workspace

local function build(info, scale, boss)
	local body = Instance.new("Part")
	body.Name, body.Size, body.Transparency = "Body", V(3.2, 6, 2.6) * scale, 1
	body.CustomPhysicalProperties = PhysicalProperties.new(1, 0.6, 0)
	local function add(size, at, color, material, shape)
		local p = Instance.new("Part")
		p.Size, p.Color, p.Material, p.Shape = size * scale, color, material or Enum.Material.SmoothPlastic, shape or Enum.PartType.Block
		p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, true
		local w = Instance.new("Weld")
		w.Part0, w.Part1, w.C0, w.Parent = body, p, CF(at.Position * scale) * at.Rotation, p
		p.Parent = body
		return p
	end
	local fur, suit = info.Fur, info.Suit
	local light, white, black = fur:Lerp(Color3.new(1, 1, 1), 0.35), C(250, 250, 250), C(24, 20, 34)
	for _, x in { -0.75, 0.75 } do
		add(V(1, 1.5, 1.2), CF(x, -2.25, 0), suit:Lerp(Color3.new(), 0.25)) -- legs
		add(V(0.9, 2.2, 1), CF(x * 2.35, 0, -0.15) * A(0.25, 0, x * 0.35), suit) -- arms
		add(V(0.95, 0.8, 1.05), CF(x * 2.75, -1.2, -0.5), fur) -- paws
		add(V(0.42, 0.42, 0.2), CF(x * 0.66, 2.35, -1.06), white, Enum.Material.Neon)
		add(V(0.2, 0.3, 0.2), CF(x * 0.6, 2.3, -1.12), black)
		add(V(0.8, 0.2, 0.2), CF(x * 0.66, 2.72, -1.1) * A(0, 0, x * 0.5), black) -- angry eyebrows
		if info.Id == "Bear" then
			add(V(0.8, 0.8, 0.5), CF(x * 1.15, 3.1, 0), fur, nil, Enum.PartType.Ball)
		elseif info.Id == "Bull" then
			add(V(1.1, 0.45, 0.45), CF(x * 1.9, 2.7, 0) * A(0, 0, x * 0.3), C(255, 240, 210))
			add(V(0.42, 0.9, 0.42), CF(x * 2.5, 3.2, 0), C(255, 240, 210))
		elseif info.Id == "Alien" then
			add(V(0.18, 1.2, 0.18), CF(x * 0.8, 3.5, 0) * A(0, 0, -x * 0.35), fur)
			add(V(0.55, 0.55, 0.55), CF(x * 1.1, 4.1, 0), info.Tie, Enum.Material.Neon, Enum.PartType.Ball)
		elseif info.Id == "Shark" then
			add(V(0.3, 0.45, 0.3), CF(x * 0.35, 1.5, -1.5) * A(0, 0, 0.8), white) -- teeth
			add(V(0.3, 0.45, 0.3), CF(x * 0.95, 1.5, -1.4) * A(0, 0, 0.8), white)
		else
			add(V(0.6, 1.1, 0.4), CF(x * 0.95, 3.3, 0) * A(0, 0, -x * 0.2), fur)
		end
	end
	if info.Id == "Shark" then
		add(V(0.4, 1.8, 1.3), CF(0, 3.6, 0.3) * A(0.5, 0, 0), fur) -- fin
	elseif info.Id == "Unicorn" then
		add(V(0.45, 1.1, 0.45), CF(0, 3.5, -0.6) * A(-0.4, 0, 0), C(255, 214, 70), Enum.Material.Neon)
		add(V(0.3, 0.8, 0.3), CF(0, 4.2, -0.9) * A(-0.4, 0, 0), C(255, 240, 150), Enum.Material.Neon)
		for i, c in { C(255, 90, 120), C(255, 190, 60), C(90, 200, 255), C(180, 110, 255) } do
			add(V(0.6, 0.7, 0.8), CF(0, 3.5 - i * 0.62, 1.05), c) -- rainbow mane
		end
	end
	add(V(2.5, 2.7, 1.7), CF(0, -0.2, 0), suit)
	add(V(1, 2.2, 0.2), CF(0, 0, -0.82), white) -- shirt
	add(V(0.42, 1.6, 0.2), CF(0, 0, -0.94), info.Tie)
	add(V(2.1, 2, 1.9), CF(0, 2.1, -0.05), fur)
	add(V(1.1, 0.8, 0.7), CF(0, 1.75, -1.2), light)
	add(V(0.5, 0.35, 0.3), CF(0, 2, -1.56), black)
	add(V(1.5, 1.1, 0.5), CF(2.1, -2, -0.6), C(120, 74, 40)) -- briefcase
	add(V(0.5, 0.25, 0.55), CF(2.1, -1.4, -0.6), C(255, 208, 64))
	if boss then
		add(V(1.6, 0.5, 1.6), CF(0, 3.3, 0), C(255, 208, 64), Enum.Material.Foil) -- a gold crown
		for i = 0, 3 do
			add(V(0.35, 0.6, 0.35), CF((i % 2 - 0.5) * 1.2, 3.7, (i // 2 - 0.5) * 1.2), C(255, 208, 64), Enum.Material.Foil)
		end
	end
	return body
end

local function spawn(info, position, hp, scale, boss)
	nextId += 1
	local mob = { Id = nextId, Info = info, HP = hp, By = {}, HopAt = os.clock() + rng:NextNumber(0.8, 1.6), SeenAt = os.clock() }
	local body = build(info, scale, boss)
	mob.Body = body
	body:SetAttribute("Mob", mob.Id)
	body:SetAttribute("Boss", boss)
	body:SetAttribute("HP", hp)
	body:SetAttribute("Max", hp)
	body:SetAttribute("Label", info.Name)
	body.CFrame = CF(position)
	body.Anchored = boss == true
	if not boss then
		local att = Instance.new("Attachment", body)
		mob.Turn = Instance.new("AlignOrientation")
		mob.Turn.Mode, mob.Turn.Attachment0 = Enum.OrientationAlignmentMode.OneAttachment, att
		mob.Turn.Responsiveness, mob.Turn.MaxTorque, mob.Turn.Parent = 14, 1e7, body
	end
	body.Parent = folder
	if not boss then
		body:SetNetworkOwner(nil)
	end
	mobs[mob.Id] = mob
	return mob
end
local function remove(mob)
	mobs[mob.Id] = nil
	mob.Gone = true
	mob.Body:Destroy()
end

function Monsters.Get(id)
	return mobs[id]
end
function Monsters.Hit(player, mob, damage)
	if mob.Gone or mob.Safe then
		return
	end
	damage = math.min(damage, mob.HP)
	mob.By[player] = (mob.By[player] or 0) + damage
	mob.HP -= damage
	mob.SeenAt = os.clock()
	mob.Body:SetAttribute("HP", mob.HP)
	if mob.Ball then
		mob.Back = mob.HP <= 0.001 and (mob.Back or player) or nil
		return
	elseif mob == Monsters.Boss then
		local step = math.floor((1 - mob.HP / mob.Max) * Config.Boss.Chunks)
		if step > mob.Step and mob.HP > 0 then
			mob.Step = step
			Monsters.OnChunk(mob.By)
		end
	end
	if mob.HP <= 0.001 and mob ~= Monsters.Boss then
		local at = mob.Body.Position
		remove(mob)
		if mob.Tree then
			Monsters.OnTimber(mob, at)
			return
		end
		Monsters.OnKill(mob, at)
	end
end

-- tougher rock means tougher monsters, and more of them
local function room()
	local n = 0
	for _, mob in mobs do
		n += mob.Tree and 0 or 1
	end
	return Config.MobMax - n
end
function Monsters.Cave(floor, depth, world)
	local info = Config.MonsterAt(depth, world)
	local hp = Config.RockAt(depth, world).HP * Config.Cave.HP
	local count = math.min(room(), Config.CaveCount(depth))
	for i = 1, count do
		local a = i / count * math.pi * 2 + 0.5
		spawn(info, floor + V(math.cos(a) * 7, 1, math.sin(a) * 7), hp, 0.9)
	end
	return info, count
end
function Monsters.Ambush(position, depth, world)
	if room() <= 0 then
		return nil
	end
	local info = Config.MonsterAt(depth, world)
	spawn(info, position, Config.RockAt(depth, world).HP * Config.Cave.HP, 0.85)
	return info
end
-- a tree: it stands still and you chop it like anything else
function Monsters.Tree(at, i)
	nextId += 1
	local F = Config.Forest
	local mob = { Id = nextId, Tree = i, Info = { Name = "Tree" }, HP = F.HP, By = {}, SeenAt = os.clock() }
	local body = Instance.new("Part")
	body.Name, body.Size, body.Color, body.Material = "Body", V(3, 8.4, 3), C(150, 98, 58), Enum.Material.Wood
	body.Anchored = true
	body.CFrame = CF(at + V(0, 4.2, 0)) * A(0, i * 0.8, 0)
	for k = 0, 2 do
		local leaf = Instance.new("Part")
		local w = 9 - k * 2.3
		leaf.Name, leaf.Size, leaf.Material = "Leaf", V(w, 3.4, w), Enum.Material.Grass
		leaf.Color = C(70 + k * 18, 160 + k * 18 + i % 3 * 8, 80)
		leaf.Anchored, leaf.CanCollide, leaf.CanQuery, leaf.CanTouch = true, false, false, false
		leaf.CFrame = CF(at + V(0, 9.6 + k * 2.9, 0)) * A(0, i + k * 0.5, 0)
		leaf.Parent = body
	end
	for name, v in { Mob = mob.Id, Tree = true, HP = mob.HP, Max = mob.HP } do
		body:SetAttribute(name, v)
	end
	mob.Body = body
	mobs[mob.Id] = mob
	body.Parent = folder
end
function Monsters.Clear(world) -- the pit is refilling
	for _, mob in table.clone(mobs) do
		if mob ~= Monsters.Boss and not mob.Ball and not mob.Tree and Config.WorldAt(mob.Body.Position) == world then
			remove(mob)
		end
	end
end

local function living()
	local list = {}
	for _, p in Players:GetPlayers() do
		local h = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
		local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if h and r and h.Health > 0 then
			table.insert(list, { Player = p, Root = r, Humanoid = h })
		end
	end
	return list
end

local function biting(player)
	local n = 0
	for _, m in mobs do
		if m.BiteAt and m.Target == player then
			n += 1
		end
	end
	return n
end
-- hop at the nearest player. Up close they crouch for half a second first, so you can step back
local function think(mob, people)
	local body, now = mob.Body, os.clock()
	local best, gap
	for _, p in people do
		local g = Config.Gap(body, p.Root.Position)
		if g < 45 and (not gap or g < gap) then
			best, gap = p, g
		end
	end
	if body.Position.Y < -380 or now - mob.SeenAt > 60 then
		remove(mob)
		return
	end
	if not best then
		return
	end
	mob.SeenAt = now
	local to = best.Root.Position - body.Position
	local flat = V(to.X, 0, to.Z)
	if flat.Magnitude > 0.5 then
		flat = flat.Unit
		mob.Turn.CFrame = CFrame.lookAt(V(), flat)
	end
	if mob.BiteAt then
		if now >= mob.BiteAt then
			mob.BiteAt = nil
			mob.HopAt = now + 0.9
			body:SetAttribute("Angry", false)
			if gap < 4.5 then
				best.Humanoid:TakeDamage(mob.Info.Hurt)
				Monsters.OnHurt(best.Player, mob.Info.Hurt, body.Position)
			end
		end
	elseif now >= mob.HopAt then
		if gap < 3 and biting(best.Player) < 2 then
			mob.Target = best.Player
			mob.BiteAt = now + 0.5
			body:SetAttribute("Angry", true)
		elseif math.abs(body.AssemblyLinearVelocity.Y) < 3 then
			mob.HopAt = now + rng:NextNumber(0.7, 1.1)
			-- if somebody else is already attacking, circle around instead of piling on
			body.AssemblyLinearVelocity = gap < 3 and flat:Cross(V(0, 1, 0)) * 12 + V(0, 30, 0) or flat * math.min(24, 8 + gap) + V(0, 38, 0)
		end
	end
end
task.spawn(function()
	while true do
		task.wait(0.1)
		if next(mobs) then
			local people = living()
			for _, mob in table.clone(mobs) do
				if mob ~= Monsters.Boss and not mob.Ball and not mob.Tree and not mob.Gone then
					think(mob, people)
				end
			end
		end
	end
end)

---------------------------------------------------------------- THE BEAR MARKET
-- It fights in a pattern you can learn: slams (run out of the circle), rings (jump over them),
-- and then it gets dizzy, which is the best time to hit it.
local B = Config.Boss
local function earthlings()
	local n = 0
	for _, p in living() do
		if Config.WorldAt(p.Root.Position) == 1 then
			n += 1
		end
	end
	return math.max(1, n)
end
local function flat(v)
	return V(v.X, 0, v.Z)
end

-- everybody gets two tries. Returns how many are left
function Monsters.Lives(player)
	local boss = Monsters.Boss
	return B.Lives - (boss and boss.Deaths[player] or 0)
end
function Monsters.Died(player)
	local boss = Monsters.Boss
	if not boss.Safe and Monsters.Lives(player) > 0 then
		boss.Deaths[player] = (boss.Deaths[player] or 0) + 1
		boss.In[player] = true
		player:SetAttribute("BearLives", Monsters.Lives(player))
	end
	return Monsters.Lives(player)
end
local function allOut(boss) -- is everybody who joined the fight out of lives?
	local any = false
	for player in boss.In do
		if player.Parent then
			any = true
			if Monsters.Lives(player) > 0 then
				return false
			end
		end
	end
	return any
end

function Monsters.StartBoss()
	if Monsters.Boss then
		return
	end
	local count = earthlings()
	local hurt = math.min(B.HurtMax, B.Hurt + B.HurtPerPlayer * (count - 1))
	local stand = B.Pos + V(0, 3 * B.Scale, 0)
	local info = table.clone(Config.Monsters[1])
	info.Name = "THE MARKET BEAR"
	local boss = spawn(info, stand + V(0, 130, 0), B.HP + B.PerPlayer * count, B.Scale, true)
	boss.Safe = true
	boss.Max, boss.Step, boss.Deaths, boss.In = boss.HP, 0, {}, {}
	Monsters.Boss = boss
	local body = boss.Body
	local ends = math.huge
	local face = CF(stand)

	local function over()
		return boss.HP <= 0.001 or os.clock() > ends or allOut(boss)
	end
	local function glide(time, goal, dir)
		TweenService:Create(body, TweenInfo.new(time, Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), { CFrame = goal }):Play()
	end
	local function jump(warn)
		glide(warn * 0.6, face + V(0, 6, 0))
		task.wait(warn * 0.65)
		glide(warn * 0.3, face, Enum.EasingDirection.In)
		task.wait(warn * 0.35)
	end
	local function near() -- everybody up here who still has a life left
		local list = {}
		for _, p in living() do
			if Monsters.Lives(p.Player) > 0 and Config.WorldAt(p.Root.Position) == 1 and p.Root.Position.Y > -2 and (p.Root.Position - B.Pos).Magnitude < 70 then
				boss.In[p.Player] = true
				table.insert(list, p)
			end
		end
		rng:Shuffle(list)
		return list
	end
	local function hit(p, from)
		if Monsters.Lives(p.Player) <= 0 then
			return
		end
		p.Humanoid:TakeDamage(hurt)
		Monsters.OnHurt(p.Player, hurt, from)
	end

	local moves = {}
	function moves.Slam(warn, angry)
		local spots = {}
		for i, p in near() do
			if i > 3 then
				break
			end
			table.insert(spots, flat(p.Root.Position))
			if angry then -- and where you are running to
				local v = flat(p.Root.AssemblyLinearVelocity)
				if v.Magnitude > 4 then
					table.insert(spots, flat(p.Root.Position + v.Unit * 17))
				end
			end
		end
		if #spots == 0 then
			return
		end
		face = CFrame.lookAt(stand, V(spots[1].X, stand.Y, spots[1].Z + 0.01))
		Monsters.OnSlam(spots, warn)
		jump(warn)
		for _, p in living() do
			for _, spot in spots do
				local d = p.Root.Position - spot
				if flat(d).Magnitude < B.Radius and d.Y < 7 and d.Y > -2 then
					hit(p, spot)
					break
				end
			end
		end
	end
	function moves.Ring(warn)
		jump(warn)
		Monsters.OnRing(B.Pos, B.RingSpeed, B.RingReach)
		-- the ring rolls out over the ground on its own, so two of them can follow each other
		task.spawn(function()
			local start, done = os.clock(), {}
			while not over() do
				local r = (os.clock() - start) * B.RingSpeed
				if r > B.RingReach then
					break
				end
				for _, p in living() do
					local d = p.Root.Position - B.Pos
					if not done[p.Player] and math.abs(flat(d).Magnitude - r) < 1.8 and d.Y > -2 then
						done[p.Player] = true
						if d.Y < 4.6 then -- not in the air
							hit(p, B.Pos)
						end
					end
				end
				task.wait()
			end
		end)
	end
	function moves.Rings(warn)
		moves.Ring(warn)
		if not over() then
			moves.Ring(warn * 0.8)
		end
	end
	-- CHARGE: it runs down a lane. If it hits nobody, it bonks its head
	function moves.Charge(warn)
		local first = near()[1]
		if not first then
			return
		end
		local to = flat(first.Root.Position - stand)
		local dir = to.Magnitude > 4 and to.Unit or V(1, 0, 0)
		local goal = stand + dir * math.clamp(to.Magnitude + 12, 26, 50)
		goal = V(math.clamp(goal.X, -56, 56), stand.Y, math.clamp(goal.Z, 54, 80))
		dir = flat(goal - stand).Unit
		face = CFrame.lookAt(stand, goal)
		Monsters.OnCharge({ From = flat(stand), To = flat(goal), Warn = warn, Wide = B.Lane })
		glide(warn * 0.9, CFrame.lookAt(stand - dir * 4, goal) * A(0.18, 0, 0))
		task.wait(warn)
		body.CanCollide = false
		glide(0.6, CFrame.lookAt(goal, goal + dir), Enum.EasingDirection.In)
		local stop, done = os.clock() + 0.65, {}
		while os.clock() < stop do
			for _, p in living() do
				local d = p.Root.Position - body.Position
				if not done[p.Player] and flat(d).Magnitude < B.Lane / 2 + 1 and p.Root.Position.Y > -2 and d.Y < 7 then
					done[p.Player] = true
					hit(p, body.Position)
				end
			end
			task.wait()
		end
		face = CFrame.lookAt(goal, goal + dir)
		if not next(done) and not over() then
			Monsters.OnBonk(body.Position)
			moves.Dizzy(nil, nil, B.Bonk)
		end
		face = CFrame.lookAt(stand, stand - dir)
		glide(0.5, face)
		task.wait(0.5)
		body.CanCollide = true
	end
	-- THROW: balls of bad news. Hit one while it's in the air and it flies back at the bear
	function moves.Throw(warn, angry)
		for i, p in near() do
			if i > 3 then
				break
			end
			task.spawn(function()
				if i > 1 then
					task.wait(i * 0.25)
				end
				nextId += 1
				local time = B.Ball * (angry and 0.85 or 1)
				local spot = flat(p.Root.Position)
				local ball = { Id = nextId, Ball = true, Info = { Name = "Bad News" }, HP = B.BallHP, By = {}, SeenAt = os.clock() }
				local part = Instance.new("Part")
				part.Name, part.Shape, part.Size = "Body", Enum.PartType.Ball, V(7, 7, 7)
				part.Color, part.Material = C(255, 70, 60), Enum.Material.Neon
				part.Anchored, part.CanCollide, part.CanTouch = true, false, false
				part:SetAttribute("Mob", ball.Id)
				part:SetAttribute("Ball", true)
				part:SetAttribute("HP", ball.HP)
				part:SetAttribute("Max", ball.HP)
				ball.Body = part
				local from = body.Position + V(0, 11, 0)
				part.Position = from
				part.Parent = folder
				mobs[ball.Id] = ball
				Monsters.OnThrow({ Id = ball.Id, Spot = spot, Time = time, UserId = p.Player.UserId })
				local start = os.clock()
				while not ball.Back and not over() do
					local u = (os.clock() - start) / time
					if u >= 1 then
						break
					end
					local k = 1 - (1 - u) ^ 1.7 -- it slows down over your head, so there is time to swing
					part.CFrame = CF(from:Lerp(spot + V(0, 3, 0), k) + V(0, math.sin(u * math.pi) * 9, 0)) * A(u * 9, u * 5, 0)
					task.wait()
				end
				if ball.Back then
					Monsters.OnReturn(ball.Back, { Id = ball.Id, At = part.Position })
					TweenService:Create(part, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = body.CFrame + V(0, 5, 0) }):Play()
					task.wait(0.36)
					if not boss.Gone and boss.HP > 0 then
						Monsters.Hit(ball.Back, boss, boss.Max * B.BallHurts)
					end
				elseif not over() then
					for _, q in living() do
						local d = q.Root.Position - spot
						if flat(d).Magnitude < B.Radius * 0.8 and d.Y < 7 and d.Y > -2 then
							hit(q, spot)
						end
					end
				end
				remove(ball)
			end)
		end
		jump(warn)
		task.wait(B.Ball * 0.55)
	end
	function moves.Dizzy(_, _, seconds)
		boss.Dizzy = true
		body:SetAttribute("Dizzy", true)
		local stop = os.clock() + (seconds or B.Dizzy)
		local side = 1
		while os.clock() < stop and not over() do
			side = -side
			glide(0.4, face * A(0.1, 0, 0.16 * side), Enum.EasingDirection.InOut)
			task.wait(0.4)
		end
		glide(0.2, face)
		boss.Dizzy = false
		body:SetAttribute("Dizzy", false)
	end

	task.spawn(function()
		glide(1.4, CF(stand), Enum.EasingDirection.In)
		task.wait(1.4)
		boss.Safe = false
		Monsters.OnSlam({ B.Pos }, 0)
		ends = os.clock() + B.Time
		task.wait(1.6)
		local i = 0
		while not over() do
			i = i % #B.Moves + 1
			local angry = boss.HP < boss.Max / 2
			if angry and not body:GetAttribute("Rage") then
				body:SetAttribute("Rage", true)
				jump(0.9)
			end
			local ok, err = pcall(moves[B.Moves[i]], B.Warn * (angry and 0.85 or 1), angry)
			if not ok then
				warn(err)
			end
			local rest = os.clock() + B.Rest * (angry and 0.75 or 1)
			while os.clock() < rest and not over() do
				task.wait()
			end
		end
		local won = boss.HP <= 0.001
		local out = allOut(boss)
		if not won then -- it jumps away
			boss.Safe = true
			glide(1, CF(stand + V(0, 150, 0)), Enum.EasingDirection.In)
			task.wait(1)
		end
		remove(boss)
		Monsters.Boss = nil
		for _, p in Players:GetPlayers() do
			p:SetAttribute("BearLives", nil)
		end
		Monsters.OnBoss(won, boss.By, out)
	end)
end

return Monsters
