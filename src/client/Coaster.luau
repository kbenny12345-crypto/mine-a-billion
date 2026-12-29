-- RIDE THE MARKET: draws the price chart in the sky, and rides it when you load your ore into the cart.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Config)
local Ride = require(ReplicatedStorage.Ride)
local G = require(script.Parent.G)
local Sound = require(script.Parent.Sound)
local Kit = require(script.Parent.Kit)
local World = require(script.Parent.World)
local Hud = require(script.Parent.Hud)
local Dig = require(script.Parent.Dig)

local Coaster = {}
local New = Kit.New
local V = Vector3.new
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local UP, DOWN = Color3.fromRGB(60, 230, 110), Color3.fromRGB(255, 80, 96)
local GOLD = Color3.fromRGB(255, 208, 64)
local folder

---------------------------------------------------------------- THE CHART IN THE SKY
local function solid(props)
	props.Anchored, props.CanCollide, props.CanQuery, props.CanTouch, props.CastShadow = true, false, false, false, false
	return New("Part", props)
end
local function draw(seed)
	if folder then
		folder:Destroy()
	end
	folder = New("Folder", { Name = "Chart" })
	local track = Ride.Build(seed)
	local step = 3
	for i = 0, Ride.N - step, step do
		local a, b = track.P[i], track.P[i + step]
		local up = b.Y >= a.Y
		local color = up and UP or DOWN
		local look = CFrame.lookAt((a + b) / 2, b)
		local long = (b - a).Magnitude + 0.4
		solid({ Size = V(3.4, 0.7, long), CFrame = look * CFrame.new(0, -4.6, 0), Color = color, Material = Enum.Material.Neon, Parent = folder })
		if i % 12 == 0 then -- candles, like on a real price chart
			local h = 5 + track.H[i] * 16
			solid({ Size = V(1.6, h, 1.6), Position = a - V(0, 5.4 + h / 2, 0), Color = color, Material = Enum.Material.SmoothPlastic, Transparency = 0.25, Parent = folder })
			solid({ Size = V(0.4, h + 6, 0.4), Position = a - V(0, 5.4 + h / 2, 0), Color = color, Material = Enum.Material.SmoothPlastic, Parent = folder })
		end
	end
	-- a price tag on every top
	for k = 1, Ride.Turns - 1, 2 do
		local p = track.P[math.floor(k / Ride.Turns * Ride.N + 0.5)]
		local best = k == track.Top
		local tag = solid({ Transparency = 1, Size = V(1, 1, 1), Position = p + V(0, best and 1 or 6, 0), Parent = folder })
		local g = New("BillboardGui", { Size = best and UDim2.fromScale(10, 3.8) or UDim2.fromScale(9, 3.4), LightInfluence = 0, MaxDistance = 400, Parent = tag })
		Kit.Label({ Text = Ride.Percent(Ride.Mult(track.Turn[k])), Size = UDim2.fromScale(1, best and 0.6 or 1), TextColor3 = best and GOLD or Ride.Mult(track.Turn[k]) < 1 and Color3.fromRGB(255, 130, 140) or Color3.new(1, 1, 1), Stroke = 4, Parent = g })
		if best then
			Kit.Label({ Text = "THE TOP!", Size = UDim2.fromScale(1, 0.38), Position = UDim2.fromScale(0, 0.62), Stroke = 4, Parent = g })
			for i = 0, 11 do -- a golden ring to fly through
				local a = i / 12 * math.pi * 2
				local at = math.floor(k / Ride.Turns * Ride.N + 0.5)
				local face = CFrame.lookAt(p, track.P[math.min(Ride.N, at + 3)])
				solid({ Size = V(3.2, 0.9, 0.9), CFrame = face * CFrame.Angles(0, 0, a) * CFrame.new(0, 6, 0), Color = GOLD, Material = Enum.Material.Neon, Parent = folder })
			end
		end
	end
	folder.Parent = G.Mode ~= "Show" and workspace or nil
	return track
end

---------------------------------------------------------------- MONEY RAIN
local bills = 0
function Coaster.Rain(at, count, spread)
	for _ = 1, count do
		if bills > 90 then
			return
		end
		bills += 1
		local coin = math.random() < 0.35
		local p = New("Part", {
			Size = coin and V(0.3, 1.3, 1.3) or V(1.9, 0.1, 1), Shape = coin and Enum.PartType.Cylinder or Enum.PartType.Block, Color = coin and GOLD or Color3.fromRGB(110, 220, 110),
			Material = coin and Enum.Material.Foil or Enum.Material.SmoothPlastic, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
			CFrame = CFrame.new(at) * CFrame.Angles(math.random() * 6, math.random() * 6, 0),
			AssemblyLinearVelocity = V((math.random() - 0.5) * spread, 20 + math.random() * 36, (math.random() - 0.5) * spread),
			AssemblyAngularVelocity = V(math.random() * 16 - 8, math.random() * 16 - 8, math.random() * 16 - 8),
			Parent = World.Folder,
		})
		-- paper falls slowly
		New("VectorForce", { ApplyAtCenterOfMass = true, RelativeTo = Enum.ActuatorRelativeTo.World, Force = V(0, p.AssemblyMass * workspace.Gravity * (coin and 0.6 or 0.8), 0), Attachment0 = New("Attachment", { Parent = p }), Parent = p })
		task.delay(3 + math.random() * 1.5, function()
			p:Destroy()
			bills -= 1
		end)
	end
end

local function jumped(info)
	Coaster.Rain(info.At, info.Perfect and 60 or 24 + math.floor((info.Mult - 1) * 60), 60)
	if info.UserId ~= player.UserId then
		Sound.Play("Cash", 1.1, 0.4)
		Hud.Toast(info.Name .. (info.Perfect and " sold at THE TOP for " or " jumped and sold for ") .. Config.Money(info.Money) .. "!", info.Perfect and Kit.Yellow or Kit.Green)
	end
end

---------------------------------------------------------------- THE RIDE
local function parts()
	local c = player.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	return h and h.Health > 0 and c:FindFirstChild("HumanoidRootPart") or nil, h
end

-- the golden parachute: float down to the shops
local function float(dir)
	local root, humanoid = parts()
	if not root then
		return
	end
	humanoid.PlatformStand = false
	humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
	root.AssemblyAngularVelocity = Vector3.zero
	root.AssemblyLinearVelocity = V(dir.X * 20, 72, dir.Z * 20)
	local start = os.clock()
	local goal = Config.Lift.Position + V(math.random(-8, 8), 0, 2)
	local conn
	conn = RunService.PreSimulation:Connect(function()
		local v = root.AssemblyLinearVelocity
		local t = os.clock() - start
		local down = humanoid.FloorMaterial ~= Enum.Material.Air and t > 1
		if not root.Parent or down or t > 9 then
			conn:Disconnect()
			G.Call("ChuteOff")
			return
		end
		if v.Y < 4 then
			local left = math.max(0.4, (root.Position.Y - 4) / 24)
			local flat = (goal - root.Position) * V(1, 0, 1) / left
			flat = flat.Magnitude > 60 and flat.Unit * 60 or flat
			root.AssemblyLinearVelocity = V(flat.X, math.max(v.Y, -24), flat.Z)
		end
	end)
end

function Coaster.Go()
	local worth = 0
	local s = G.State
	for id, o in Config.Ore do
		worth += ((s.InBag[id] or 0) + (s.InVault[id] or 0)) * o.Price * G.Market[id].M * Config.SellBoost(s)
	end
	G.SetMode("Ride")
	local seed = G.Call("Ride")
	local root, humanoid = parts()
	if not seed or not root then
		G.SetMode("Play")
		Sound.Play("Wrong", 1, 0.8)
		return
	end
	if workspace:GetAttribute("RideSeed") ~= seed then
		draw(seed)
	end
	local track = Ride.Build(seed)
	local start = os.clock()
	local top = Hud.Top()
	local ui = New("Frame", { Name = "Ride", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = top })
	local price = Kit.Label({ Text = "", Size = UDim2.fromOffset(620, 92), Position = UDim2.new(0.5, 0, 0, 16), AnchorPoint = Vector2.new(0.5, 0), Stroke = 5, Parent = ui })
	local button = Kit.Button({ Name = "Jump", Text = "JUMP!", Color = Kit.Yellow, Size = UDim2.fromOffset(300, 120), Position = UDim2.new(1, -34, 1, -40), AnchorPoint = Vector2.new(1, 1), Radius = 34, TextPad = 40, Parent = ui })

	if s.Rides == 0 then
		Kit.Label({ Text = "PRACTICE RIDE: you can't lose this time!", Size = UDim2.fromOffset(560, 40), Position = UDim2.new(0.5, 0, 0, 112), AnchorPoint = Vector2.new(0.5, 0), TextColor3 = Kit.Yellow, Stroke = 4, Parent = ui })
	end
	humanoid.PlatformStand = true
	Sound.Play("Horn", 1, 0.6)
	Sound.Play("Whoosh")
	camera.CameraType = Enum.CameraType.Scriptable
	local done = false
	local look, fov, tick = nil, 80, 0
	local move, view, input
	local function stop()
		done = true
		move:Disconnect()
		view:Disconnect()
		input:Disconnect()
		ui:Destroy()
		if humanoid.Parent then
			humanoid.PlatformStand = false
		end
		if G.Mode == "Ride" then -- (somebody may have rung the bell)
			camera.CameraType = Enum.CameraType.Custom
			camera.FieldOfView = 70
			G.SetMode("Play")
		end
	end
	local function leave(jump)
		if done then
			return
		end
		local t = os.clock() - start
		local _, dir, h = Ride.At(track, t)
		stop()
		if jump then
			Sound.Play("Whoosh", 1.2, 1)
			Dig.Shake(0.5)
			float(dir)
		else
			local r2 = parts()
			if r2 then
				player.Character:PivotTo(Config.Lift)
				r2.AssemblyLinearVelocity = Vector3.zero
			end
		end
		local r = G.Call("RideEnd", jump and t or nil)
		if not r then
			return
		end
		local lost = r.Mult < 1
		Sound.Play(lost and "Crash" or "Cash")
		if r.Perfect then
			Sound.Play("Fanfare", 1.05, 1)
			Kit.Float(top, "SOLD AT THE TOP!", UDim2.fromScale(0.5, 0.24), Kit.Yellow, 96, 1.6)
			Kit.Burst(top, UDim2.fromScale(0.5, 0.3), Kit.Yellow, 34, 460)
		elseif r.Practice and h < Ride.Even then
			Kit.Float(top, "TOO LOW! Next time that costs you", UDim2.fromScale(0.5, 0.24), Kit.Orange, 64, 2)
		else
			Kit.Float(top, lost and (jump and "YOU SOLD LOW!" or "MARKET CRASH!") or "GOOD TIMING!", UDim2.fromScale(0.5, 0.24), lost and Kit.Red or Kit.Green, 80, 1.4)
		end
		if lost then
			Dig.Shake(1)
			Kit.Float(top, Config.Money(r.Money - r.Money / r.Mult) .. " below normal", UDim2.fromScale(0.5, 0.52), Kit.Red, 48, 2)
		end
		Kit.Float(top, "+" .. Config.Money(r.Money), UDim2.fromScale(0.5, 0.38), lost and Kit.Cream or Kit.Green, 90, 1.8)
	end

	move = RunService.PreSimulation:Connect(function()
		local r = parts()
		if not r then
			stop()
			task.spawn(G.Call, "RideEnd")
			return
		end
		local t = os.clock() - start
		if t >= track.Total then
			leave(false)
			return
		end
		local at, dir = Ride.At(track, t)
		player.Character:PivotTo(CFrame.lookAt(at, at + dir))
		r.AssemblyLinearVelocity, r.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
	end)
	view = RunService.RenderStepped:Connect(function(dt)
		if G.Mode ~= "Ride" then -- the bell is ringing: sell here
			leave(true)
			return
		end
		local t = os.clock() - start
		local at, dir, h = Ride.At(track, t)
		local ahead = Ride.At(track, t + 1.1)
		local flat = (dir * V(1, 0, 1)).Unit
		local behind = Ride.At(track, t - 0.45) -- follow along the track, so it never blocks the view
		local want = CFrame.lookAt(behind - flat * 6 + V(0, math.max(8, at.Y - behind.Y + 5), 0), at:Lerp(ahead, 0.5) + V(0, 1, 0))
		look = look and look:Lerp(want, 1 - math.exp(-dt * 9)) or want
		camera.CFrame = look
		fov += ((dir.Y < -0.15 and 96 or 78) - fov) * math.min(1, dt * 4) -- drops feel fast
		camera.FieldOfView = fov
		local mult = Ride.Mult(h)
		local color = mult >= 1 and UP or DOWN -- green = better than the normal price
		if h >= Ride.Perfect then
			color = GOLD
		end
		price.Text, price.TextColor3 = Config.Money(worth * mult) .. "   " .. Ride.Percent(mult), color
		button.Button.Rotation = h >= Ride.Perfect and math.sin(os.clock() * 40) * 3 or 0
		if os.clock() - tick > 0.11 then -- the pitch climbs with the price
			tick = os.clock()
			Sound.Play("Tick", 0.7 + h * 1.3, 0.7)
		end
	end)
	-- tap anywhere, or press space
	input = UserInputService.InputBegan:Connect(function(i)
		if os.clock() - start < 0.7 then
			return -- the tap that started the ride
		end
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 or i.KeyCode == Enum.KeyCode.Space or i.KeyCode == Enum.KeyCode.ButtonA then
			leave(true)
		end
	end)
end

function Coaster.Start()
	local function redraw()
		local seed = workspace:GetAttribute("RideSeed")
		if seed then
			draw(seed)
		end
	end
	workspace:GetAttributeChangedSignal("RideSeed"):Connect(redraw)
	redraw()
	G.On("Jump", jumped)
	G.On("Sold", function(r)
		local root = parts()
		if root then
			Dig.Kick(6)
			Dig.Shake(0.25)
			Coaster.Rain(root.Position + V(0, 3, 0), math.clamp(10 + r.Count, 12, 50), 46)
		end
	end)
	G.On("Ride!", Coaster.Go)
	G.On("Mode", function() -- the bell show needs a clear sky
		if folder then
			folder.Parent = G.Mode ~= "Show" and workspace or nil
		end
	end)
end

return Coaster
