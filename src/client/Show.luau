-- RING THE BELL: the big moment when a company goes public. Everybody on the server sees the party.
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

local Show = {}
local New = Kit.New
local V = Vector3.new
local player = Players.LocalPlayer
local rng = Random.new()
local camera = workspace.CurrentCamera
local map = workspace:WaitForChild("Map")
local bell = map:WaitForChild("Bell")
local pivot = bell:WaitForChild("Pivot")
local home = bell:GetPivot()
local gui, chart, headline, number
local STAGE = V(0, 6, -86)

---------------------------------------------------------------- THE BIG SCREEN
local function idle()
	chart:ClearAllChildren()
	headline.Text = "WHO RINGS THE BELL NEXT?"
	number.Text = "First stop: " .. Config.Money(Config.Target(0))
end
local function buildScreen()
	local board = map:WaitForChild("BellScreen")
	gui = New("SurfaceGui", { Name = "BellGui", Face = Enum.NormalId.Back, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 20, LightInfluence = 0, Adornee = board, ResetOnSpawn = false, Parent = player.PlayerGui })
	chart = New("Frame", { Size = UDim2.new(1, -40, 1, -30), Position = UDim2.fromOffset(20, 15), BackgroundTransparency = 1, Parent = gui })
	headline = Kit.Label({ Text = "", Size = UDim2.new(1, -60, 0, 100), Position = UDim2.fromOffset(30, 20), TextColor3 = Kit.Yellow, Stroke = 5, ZIndex = 3, Parent = gui })
	number = Kit.Label({ Text = "", Size = UDim2.new(1, -60, 0, 80), Position = UDim2.fromOffset(30, 126), TextColor3 = Color3.fromRGB(140, 255, 120), Stroke = 5, ZIndex = 3, Parent = gui })
	idle()
end
-- a stock chart that shoots up, one piece at a time
local function rocket(time)
	chart:ClearAllChildren()
	local w, h = chart.AbsoluteSize.X, chart.AbsoluteSize.Y
	if w < 10 then
		w, h = 1080, 450
	end
	local steps, last = 26, nil
	for i = 0, steps do
		local t = i / steps
		local p = Vector2.new(t * w, h - (t ^ 2.4 * 0.9 + rng:NextNumber(0, 0.07) + 0.02) * h)
		if last then
			local d = p - last
			New("Frame", { Size = UDim2.fromOffset(d.Magnitude + 8, 14), Position = UDim2.fromOffset((p.X + last.X) / 2, (p.Y + last.Y) / 2), AnchorPoint = Vector2.new(0.5, 0.5), Rotation = math.deg(math.atan2(d.Y, d.X)), BackgroundColor3 = Kit.Green, Parent = chart }, { Kit.Corner(7) })
		end
		last = p
		task.wait(time / steps)
	end
end

---------------------------------------------------------------- PARTY
local function bit(props)
	props.CanCollide, props.CanQuery, props.CanTouch, props.CastShadow, props.Anchored = false, false, false, false, true
	props.Parent = World.Folder
	return New("Part", props)
end
local CONFETTI = { Kit.Red, Kit.Blue, Kit.Yellow, Kit.Green, Kit.Purple, Kit.Orange }
local function rain(count, cash)
	local list = {}
	for i = 1, count do
		local bill = cash and i % 3 == 0
		list[i] = {
			Part = bit({ Size = bill and V(1.6, 0.08, 0.8) or V(0.7, 0.08, 0.5), Color = bill and Color3.fromRGB(110, 214, 110) or CONFETTI[i % #CONFETTI + 1], Material = Enum.Material.SmoothPlastic }),
			At = STAGE + V(rng:NextNumber(-26, 26), rng:NextNumber(20, 56), rng:NextNumber(-14, 22)),
			Fall = rng:NextNumber(6, 12), Spin = rng:NextNumber(2, 7), Phase = rng:NextNumber(0, 6),
		}
	end
	local start = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - start
		for _, c in list do
			c.Part.CFrame = CFrame.new(c.At + V(math.sin(t * 2 + c.Phase) * 1.4, -c.Fall * t, 0)) * CFrame.Angles(t * c.Spin, c.Phase, t * c.Spin * 0.7)
		end
		if t > 7.5 then
			conn:Disconnect()
			for _, c in list do
				c.Part:Destroy()
			end
		end
	end)
end
local function firework(at, color)
	for i = 1, 14 do
		local dir = rng:NextUnitVector()
		local p = bit({ Shape = Enum.PartType.Ball, Size = V(1.6, 1.6, 1.6), Color = color, Material = Enum.Material.Neon, Position = at })
		Kit.Tween(p, 1.1, { Position = at + dir * 17 - V(0, 5, 0), Size = V(0.1, 0.1, 0.1) })
		task.delay(1.1, p.Destroy, p)
	end
	Sound.Play("Drop", 0.6, 0.6)
end
local function swingBell(time)
	local start = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - start
		if t > time then
			conn:Disconnect()
			bell:PivotTo(home)
			return
		end
		local power = math.min(1, (time - t) / time * 1.6)
		bell:PivotTo(home * CFrame.Angles(0, 0, math.sin(t * 7) * 0.62 * power))
	end)
	task.spawn(function()
		for i = 1, math.floor(time / 0.9) do
			Sound.Play("Bell", 0.62, 1.4 - i * 0.12)
			task.wait(0.9)
		end
	end)
end

local function run(info)
	local mine = info.UserId == player.UserId
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local top = Hud.Top()
	local conn
	local start = os.clock()
	if mine then
		G.SetMode("Show")
		camera.CameraType = Enum.CameraType.Scriptable
		local kick = 0
		Show.Kick = function(k)
			kick = k
		end
		conn = RunService.RenderStepped:Connect(function(dt)
			local t = os.clock() - start
			kick = math.max(0, kick - dt * 1.5)
			-- low and close for the countdown, then the camera flies back for the party
			local k = math.clamp((t - 4.2) / 1.2, 0, 1)
			k = k * k * (3 - 2 * k)
			local near = V(math.sin(t * 0.5) * 2, 8.4, -68 + math.min(t, 4) * -1.6)
			local far = V(math.sin(t * 0.35) * 12, 17, -36 + t * 0.5)
			local shake = V(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), 0) * kick
			camera.CFrame = CFrame.lookAt(near:Lerp(far, k) + shake, V(0, 12, -86):Lerp(V(0, 27, -96), k) + shake)
			camera.FieldOfView = 64
		end)
	else
		Hud.Toast(info.Name .. " is ringing the bell! Look!", Kit.Orange)
	end
	headline.Text = info.Company:upper()
	number.Text = "is going public..."
	chart:ClearAllChildren()
	if mine then
		Kit.Float(top, "YOUR COMPANY IS GOING PUBLIC!", UDim2.fromScale(0.5, 0.16), Kit.Yellow, 66, 0.9)
	end
	task.wait(1.4)
	for n = 3, 1, -1 do
		if mine then
			Kit.Float(top, tostring(n), UDim2.fromScale(0.5, 0.36), Color3.new(1, 1, 1), 170, 0.5)
			Sound.Play("Tick", 0.6 + (3 - n) * 0.15, 1)
			Sound.Click((3 - n) * 3)
		end
		task.wait(0.9)
	end

	-- DING!
	local close = mine or (root and (root.Position - STAGE).Magnitude < 160)
	if close then
		swingBell(5.5)
	end
	if mine then
		Show.Kick(1.2)
		Sound.Play("Fanfare")
		Kit.Float(top, "DING DING DING!", UDim2.fromScale(0.5, 0.2), Kit.Yellow, 110, 1.1)
	end
	rain(mine and 190 or 90, true)
	task.spawn(rocket, 2.4)
	task.spawn(function()
		for i = 1, 9 do
			firework(STAGE + V(rng:NextNumber(-34, 34), rng:NextNumber(26, 42), rng:NextNumber(-20, -8)), CONFETTI[i % #CONFETTI + 1])
			task.wait(0.5)
		end
	end)
	-- the value counts up on the big screen
	local begin = os.clock()
	while os.clock() - begin < 2.4 do
		local t = (os.clock() - begin) / 2.4
		number.Text = Config.Money(info.Value * t ^ 2) .. " ▲"
		if mine and math.random() < 0.3 then
			Sound.Play("Tick", 0.8 + t, 0.4)
		end
		task.wait()
	end
	number.Text = "SOLD FOR " .. Config.Money(info.Value) .. "!"
	if mine then
		Sound.Play("Cash")
		Show.Kick(0.7)
		task.wait(0.5)
		Kit.Float(top, "EVERYTHING SELLS FOR " .. Config.PriceBoost(info.IPOs) .. "X NOW!", UDim2.fromScale(0.5, 0.18), Color3.fromRGB(140, 255, 120), 74, 2.2)
		Kit.Float(top, "Next company: " .. Config.StageName(info.IPOs), UDim2.fromScale(0.5, 0.3), Color3.new(1, 1, 1), 44, 2.2)
	end
	task.wait(math.max(0, 11.2 - (os.clock() - start)))
	if mine then
		conn:Disconnect()
		camera.CameraType = Enum.CameraType.Custom
		camera.FieldOfView = 70
		G.SetMode("Play")
	end
	task.wait(4)
	idle()
end

function Show.Start()
	buildScreen()
	G.On("Bell", run)
end

return Show
