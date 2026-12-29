-- Digging: hold on a block to hit it, and aim for the glowing weak spot to hit harder and build a combo.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Debris = game:GetService("Debris")

local Config = require(ReplicatedStorage.Config)
local G = require(script.Parent.G)
local Sound = require(script.Parent.Sound)
local Kit = require(script.Parent.Kit)
local World = require(script.Parent.World)

local Dig = { Combo = 0, Crits = 0 }
local New = Kit.New
local V = Vector3.new
local player = Players.LocalPlayer
local blocks = workspace:WaitForChild("Blocks")
local camera = workspace.CurrentCamera

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
local mobs = workspace:WaitForChild("Monsters")
params.FilterDescendantsInstances = { blocks, mobs }
local onlyMobs = RaycastParams.new()
onlyMobs.FilterType = Enum.RaycastFilterType.Include
onlyMobs.FilterDescendantsInstances = { mobs }
local onlyRock = RaycastParams.new()
onlyRock.FilterType = Enum.RaycastFilterType.Include
onlyRock.FilterDescendantsInstances = { blocks }

local holding -- nil, "Point" (mouse or finger) or "Button"
local finger, fingerAt, fingerStart
local lastHit, lastCrit = 0, 0
local target, face, spot -- the block, the side we look at, and where its weak spot is (face and spot turn with the block)
local shake = 0
local layer -- for floating text

---------------------------------------------------------------- THE WEAK SPOT
-- drawn on the screen itself, so crystals or your own character never hide it
local MID = Vector2.new(0.5, 0.5)
local round = UDim.new(0.5, 0)
local disc = New("Frame", { Name = "WeakSpot", AnchorPoint = MID, BackgroundColor3 = Kit.Yellow, BackgroundTransparency = 0.25, Visible = false }, { Kit.Corner(round), Kit.Stroke(4, Kit.Ink, true) })
New("Frame", { Size = UDim2.fromScale(0.45, 0.45), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = MID, BackgroundColor3 = Color3.new(1, 1, 1), Parent = disc }, { Kit.Corner(round) })
local outline = New("SelectionBox", { LineThickness = 0.06, Color3 = Color3.new(1, 1, 1), SurfaceTransparency = 1 })
local bar = New("Frame", { Name = "Health", Size = UDim2.fromOffset(130, 18), AnchorPoint = MID, BackgroundColor3 = Kit.Ink, Visible = false }, { Kit.Corner(round), Kit.Stroke(3, Kit.Ink, true) })
local barFill = New("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Kit.Green, Parent = bar }, { Kit.Corner(round) })
local lock = New("Frame", { Name = "Lock", Size = UDim2.fromOffset(300, 76), AnchorPoint = MID, BackgroundTransparency = 1, Visible = false })
Kit.Label({ Text = "TOO HARD", Size = UDim2.fromScale(1, 0.55), TextColor3 = Kit.Red, Stroke = 3, Parent = lock })
local lockLabel = Kit.Label({ Text = "", Size = UDim2.fromScale(1, 0.42), Position = UDim2.fromScale(0, 0.56), Stroke = 3, Parent = lock })

local rng = Random.new()
local function sideways(normal)
	local a = math.abs(normal.Y) > 0.9 and V(1, 0, 0) or V(0, 1, 0)
	return a, normal:Cross(a)
end
local function moveSpot(away)
	local a, b = sideways(face)
	local half = target.Size / 2
	local center = face * half
	local wide, tall = math.abs(a:Dot(half)) * 0.63, math.abs(b:Dot(half)) * 0.63
	local best
	for _ = 1, 6 do -- always hop somewhere new
		local p = center + a * rng:NextNumber(-wide, wide) + b * rng:NextNumber(-tall, tall)
		if target:GetAttribute("Boss") then
			p = V(p.X, math.min(p.Y, half.Y * 0.2), p.Z)
		end
		if not best or not away or (p - away).Magnitude > (best - away).Magnitude then
			best = p
		end
	end
	spot = best
end
local function aim(part, normal)
	if part then -- which side is it, from the block's own point of view?
		local n = part.CFrame:VectorToObjectSpace(normal)
		normal = V(math.round(n.X), math.round(n.Y), math.round(n.Z))
	end
	if part == target and normal == face then
		return
	end
	target, face = part, normal
	outline.Adornee, outline.Parent = part, part and World.Folder or nil
	if not part then
		disc.Visible, bar.Visible, lock.Visible = false, false, false
	end
	if part then
		moveSpot()
	end
end
function Dig.Target()
	return target, spot and target and target.CFrame:PointToWorldSpace(spot)
end

---------------------------------------------------------------- WHAT ARE WE POINTING AT?
local function rootPart()
	local c = player.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	return h and h.Health > 0 and c:FindFirstChild("HumanoidRootPart") or nil
end
local function near(part, root)
	if part:GetAttribute("Mob") then
		return Config.Gap(part, root.Position) <= Config.Pit.Reach
	end
	return (part.Position - root.Position).Magnitude <= Config.Pit.Reach
end
local function look(position, root, mouse)
	-- fingers are measured from below the top bar, the mouse from the very top
	local ray = mouse and camera:ViewportPointToRay(position.X, position.Y) or camera:ScreenPointToRay(position.X, position.Y)
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 200, params)
	-- monsters move, so a near miss still counts
	if not hit or not hit.Instance:GetAttribute("Mob") then
		local close = workspace:Spherecast(ray.Origin, 1.3, ray.Direction * 200, onlyMobs)
		if close and (not hit or close.Distance < hit.Distance) then
			hit = close
		end
	end
	if hit and near(hit.Instance, root) then
		return hit
	end
	return nil
end
-- the DIG button takes the block in front of you, or the one under your feet
local function ahead(root)
	-- monsters first
	local best, gap
	for _, m in mobs:GetChildren() do
		local g = Config.Gap(m, root.Position)
		if g < 15 and (not gap or g < gap) then
			best, gap = m, g
		end
	end
	if best then
		-- monsters can stand right on top of you, where a ray would miss them, so only check for rock in between
		local to = best.Position - root.Position
		if not workspace:Raycast(root.Position, to, onlyRock) then
			local l = best.CFrame:VectorToObjectSpace(-to)
			local side = math.abs(l.X) > math.abs(l.Z) and V(math.sign(l.X), 0, 0) or V(0, 0, l.Z > 0 and 1 or -1)
			return { Instance = best, Normal = best.CFrame:VectorToWorldSpace(side), Position = best.CFrame:PointToWorldSpace(side * best.Size / 2) }
		end
	end
	local flat = root.CFrame.LookVector
	for _, try in { { V(0, 0.5, 0), flat * 7 }, { V(0, -2.4, 0), flat * 7 }, { V(0, 0, 0), V(0, -8, 0) }, { flat * 5, V(0, -14, 0) } } do
		local hit = workspace:Raycast(root.Position + try[1], try[2], params)
		if hit then
			return hit
		end
	end
	return nil
end

---------------------------------------------------------------- HITTING
local chunks = 0
local function debris(at, color, count, power)
	for _ = 1, count do
		if chunks > 70 then
			return
		end
		chunks += 1
		local s = rng:NextNumber(0.4, 1.1)
		local p = New("Part", {
			Size = V(s, s, s), Color = color:Lerp(Color3.new(1, 1, 1), rng:NextNumber(0, 0.25)), Material = Enum.Material.SmoothPlastic,
			CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
			CFrame = CFrame.new(at + V(rng:NextNumber(-1.5, 1.5), rng:NextNumber(-1.5, 1.5), rng:NextNumber(-1.5, 1.5))) * CFrame.Angles(rng:NextNumber(0, 6), rng:NextNumber(0, 6), 0),
			AssemblyLinearVelocity = V(rng:NextNumber(-1, 1), rng:NextNumber(0.6, 1.6), rng:NextNumber(-1, 1)) * (power or 22),
			AssemblyAngularVelocity = V(rng:NextNumber(-20, 20), rng:NextNumber(-20, 20), 0),
			Parent = World.Folder,
		})
		Kit.Tween(p, 0.9, { Size = V(0.05, 0.05, 0.05) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(0.9, function()
			p:Destroy()
			chunks -= 1
		end)
	end
end
Dig.Chunks = debris

local function screenPoint(at)
	local p, on = camera:WorldToScreenPoint(at)
	local s, corner = Kit.Scale(), layer.AbsolutePosition
	return UDim2.fromOffset((p.X - corner.X) / s, (p.Y - corner.Y) / s), on
end
function Dig.FloatAt(at, text, color, size, hold)
	local pos, on = screenPoint(at)
	if on then
		Kit.Float(layer, text, pos, color, size, hold)
	end
end

-- the camera kicks in on a good hit, and pulls back while you're on fire
local kick, heat = 0, 0
function Dig.Kick(amount)
	kick = math.max(kick, amount)
end
local flash = New("Highlight", { FillColor = Color3.new(1, 1, 1), OutlineTransparency = 1, FillTransparency = 1, DepthMode = Enum.HighlightDepthMode.Occluded })
local fire
local function burning(on)
	local hand = player.Character and (player.Character:FindFirstChild("RightHand") or player.Character:FindFirstChild("Right Arm"))
	if on and hand and (not fire or fire.Parent ~= hand) then
		if fire then
			fire:Destroy()
		end
		fire = New("Fire", { Size = 5, Heat = 8, Color = Color3.fromRGB(255, 170, 40), SecondaryColor = Color3.fromRGB(255, 70, 40), Parent = hand })
		Sound.Play("Star", 1.1, 0.9)
		Kit.Float(layer, "ON FIRE!", UDim2.fromScale(0.5, 0.3), Kit.Orange, 80, 0.7)
	elseif not on and fire then
		fire:Destroy()
		fire = nil
	end
end
-- a ring that bursts out of the rock
local function wave(at, normal, color, size)
	local p = New("Part", { Shape = Enum.PartType.Cylinder, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Material = Enum.Material.Neon, Color = color, Transparency = 0.2, Size = V(0.3, 1, 1), CFrame = CFrame.lookAt(at, at + normal) * CFrame.Angles(0, math.pi / 2, 0), Parent = World.Folder })
	Kit.Tween(p, 0.28, { Size = V(0.3, size, size), Transparency = 1 })
	Debris:AddItem(p, 0.3)
end

function Dig.Shake(amount)
	shake = math.max(shake, amount)
end

local function strike(hit)
	local s = G.State
	local part = hit.Instance
	local now = os.clock()
	if part:GetAttribute("Lit") then
		return
	end
	aim(part, hit.Normal)
	if now - lastCrit > Config.ComboTime then
		Dig.Combo, Dig.Crits = 0, 0
	end
	-- fingers are bigger than mouse pointers
	local room = UserInputService.PreferredInput == Enum.PreferredInput.Touch and 1.9 or 1.45
	local mob = part:GetAttribute("Mob")
	local at = part.CFrame:PointToWorldSpace(spot)
	if part:GetAttribute("Boss") then
		room *= 2.2
	end
	local crit = holding == "Point" and (hit.Position - at).Magnitude < room
	G.Signal(mob and "Fight" or "Hit", mob or tonumber(part.Name), crit)

	local color = mob and not part:GetAttribute("Tree") and Kit.Red or part.Color
	local ore = Config.Ore[part:GetAttribute("Ore") or ""]
	World.Swing(player.Character, hit.Position)
	-- the block squashes and springs back
	if mob then
		G.Fire("MobHit", part, crit)
	else
		local full = Vector3.one * Config.Pit.Size
		part.Size = full * (crit and 0.86 or 0.94)
		Kit.Tween(part, 0.14, { Size = full }, Enum.EasingStyle.Back)
	end
	debris(hit.Position, color, crit and 4 or 2, 16)
	if crit then
		lastCrit = now
		Dig.Combo = math.min(Dig.Combo + 1, Config.ComboMax)
		if ore and ore.Squishy then
			Sound.Play("Squishy", 1 + Dig.Combo * 0.03, 1)
		end
		Sound.Click(math.min(Dig.Combo, 10), 1)
		Dig.Shake(0.2)
		Dig.Crits += 1
		local mega = Dig.Crits % Config.MegaEvery == 0
		Dig.Kick(mega and 9 or 2.5)
		Sound.Play("CreamyLow", 0.72, 0.6) -- a deep thump under the click
		wave(at, hit.Normal, mega and Kit.Orange or Kit.Yellow, mega and 20 or 5)
		flash.Adornee, flash.Parent, flash.FillTransparency = part, part, 0.35
		Kit.Tween(flash, 0.12, { FillTransparency = 1 })
		if mega and not mob then
			Sound.Play("Crash", 1.15, 0.8)
			Dig.Shake(0.7)
			debris(hit.Position, color, 16, 44)
			Dig.FloatAt(hit.Position + hit.Normal * 2, "MEGA HIT!", Kit.Orange, 84, 0.5)
		end
		Dig.FloatAt(at, Dig.Combo >= 3 and "x" .. Dig.Combo or "CRACK!", Dig.Combo >= 10 and Kit.Orange or Kit.Yellow, 38 + math.min(Dig.Combo, 12) * 2, 0.15)
		moveSpot(spot)
	else
		Sound.Play(ore and ore.Squishy and "SquishyLow" or "CreamyLow", 0.9 + math.random() * 0.16, 0.5)
		Dig.Shake(0.05)
	end
end

local fullAt = 0
local function step(dt)
	local root = rootPart()
	-- a little camera shake
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		shake = math.max(0, shake - dt * (shake > 0.5 and 2.4 or 0.9))
		humanoid.CameraOffset = shake > 0 and V(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1, 1)) * shake or V()
	end
	kick = math.max(0, kick - dt * 40)
	heat += ((Dig.Combo >= 10 and 1 or 0) - heat) * math.min(1, dt * 4)
	if G.Mode == "Play" then
		camera.FieldOfView = 70 - kick + heat * 5
	end
	burning(Dig.Combo >= 10)
	if target and (not target.Parent or target:GetAttribute("Lit") or not root or not near(target, root)) then
		aim(nil)
	end
	if not root or not G.State or G.MenuOpen or G.Mode ~= "Play" then
		aim(nil)
		return
	end
	local hit
	if holding == "Button" then
		hit = ahead(root)
	elseif holding == "Point" and finger then
		hit = look(fingerAt, root)
	elseif UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then
		hit = look(UserInputService:GetMouseLocation(), root, true)
	end
	if hit and not hit.Instance:GetAttribute("Lit") then
		aim(hit.Instance, hit.Normal)
	elseif holding or UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then
		aim(nil)
	end
	if target then
		local hp = target:GetAttribute("HP") / target:GetAttribute("Max")
		local need = target:GetAttribute("Need") or 1
		local hard = G.State.Tool < need
		outline.Color3 = hard and Kit.Red or Color3.new(1, 1, 1)
		local side = target.CFrame:PointToWorldSpace(face * target.Size / 2)
		local weak = target.CFrame:PointToWorldSpace(spot)
		local middle, seen = screenPoint(side)
		lock.Visible, lock.Position = hard and seen, middle
		if hard then
			lockLabel.Text = "Needs " .. Config.Tools[need].Name
		end
		bar.Visible, bar.Position = hp < 1 and seen and not target:GetAttribute("Boss"), middle - UDim2.fromOffset(0, 70)
		barFill.Size = UDim2.fromScale(math.max(0.06, hp), 1)
		barFill.BackgroundColor3 = Kit.Red:Lerp(Kit.Green, hp)
		local at, onScreen = screenPoint(weak)
		local away = math.max(2, (camera.CFrame.Position - weak).Magnitude)
		local stud = camera.ViewportSize.Y / (2 * math.tan(math.rad(camera.FieldOfView) / 2) * away) / Kit.Scale()
		local width = math.clamp(stud * (target:GetAttribute("Boss") and 5 or 2.4), 44, 170) * (1 + math.sin(os.clock() * 9) * 0.1)
		disc.Visible, disc.Position, disc.Size = onScreen and not hard, at, UDim2.fromOffset(width, width)
		disc.BackgroundColor3 = Dig.Combo >= 10 and Kit.Orange or Kit.Yellow
	end
	if Dig.Combo > 0 and os.clock() - lastCrit > Config.ComboTime then
		Dig.Combo, Dig.Crits = 0, 0
	end
	local tool = Config.Tools[G.State.Tool]
	if holding and hit and os.clock() - lastHit >= tool.Every then
		if (hit.Instance:GetAttribute("Tree") or not hit.Instance:GetAttribute("Mob")) and not hit.Instance:GetAttribute("Boom") and Config.Count(G.State.InBag) >= Config.Bags[G.State.Bag].Size then
			if os.clock() - fullAt > 1.2 then
				fullAt = os.clock()
				G.Fire("Full")
			end
			return
		end
		lastHit = os.clock()
		local need = hit.Instance:GetAttribute("Need") or 1
		if G.State.Tool < need then -- the tool bounces off
			if os.clock() - fullAt > 1.4 then
				fullAt = os.clock()
				Sound.Play("Wrong", 0.8, 0.7)
				World.Swing(player.Character, hit.Position)
				local ore = Config.Ore[hit.Instance:GetAttribute("Ore") or ""]
				G.Fire("Toast", "You need the " .. Config.Tools[need].Name .. " to mine " .. (ore and ore.Name or "this rock"), Kit.Red)
			end
			return
		end
		strike(hit)
	end
end

function Dig.Button(on)
	if on then
		holding = "Button"
	elseif holding == "Button" then
		holding = nil
	end
end

---------------------------------------------------------------- RESULTS FROM THE SERVER
local haul, haulN, haulAt = nil, 0, nil
local function broke(info)
	local ore = info.Ore and Config.Ore[info.Ore]
	if info.Boom then -- one line for the whole blast
		if not haul then
			haul, haulN, haulAt = 0, 0, info.At
			task.delay(0.12, function()
				local text = haulN > 0 and "BOOM! +" .. haulN or "BOOM!"
				Dig.FloatAt(haulAt, text, Kit.Orange, 70, 0.7)
				haul = nil
			end)
		end
		haulN += ore and 1 or 0
		return
	end
	if ore and not ore.Rock then
		debris(info.At, ore.Color, 14, 34)
		wave(info.At, V(0, 1, 0), ore.Color, 14)
		Dig.Kick(4)
		Sound.Play("Coin", 1 + ore.Index * 0.07 + math.min(Dig.Combo, 10) * 0.02, 0.8)
		Dig.Shake(0.3)
		Dig.FloatAt(info.At, "+1 " .. ore.Name, ore.Color:Lerp(Color3.new(1, 1, 1), 0.25), 46, 0.35)
		World.Fly(info.At, ore.Color)
	else
		debris(info.At, ore and ore.Color or Color3.fromRGB(150, 130, 120), 9, 28)
		Dig.Kick(2)
		Dig.Shake(0.14)
		if ore then
			Dig.FloatAt(info.At, "+1 " .. ore.Name, Kit.Cream, 30, 0.2)
			World.Fly(info.At, ore.Color)
		end
	end
	Sound.Play("Drop", 0.8 + math.random() * 0.2, 0.8)
end

local function boom(at)
	Sound.Play("Crash", 0.8 + math.random() * 0.2, 1)
	local root = rootPart()
	local away = root and (root.Position - at).Magnitude or 999
	if away < 90 then
		Dig.Shake(math.clamp(1.4 - away / 70, 0.2, 1.3))
	end
	local ball = New("Part", { Shape = Enum.PartType.Ball, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Material = Enum.Material.Neon, Color = Kit.Yellow, Size = V(3, 3, 3), Position = at, Parent = World.Folder })
	Kit.Tween(ball, 0.35, { Size = Vector3.one * 30, Transparency = 1, Color = Kit.Red })
	Debris:AddItem(ball, 0.4)
	debris(at, Config.Boom.Color, 22, 60)
	-- the blast throws you
	if root and away < (Config.Boom.Radius + 1.5) * Config.Pit.Size then
		local dir = root.Position - at
		dir = V(dir.X, 0, dir.Z).Magnitude > 0.5 and V(dir.X, 0, dir.Z).Unit or V(0, 0, 1)
		root.AssemblyLinearVelocity = dir * 34 + V(0, 74, 0)
	end
end

function Dig.Start()
	layer = Kit.Screen("DigText", 3)
	disc.Parent, bar.Parent, lock.Parent = layer, layer, layer
	UserInputService.InputBegan:Connect(function(input, used)
		if used or G.MenuOpen then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 or (input.UserInputType == Enum.UserInputType.Touch and not finger) then
			finger, fingerAt, fingerStart = input, input.Position, input.Position
			holding = "Point"
			lastHit = math.max(lastHit, os.clock() - 10)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if not finger then
			return
		end
		if input == finger or (finger.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement) then
			fingerAt = input.Position
			-- a finger that slides far is turning the camera, not digging
			if finger.UserInputType == Enum.UserInputType.Touch and (fingerAt - fingerStart).Magnitude > 70 and holding == "Point" then
				holding, finger = nil, nil
			end
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if finger and (input == finger or input.UserInputType == Enum.UserInputType.MouseButton1 and finger.UserInputType == Enum.UserInputType.MouseButton1) then
			finger = nil
			if holding == "Point" then
				holding = nil
			end
		end
	end)
	-- keyboard and gamepad can hold a button instead
	local context = New("InputContext", { Name = "DigContext" })
	local action = New("InputAction", { Name = "Dig", Type = Enum.InputActionType.Bool, Parent = context })
	for _, key in { Enum.KeyCode.F, Enum.KeyCode.ButtonR2, Enum.KeyCode.ButtonX } do
		New("InputBinding", { KeyCode = key, Parent = action })
	end
	context.Parent = ReplicatedStorage
	action.Pressed:Connect(function()
		Dig.Button(true)
	end)
	action.Released:Connect(function()
		Dig.Button(false)
	end)

	G.On("Broke", broke)
	G.On("Boom", boom)
	RunService.RenderStepped:Connect(step)
end

return Dig
