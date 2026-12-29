-- THE WORKBENCH GAME: cut on the line, squeeze the right amount of glue, rub it until it shines.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Config)
local G = require(script.Parent.G)
local Sound = require(script.Parent.Sound)
local Kit = require(script.Parent.Kit)

local Crafter = {}
local New = Kit.New
local C = Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)
local player = Players.LocalPlayer
local rng = Random.new()
local root, screen, area, stage, title, hint, dots
local running = false
local down, presses, pointer = false, 0, nil

local function wait()
	return RunService.RenderStepped:Wait()
end
-- how good was that?
local function rate(score, at)
	local word, color = "OOPS!", Kit.Red
	if score >= 0.9 then
		word, color = "PERFECT!", Kit.Yellow
	elseif score >= 0.65 then
		word, color = "GREAT!", Kit.Green
	elseif score >= 0.35 then
		word, color = "OKAY", Kit.Orange
	end
	Kit.Float(root, word, at or UDim2.fromScale(0.5, 0.3), color, 78, 0.3)
	if score >= 0.65 then
		Kit.Burst(root, at or UDim2.fromScale(0.5, 0.3), color, 16, 240)
		Sound.Play("Star", 0.9 + score * 0.4, 0.8)
	else
		Sound.Play("Wrong", 0.9, 0.7)
	end
end
local function begin(n, name, how)
	stage:ClearAllChildren()
	title.Text, hint.Text = name, how
	Kit.Pop(title, 1.3)
	for i, d in dots do
		d.BackgroundColor3 = i < n and Kit.Green or i == n and Kit.Yellow or C(110, 100, 135)
	end
end
local function picture(id, size, position)
	local model = ReplicatedStorage:WaitForChild("Previews"):FindFirstChild("Gadget" .. id)
	local f = New("Frame", { Size = size, Position = position, AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Parent = stage })
	if model then
		Kit.Viewport(model:Clone(), { Parent = f }, Vector3.new(-0.5, 0.3, -1), 0.8)
	end
	return f
end

---------------------------------------------------------------- 1. CUT: tap when the saw is on the line
local function cut(color)
	begin(1, "CUT", "Tap when the saw is on the line!")
	local board = New("Frame", { Size = UDim2.fromOffset(860, 150), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = C(214, 156, 98), Parent = stage }, { Kit.Corner(16), Kit.Stroke(5, Kit.Ink, true) })
	for i = 1, 4 do
		New("Frame", { Size = UDim2.new(1, -40, 0, 4), Position = UDim2.new(0, 20, i / 5, 0), BackgroundColor3 = C(190, 130, 78), Parent = board })
	end
	local saw = New("Frame", { Size = UDim2.fromOffset(16, 230), Position = UDim2.fromScale(0, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = C(225, 232, 245), ZIndex = 5, Parent = board }, { Kit.Corner(6), Kit.Stroke(4, Kit.Ink, true) })
	New("Frame", { Size = UDim2.fromOffset(54, 54), Position = UDim2.new(0.5, 0, 0, -20), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = color, ZIndex = 6, Parent = saw }, { Kit.Corner(27), Kit.Stroke(4, Kit.Ink, true) })
	local total, last = 0, 0.5
	for k = 1, 3 do
		local mark = last
		while math.abs(mark - last) < 0.15 do
			mark = rng:NextNumber(0.18, 0.82)
		end
		last = mark
		local line = New("Frame", { Size = UDim2.new(0, 10, 1, 0), Position = UDim2.fromScale(mark, 0), AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = Kit.Red, ZIndex = 3, Parent = board })
		local speed = 0.62 + k * 0.2
		local t, seen, x = rng:NextNumber(0, 0.1), presses, 0
		while presses == seen and t < 6 do
			t += wait()
			local p = t * speed % 2
			x = p < 1 and p or 2 - p
			saw.Position = UDim2.fromScale(x, 0.5)
		end
		local score = presses == seen and 0 or 1 - math.clamp((math.abs(x - mark) - 0.006) / 0.1, 0, 1)
		total += score
		line:Destroy()
		New("Frame", { Size = UDim2.new(0, 8, 1, 0), Position = UDim2.fromScale(x, 0), AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = Kit.Ink, ZIndex = 2, Parent = board })
		Sound.Play("Slice", 0.8, 0.9)
		Kit.Pop(board, 0.94)
		rate(score)
		task.wait(0.45)
	end
	return total / 3
end

---------------------------------------------------------------- 2. GLUE: hold, and let go inside the green part
local function glue()
	begin(2, "GLUE", "Hold to squeeze. Let go in the green!")
	local tube = New("Frame", { Size = UDim2.fromOffset(150, 330), Position = UDim2.fromScale(0.5, 0.53), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = C(70, 60, 96), Parent = stage }, { Kit.Corner(24), Kit.Stroke(5, WHITE, true) })
	local total = 0
	for k = 1, 2 do
		local goal, wide = rng:NextNumber(0.6, 0.88), 0.085 - k * 0.015
		local band = New("Frame", { Size = UDim2.fromScale(1, wide * 2), Position = UDim2.fromScale(0, 1 - goal - wide), BackgroundColor3 = Kit.Green, ZIndex = 2, Parent = tube })
		local fill = New("Frame", { Size = UDim2.fromScale(1, 0), Position = UDim2.fromScale(0, 1), AnchorPoint = Vector2.new(0, 1), BackgroundColor3 = C(255, 246, 214), BackgroundTransparency = 0.15, ZIndex = 3, Parent = tube }, { Kit.Corner(20) })
		local t, seen, f, beat = 0, presses, 0, 0
		while presses == seen and t < 6 do
			t += wait()
		end
		while down and f < 1 and presses > seen do
			local dt = wait()
			f = math.min(1, f + (0.3 + f * 0.85) * (0.8 + k * 0.25) * dt)
			fill.Size = UDim2.fromScale(1, f)
			if f - beat > 0.09 then
				beat = f
				Sound.Play("SquishyLow", 0.7 + f * 0.7, 0.5)
			end
		end
		local score = 1 - math.clamp((math.abs(f - goal) - wide * 0.3) / 0.15, 0, 1)
		if f >= 1 then
			score = 0
			Kit.Burst(root, UDim2.fromScale(0.5, 0.35), C(255, 246, 214), 26, 300)
		end
		total += score
		rate(score)
		task.wait(0.5)
		band:Destroy()
		fill:Destroy()
	end
	return total / 2
end

---------------------------------------------------------------- 3. POLISH: rub every smudge off before the time runs out
local function polish(id)
	begin(3, "POLISH", "Rub off every smudge!")
	local pic = picture(id, UDim2.fromOffset(440, 380), UDim2.fromScale(0.5, 0.55))
	local bar = New("Frame", { Size = UDim2.fromOffset(440, 26), Position = UDim2.new(0.5, 0, 0, 176), AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = C(70, 60, 96), Parent = stage }, { Kit.Corner(13), Kit.Stroke(3, WHITE, true) })
	local left = New("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Kit.Yellow, Parent = bar }, { Kit.Corner(13) })
	local spots, COUNT, TIME = {}, 16, 3.8
	for i = 1, COUNT do
		local size = rng:NextInteger(58, 86)
		spots[i] = { HP = 1, Gui = New("Frame", { Size = UDim2.fromOffset(size, size), Position = UDim2.fromScale(((i - 1) % 4 + 0.5 + rng:NextNumber(-0.25, 0.25)) / 4, ((i - 1) // 4 + 0.5 + rng:NextNumber(-0.25, 0.25)) / 4), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = C(112, 84, 62), BackgroundTransparency = 0.1, ZIndex = 5, Parent = pic }, { Kit.Corner(size // 2) }) }
	end
	local t, idle, gone, was = 0, 0, 0, nil
	while t < TIME and idle < 6 and gone < COUNT do
		local dt = wait()
		if pointer and down then
			t += dt
			local moved = was and (pointer - was).Magnitude / Kit.Scale() or 0
			for _, s in spots do
				if s.HP > 0 then
					local middle = s.Gui.AbsolutePosition + s.Gui.AbsoluteSize / 2
					if (pointer - middle).Magnitude < s.Gui.AbsoluteSize.X * 0.75 then
						s.HP -= moved / 125
						s.Gui.BackgroundTransparency = 0.95 - 0.85 * math.max(0, s.HP)
						if s.HP <= 0 then
							gone += 1
							s.Gui:Destroy()
							Sound.Play("Squishy", 0.9 + gone * 0.05, 0.6)
						end
					end
				end
			end
			was = pointer
		else
			was = nil
			if t > 0 then
				t += dt -- the clock keeps going once you start
			else
				idle += dt
			end
		end
		left.Size = UDim2.fromScale(math.max(0.03, 1 - t / TIME), 1)
	end
	local score = gone / COUNT
	rate(score)
	task.wait(0.4)
	return score
end

---------------------------------------------------------------- THE RESULT
local function result(id, r)
	local g = Config.Gadget[id]
	begin(4, r.Q >= 95 and "MASTERPIECE!" or Config.Rank(r.Q) .. (r.Q >= 50 and " WORK!" or "..."), r.First and "First try bonus! From now on it's all up to you" or g.Name .. (r.N > 1 and "  x" .. r.N or ""))
	picture(id, UDim2.fromOffset(330, 330), UDim2.new(0.5, -230, 0.53, 0))
	local side = New("Frame", { Size = UDim2.fromOffset(430, 320), Position = UDim2.new(0.5, 190, 0.53, 0), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Kit.Cream, Parent = stage }, { Kit.Corner(24), Kit.Stroke(5, Kit.Ink, true) })
	local good = r.Q >= 50
	local score = Kit.Label({ Text = "1 / 100", Size = UDim2.new(1, -40, 0, 84), Position = UDim2.fromOffset(20, 12), TextColor3 = good and Kit.Green or Kit.Red, Stroke = 5, Parent = side })
	for i = 1, r.Q, 3 do
		score.Text = i .. " / 100"
		Sound.Play("Tick", 0.8 + i / 120, 0.5)
		task.wait(0.022)
	end
	score.Text = r.Q .. " / 100"
	Kit.Pop(score, 1.35)
	Sound.Play(good and "Fanfare" or "Wrong", 1, 0.9)
	if good then
		Kit.Burst(root, UDim2.fromScale(0.5, 0.4), r.Q >= 95 and Kit.Yellow or Kit.Green, r.Q >= 95 and 50 or 24, 480)
	end
	local added = r.Price - r.Cost
	local margin = math.floor(added / r.Price * 100 + 0.5)
	for i, line in {
		{ "Sells for", Config.Money(r.Price), Kit.Ink },
		{ "Cost of goods", "-" .. Config.Money(r.Cost), C(214, 60, 60) },
		{ added >= 0 and "Value added" or "Value lost", (added >= 0 and "+" or "") .. Config.Money(added), added >= 0 and C(40, 150, 62) or C(214, 60, 60) },
		{ "Gross margin", margin .. "%", added >= 0 and C(40, 150, 62) or C(214, 60, 60) },
	} do
		for k = 1, 2 do
			local l = Kit.Label({ Text = line[k], Size = UDim2.new(0.5, -28, 0, 38), Position = UDim2.new(k == 1 and 0 or 0.5, k == 1 and 24 or 4, 0, 98 + (i - 1) * 52), TextXAlignment = k == 1 and Enum.TextXAlignment.Left or Enum.TextXAlignment.Right, TextColor3 = k == 1 and Kit.Ink or line[3], Stroke = 0, Parent = side })
			Kit.Pop(l, 0.5)
		end
		Sound.Play("Drop", 0.8 + i * 0.1, 0.6)
		task.wait(0.16)
	end
	local go = false
	Kit.Button({ Name = "CraftOK", Text = "DONE", Color = Kit.Green, Size = UDim2.fromOffset(330, 84), Position = UDim2.new(0.5, 0, 1, -20), AnchorPoint = Vector2.new(0.5, 1), Radius = 24, TextPad = 26, ZIndex = 5, Parent = stage }).Click(function()
		go = true
	end)
	local since = os.clock()
	while not go and os.clock() - since < 25 do
		task.wait()
	end
end

function Crafter.Go(id)
	if running then
		return
	end
	running = true
	local r = G.Call("Craft", id)
	if not r then
		running = false
		Sound.Play("Wrong", 1, 0.8)
		return
	end
	G.SetMode("Craft")
	screen.Enabled = true
	local body = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if body then
		body.Anchored = true
	end
	local ok, err = pcall(function()
		down, pointer = false, nil
		local scores = { 0, 0, 0 }
		task.wait(0.25)
		scores[1] = cut(Config.Gadget[id].Color)
		scores[2] = glue()
		scores[3] = polish(id)
		local done = G.Call("CraftDone", scores)
		if done then
			result(id, done)
		end
	end)
	if not ok then
		warn(err)
	end
	screen.Enabled = false
	stage:ClearAllChildren()
	if body and body.Parent then
		body.Anchored = false
	end
	running = false
	if G.Mode == "Craft" then
		G.SetMode("Play")
	end
end

function Crafter.Start()
	root, screen = Kit.Screen("Craft", 25)
	screen.Enabled = false
	New("Frame", { Name = "Shade", Size = UDim2.new(1, 600, 1, 600), Position = UDim2.fromOffset(-300, -300), BackgroundColor3 = C(58, 44, 80), BackgroundTransparency = 0.03, Parent = root })
	area = New("TextButton", { Name = "Area", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.new(1, 600, 1, 600), Position = UDim2.fromOffset(-300, -300), Parent = root })
	title = Kit.Label({ Name = "Step", Text = "", Size = UDim2.fromOffset(800, 84), Position = UDim2.new(0.5, 0, 0, 14), AnchorPoint = Vector2.new(0.5, 0), Stroke = 6, Parent = root })
	hint = Kit.Label({ Name = "How", Text = "", Size = UDim2.fromOffset(800, 40), Position = UDim2.new(0.5, 0, 0, 100), AnchorPoint = Vector2.new(0.5, 0), TextColor3 = Kit.Yellow, Parent = root })
	dots = {}
	for i = 1, 3 do
		dots[i] = New("Frame", { Size = UDim2.fromOffset(20, 20), Position = UDim2.new(0.5, (i - 2) * 34 - 10, 0, 148), BackgroundColor3 = WHITE, Parent = root }, { Kit.Corner(10), Kit.Stroke(3, Kit.Ink, true) })
	end
	stage = New("Frame", { Name = "Stage", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 2, Parent = root })
	local PRESS = { [Enum.UserInputType.MouseButton1] = true, [Enum.UserInputType.Touch] = true }
	local KEYS = { [Enum.KeyCode.Space] = true, [Enum.KeyCode.ButtonA] = true }
	local function press(at)
		down = true
		presses += 1
		pointer = at
	end
	area.InputBegan:Connect(function(input)
		if PRESS[input.UserInputType] then
			press(Vector2.new(input.Position.X, input.Position.Y))
		end
	end)
	UserInputService.InputBegan:Connect(function(input)
		if running and KEYS[input.KeyCode] then
			press(pointer)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if running and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			pointer = Vector2.new(input.Position.X, input.Position.Y)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if PRESS[input.UserInputType] or KEYS[input.KeyCode] then
			down = false
		end
	end)
	G.On("Craft!", Crafter.Go)
end

return Crafter
