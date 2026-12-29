-- THE BIG DRILL: sit on it, steer with the normal controls, and watch the loan get paid back.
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

local Driller = {}
local New = Kit.New
local V = Vector3.new
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local blocks = workspace:WaitForChild("Blocks")
local stop -- ends the ride on this screen

-- everybody sees the bit spin
RunService.RenderStepped:Connect(function(dt)
	for _, p in Players:GetPlayers() do
		local m = p.Character and p.Character:FindFirstChild("Drill")
		for _, part in m and m:GetChildren() or {} do
			local w = part.Name == "Spin" and part:FindFirstChildOfClass("Weld")
			if w then
				w.C0 = CFrame.new(w.C0.Position) * CFrame.Angles(0, dt * 22, 0) * w.C0.Rotation
			end
		end
	end
end)

-- rock between the camera and the drill turns see-through
local hidden = {}
local params = OverlapParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.FilterDescendantsInstances = { blocks }
params.MaxParts = 400
local function veil(part, amount)
	part.LocalTransparencyModifier = amount
	for _, c in part:GetChildren() do
		if c:IsA("BasePart") then
			c.LocalTransparencyModifier = amount
		end
	end
end
local function cutaway(at)
	local now = {}
	if at then
		for _, part in workspace:GetPartBoundsInBox(CFrame.new(at + V(0, 15, 8)), V(30, 24, 32), params) do
			now[part] = true
			if not hidden[part] then
				veil(part, 1)
			end
		end
	end
	for part in hidden do
		if not now[part] and part.Parent then
			veil(part, 0)
		end
	end
	hidden = now
end

function Driller.Go()
	if stop then
		return
	end
	G.SetMode("Drill")
	local info = G.Call("Drill")
	local c = player.Character
	local root, humanoid = c and c:FindFirstChild("HumanoidRootPart"), c and c:FindFirstChildOfClass("Humanoid")
	if not info or not root then
		G.SetMode("Play")
		Sound.Play("Wrong", 1, 0.8)
		return
	end
	local top = Hud.Top()
	local ui = New("Frame", { Name = "DrillHud", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = top })
	local bar = New("Frame", { Size = UDim2.fromOffset(620, 74), Position = UDim2.new(0.5, 0, 0, 16), AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = Kit.Ink, Parent = ui }, { Kit.Corner(26), Kit.Stroke(4, Color3.new(1, 1, 1), true) })
	local fill = New("Frame", { Size = UDim2.fromScale(0.02, 1), BackgroundColor3 = Kit.Red, Parent = bar }, { Kit.Corner(26) })
	local label = Kit.Label({ Text = "PAY BACK " .. Config.Money(info.Goal), Size = UDim2.new(1, -40, 1, -20), Position = UDim2.fromOffset(20, 10), ZIndex = 2, Stroke = 4, Parent = bar })
	local clock = Kit.Label({ Text = "", Size = UDim2.fromOffset(140, 84), Position = UDim2.new(0.5, 0, 0, 98), AnchorPoint = Vector2.new(0.5, 0), Stroke = 5, Parent = ui })
	Kit.Float(top, "STEER INTO THE ORE!", UDim2.fromScale(0.5, 0.4), Kit.Yellow, 80, 1.2)
	Sound.Play("Horn", 1.1, 0.7)
	Sound.Loop("Engine", true, 1.6, 3)

	local start, cargo, paid, tick, beat = os.clock(), 0, false, 0, 0
	humanoid.PlatformStand = true
	local att = New("Attachment", { Parent = root })
	local turn = New("AlignOrientation", { Mode = Enum.OrientationAlignmentMode.OneAttachment, Attachment0 = att, RigidityEnabled = true, CFrame = CFrame.new(), Parent = root })
	camera.CameraType = Enum.CameraType.Scriptable
	local look
	local move = RunService.PreSimulation:Connect(function()
		if root.Parent then
			local m = humanoid.MoveDirection
			root.AssemblyLinearVelocity = V(m.X * Config.Drill.Speed, -info.Down, m.Z * Config.Drill.Speed)
		end
	end)
	local view = RunService.RenderStepped:Connect(function(dt)
		if G.Mode ~= "Drill" or not root.Parent then
			return
		end
		local at = root.Position
		local want = CFrame.lookAt(at + V(0, 25, 17), at + V(0, -5, -1))
		look = look and look:Lerp(want, 1 - math.exp(-dt * 10)) or want
		local s = 0.12
		camera.CFrame = look * CFrame.new((math.random() - 0.5) * s, (math.random() - 0.5) * s, 0)
		camera.FieldOfView = 74
		local left = math.max(0, info.Time - (os.clock() - start))
		clock.Text = tostring(math.ceil(left))
		clock.TextColor3 = left < 5 and Kit.Red or Color3.new(1, 1, 1)
		if math.ceil(left) ~= beat then
			beat = math.ceil(left)
			if left < 5 then
				Sound.Play("Tick", 1.4, 0.9)
				Kit.Pop(clock, 1.3)
			end
		end
		if os.clock() - tick > 0.1 then
			tick = os.clock()
			cutaway(at)
			Dig.Chunks(at + V(0, -8, 0), Config.RockAt(math.clamp(math.floor(-at.Y / Config.Pit.Size), 0, Config.Pit.Depth - 1), 1).Color, 3, 26)
		end
	end)
	Driller.Cargo = function(i)
		cargo = i.Cargo
		local share = cargo / info.Goal
		fill.Size = UDim2.fromScale(math.clamp(share, 0.02, 1), 1)
		local ore = Config.Ore[i.Ore]
		if not ore.Rock then
			Sound.Play("Coin", 0.9 + math.min(share, 1.4) * 0.7, 0.7)
			Dig.FloatAt(root.Position + V(math.random(-5, 5), 2, 0), "+" .. Config.Money(i.Got), ore.Color:Lerp(Color3.new(1, 1, 1), 0.25), 50, 0.25)
			World.Fly(root.Position + V(math.random(-7, 7), -4, math.random(-7, 7)), ore.Color)
		else
			Sound.Play("Drop", 0.8 + math.random() * 0.2, 0.6)
		end
		if share < 1 then
			label.Text = Config.Money(cargo) .. " / " .. Config.Money(info.Goal) .. " PAID BACK"
			fill.BackgroundColor3 = Kit.Red:Lerp(Kit.Orange, share)
		else
			label.Text = "PROFIT  +" .. Config.Money(cargo - info.Goal)
			fill.BackgroundColor3 = Kit.Green
			if not paid then -- break-even!
				paid = true
				Sound.Play("Fanfare", 1.1, 0.9)
				Kit.Pop(bar, 1.2)
				Kit.Float(top, "BREAK-EVEN! NOW IT'S ALL PROFIT!", UDim2.fromScale(0.5, 0.36), Kit.Green, 74, 1.2)
				Kit.Burst(top, UDim2.fromScale(0.5, 0.2), Kit.Green, 26, 420)
			end
		end
	end
	stop = function()
		stop = nil
		Driller.Cargo = nil
		move:Disconnect()
		view:Disconnect()
		turn:Destroy()
		att:Destroy()
		ui:Destroy()
		cutaway(nil)
		Sound.Loop("Engine", false)
		if humanoid.Parent then
			humanoid.PlatformStand = false
		end
		if root.Parent then
			root.AssemblyLinearVelocity = Vector3.zero
		end
		if G.Mode == "Drill" then
			if root.Parent then -- look ahead again, not straight down
				camera.CFrame = CFrame.lookAt(root.Position + V(0, 6, 15), root.Position + V(0, 2, 0))
			end
			camera.CameraType = Enum.CameraType.Custom
			camera.FieldOfView = 70
			G.SetMode("Play")
		end
	end
	-- never get stuck if the answer from the server is lost
	local mine = stop
	task.delay(info.Time + 5, function()
		if stop == mine then
			stop()
		end
	end)
end

local function done(r)
	if stop then
		stop()
	end
	local top = Hud.Top()
	if r.Net > 0 then
		Sound.Play("Cash")
		Sound.Play("Fanfare")
		Kit.Float(top, "LOAN PAID BACK!", UDim2.fromScale(0.5, 0.26), Kit.Yellow, 84, 2)
		Kit.Float(top, "+" .. Config.Money(r.Net) .. " PROFIT", UDim2.fromScale(0.5, 0.4), Kit.Green, 96, 2.4)
		Kit.Burst(top, UDim2.fromScale(0.5, 0.34), Kit.Green, 34, 460)
		task.wait(0.4)
		G.Fire("Sold", { Count = 40 })
	else
		Sound.Play("Wrong")
		Kit.Float(top, r.Net == 0 and "BREAK-EVEN!" or "YOU CAME UP SHORT!", UDim2.fromScale(0.5, 0.26), Kit.Orange, 80, 2)
		Kit.Float(top, r.Net == 0 and "You got your deposit back" or Config.Money(r.Net) .. " from your deposit", UDim2.fromScale(0.5, 0.4), Kit.Cream, 60, 2.4)
	end
end

function Driller.Start()
	G.On("Drill!", Driller.Go)
	G.On("Cargo", function(i)
		if Driller.Cargo then
			Driller.Cargo(i)
		end
	end)
	G.On("DrillDone", done)
end

return Driller
