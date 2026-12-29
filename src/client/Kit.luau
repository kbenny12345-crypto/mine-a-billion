-- Building blocks for the game's chunky buttons, text and effects.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")

local Sound = require(script.Parent.Sound)

local Kit = {}
Kit.Font = Enum.Font.FredokaOne
local C = Color3.fromRGB
Kit.Ink = C(46, 38, 66)
Kit.Cream = C(255, 249, 236)
Kit.Green = C(92, 214, 92)
Kit.Red = C(255, 92, 92)
Kit.Blue = C(76, 170, 255)
Kit.Yellow = C(255, 208, 64)
Kit.Orange = C(255, 150, 50)
Kit.Purple = C(170, 110, 255)
Kit.Gray = C(168, 166, 184)

local gui = Players.LocalPlayer:WaitForChild("PlayerGui")

function Kit.New(class, props, children)
	local inst = Instance.new(class)
	if inst:IsA("GuiObject") then
		inst.BorderSizePixel = 0
	end
	local parent
	for k, v in props or {} do
		if k == "Parent" then
			parent = v
		else
			inst[k] = v
		end
	end
	for _, c in children or {} do
		c.Parent = inst
	end
	inst.Parent = parent
	return inst
end
local New = Kit.New

function Kit.Corner(r)
	return New("UICorner", { CornerRadius = typeof(r) == "UDim" and r or UDim.new(0, r or 14) })
end
function Kit.Stroke(thickness, color, border)
	return New("UIStroke", {
		Thickness = thickness or 3,
		Color = color or Kit.Ink,
		ApplyStrokeMode = border and Enum.ApplyStrokeMode.Border or Enum.ApplyStrokeMode.Contextual,
	})
end

-- A layer that scales with the screen. Design as if the screen were 720 tall.
local scales = {}
local function screenScale()
	local size = workspace.CurrentCamera.ViewportSize
	return math.clamp(math.min(size.Y / 720, size.X / 1180), 0.56, 1.5)
end
function Kit.Scale()
	return screenScale()
end
function Kit.Screen(name, order)
	local screen = New("ScreenGui", {
		Name = name,
		ResetOnSpawn = false,
		DisplayOrder = order or 1,
		ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = gui,
	})
	local root = New("Frame", { Name = "Root", BackgroundTransparency = 1, Parent = screen })
	local scale = New("UIScale", { Parent = root })
	local function update()
		local s = screenScale()
		scale.Scale = s
		root.Size = UDim2.fromScale(1 / s, 1 / s)
	end
	update()
	table.insert(scales, update)
	return root, screen
end
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
	for _, f in scales do
		f()
	end
end)
pcall(function()
	gui.ScreenOrientation = Enum.ScreenOrientation.LandscapeSensor
end)

function Kit.Label(props)
	local stroke = props.Stroke
	props.Stroke = nil
	local label = New("TextLabel", {
		BackgroundTransparency = 1,
		Font = Kit.Font,
		TextColor3 = Color3.new(1, 1, 1),
		TextScaled = true,
	})
	local parent = props.Parent
	props.Parent = nil
	for k, v in props do
		label[k] = v
	end
	if stroke ~= 0 then
		Kit.Stroke(stroke or 3).Parent = label
	end
	label.Parent = parent
	return label
end

function Kit.Tween(inst, time, goal, style, dir)
	local t = TweenService:Create(inst, TweenInfo.new(time, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), goal)
	t:Play()
	return t
end

-- Quick squash and stretch
function Kit.Pop(inst, amount)
	local s = inst:FindFirstChild("PopScale") or New("UIScale", { Name = "PopScale", Parent = inst })
	s.Scale = amount or 1.18
	Kit.Tween(s, 0.32, { Scale = 1 }, Enum.EasingStyle.Back)
end

-- Chunky 3D button. Returns a table: Button, Face, SetColor, Click(fn)
function Kit.Button(props)
	local color = props.Color or Kit.Green
	local depth = props.Depth or 8
	local radius = props.Radius or 18
	local b = New("TextButton", {
		Name = props.Name or "Button",
		Text = "",
		AutoButtonColor = false,
		Size = props.Size,
		Position = props.Position or UDim2.new(),
		AnchorPoint = props.AnchorPoint or Vector2.zero,
		LayoutOrder = props.LayoutOrder or 0,
		ZIndex = props.ZIndex or 1,
	}, { Kit.Corner(radius), Kit.Stroke(3, Kit.Ink, true) })
	local face = New("Frame", {
		Name = "Face",
		Size = UDim2.new(1, 0, 1, -depth),
		BackgroundColor3 = Color3.new(1, 1, 1),
		Parent = b,
	}, { Kit.Corner(radius) })
	local grad = New("UIGradient", { Rotation = 90, Parent = face })
	local self = { Button = b, Face = face, Enabled = true }
	function self.SetColor(c)
		self.Color = c
		b.BackgroundColor3 = c:Lerp(Color3.new(0, 0, 0), 0.35)
		grad.Color = ColorSequence.new(c:Lerp(Color3.new(1, 1, 1), 0.25), c)
	end
	self.SetColor(color)
	if props.Text then
		self.Label = Kit.Label({
			Text = props.Text,
			Size = UDim2.new(1, -20, 1, -(props.TextPad or 16)),
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Parent = face,
		})
	end
	local function down()
		Kit.Tween(face, 0.04, { Position = UDim2.fromOffset(0, depth - 1) })
	end
	local function up()
		Kit.Tween(face, 0.16, { Position = UDim2.new() }, Enum.EasingStyle.Back)
	end
	b.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			down()
		end
	end)
	b.InputEnded:Connect(up)
	self.Press = function()
		down()
		task.delay(0.06, up)
	end
	function self.Click(fn, silent)
		b.Activated:Connect(function()
			if not self.Enabled then
				return
			end
			if not silent then
				Sound.Click(0)
			end
			fn()
		end)
		return self
	end
	b.Parent = props.Parent
	return self
end

-- Shows a 3D model inside a button or card
function Kit.Viewport(model, props, direction, zoom)
	local v = New("ViewportFrame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Ambient = C(190, 190, 205),
		LightColor = C(255, 250, 240),
		LightDirection = Vector3.new(-1, -2, -1),
	})
	local parent = props.Parent
	props.Parent = nil
	for k, val in props do
		v[k] = val
	end
	local cam = New("Camera", { FieldOfView = 30, Parent = v })
	v.CurrentCamera = cam
	model.Parent = v
	local cf, size = model:GetBoundingBox()
	local dist = size.Magnitude * 0.5 / math.tan(math.rad(15)) * (zoom or 0.85)
	cam.CFrame = CFrame.lookAt(cf.Position + (direction or Vector3.new(0.3, 0.8, 1)).Unit * dist, cf.Position)
	v.Parent = parent
	return v, cam
end

-- Numbers that roll up instead of jumping
function Kit.Counter(label, format)
	local shown, target, conn = 0, 0, nil
	return function(value, instant)
		target = value
		if instant then
			shown = value
			label.Text = format(shown)
			return
		end
		if conn then
			return
		end
		local lastTick = 0
		conn = RunService.RenderStepped:Connect(function(dt)
			shown += (target - shown) * math.min(1, dt * 7)
			if math.abs(target - shown) < 0.6 then
				shown = target
				conn:Disconnect()
				conn = nil
			elseif target > shown and os.clock() - lastTick > 0.06 then
				lastTick = os.clock()
				Sound.Play("Tick", 1 + math.random() * 0.1, 0.5)
			end
			label.Text = format(shown)
		end)
	end
end

-- Burst of little shapes from a point on screen
function Kit.Burst(parent, position, color, count, reach)
	for _ = 1, count or 10 do
		local size = math.random(10, 22)
		local f = New("Frame", {
			Size = UDim2.fromOffset(size, size),
			Position = position,
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = color:Lerp(Color3.new(1, 1, 1), math.random() * 0.5),
			Rotation = math.random(0, 90),
			ZIndex = 50,
			Parent = parent,
		}, { Kit.Corner(math.random() < 0.5 and 3 or 20) })
		local a, r = math.random() * math.pi * 2, math.random(40, 100) / 100 * (reach or 130)
		Kit.Tween(f, 0.55, {
			Position = position + UDim2.fromOffset(math.cos(a) * r, math.sin(a) * r),
			Size = UDim2.fromOffset(0, 0),
			Rotation = f.Rotation + 200,
		}, Enum.EasingStyle.Quad)
		task.delay(0.56, f.Destroy, f)
	end
end

-- Text that pops in, floats up and fades
function Kit.Float(parent, text, position, color, size, hold)
	local l = Kit.Label({
		Text = text,
		Size = UDim2.fromOffset(620, size or 64),
		Position = position,
		AnchorPoint = Vector2.new(0.5, 0.5),
		TextColor3 = color or Color3.new(1, 1, 1),
		ZIndex = 60,
		Stroke = 4,
		Parent = parent,
	})
	Kit.Pop(l, 0.3)
	task.delay(hold or 0.55, function()
		if not l:IsDescendantOf(gui) then
			return -- the screen it was on has closed
		end
		Kit.Tween(l, 0.35, { Position = position - UDim2.fromOffset(0, 50), TextTransparency = 1 })
		Kit.Tween(l:FindFirstChildOfClass("UIStroke"), 0.35, { Transparency = 1 })
		task.wait(0.36)
		l:Destroy()
	end)
	return l
end

return Kit
