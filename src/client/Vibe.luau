-- The mood switch: REGULAR (sunny day) or DUSK (a gradient sunset). Each one has its own music.
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Kit = require(script.Parent.Kit)
local Sound = require(script.Parent.Sound)

local Vibe = { Name = "Regular" }
local New = Kit.New
local C = Color3.fromRGB
local key = ColorSequenceKeypoint.new

-- the sunset by how high you look, in degrees. It stays purple all the way over your head
local SKY = {
	{ -10, C(255, 158, 92) }, { 9, C(255, 142, 100) }, { 18, C(255, 122, 136) }, { 28, C(240, 108, 180) },
	{ 40, C(200, 96, 216) }, { 58, C(156, 84, 222) }, { 90, C(122, 72, 206) },
}
local function skyAt(degrees)
	for i = 2, #SKY do
		local a, b = SKY[i - 1], SKY[i]
		if degrees <= b[1] then
			return a[2]:Lerp(b[2], math.clamp((degrees - a[1]) / (b[1] - a[1]), 0, 1))
		end
	end
	return SKY[#SKY][2]
end
local DAY = {
	Clock = Lighting.ClockTime, Bright = Lighting.Brightness, Ambient = Lighting.Ambient, Outdoor = Lighting.OutdoorAmbient, Exposure = Lighting.ExposureCompensation,
}

Vibe.Day = {} -- another world can bring its own daylight: the same names as DAY
local MOON = { Clock = 0, Bright = 2, Ambient = C(92, 88, 122), Outdoor = C(140, 136, 178), Exposure = 0, Density = 0, Haze = 0 }
function Vibe.World(w) -- the Moon is always under the stars
	Vibe.Space = w == 2
	Vibe.Day = w == 2 and MOON or {}
	Vibe.Set(Vibe.Name)
end

local dome, conn
-- rings of panels that lean in until they meet overhead: { how far out, how high }.
-- The engine stops drawing screens about 1000 studs away
local RINGS = { { 860, -120 }, { 860, 260 }, { 640, 560 }, { 330, 770 }, { 0, 850 } }
local SIDES, DETAIL = 12, 0.6
local function buildDome()
	dome = New("Folder", { Name = "Sunset" })
	local parts = {}
	local r = Random.new(4)
	local sun = Lighting:GetSunDirection()
	local turn = math.atan2(sun.X, sun.Z) -- the painted sun sits where the light comes from
	for ring = 1, #RINGS - 1 do
		local low, high = RINGS[ring], RINGS[ring + 1]
		local slope = Vector3.new(0, high[2] - low[2], high[1] - low[1])
		local size = Vector3.new(2 * low[1] * math.tan(math.pi / SIDES) + 8, slope.Magnitude + 4, 1)
		local up = slope.Unit
		local middle = Vector3.new(0, (low[2] + high[2]) / 2, (low[1] + high[1]) / 2)
		local lean = CFrame.fromMatrix(middle, Vector3.xAxis, up, Vector3.xAxis:Cross(up))
		local keys = {}
		for k = 0, 8 do
			local t = 1 - k / 8 -- from the top of the panel down
			keys[k + 1] = key(k / 8, skyAt(math.deg(math.atan2(low[2] + (high[2] - low[2]) * t, low[1] + (high[1] - low[1]) * t))))
		end
		for i = 0, SIDES - 1 do
			local p = New("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Transparency = 1, Size = size })
			parts[p] = CFrame.Angles(0, turn + i / SIDES * math.pi * 2, 0) * lean
			local g = New("SurfaceGui", { Face = Enum.NormalId.Front, LightInfluence = 0, MaxDistance = 0, CanvasSize = Vector2.new(size.X, size.Y) * DETAIL, ClipsDescendants = true, Parent = p })
			New("UIGradient", { Rotation = 90, Color = ColorSequence.new(keys), Parent = New("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), Parent = g }) })
			if ring >= 3 then
				for _ = 1, 9 do
					local d = r:NextNumber(1.5, 3.4)
					New("Frame", { Size = UDim2.fromOffset(d, d), Position = UDim2.fromScale(r:NextNumber(0.3, 0.7), r:NextNumber()), BackgroundColor3 = C(255, 244, 250), BackgroundTransparency = r:NextNumber(0.1, 0.6), Parent = g }, { Kit.Corner(4) })
				end
			end
			if ring == 2 and i == 0 then
				for k, info in { { 250, 0.93 }, { 200, 0.88 }, { 150, 0.78 }, { 112, 0.5 }, { 84, 0 } } do
					New("Frame", { Size = UDim2.fromOffset(info[1], info[1]), Position = UDim2.fromScale(0.5, 0.6), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = k == 5 and C(255, 244, 190) or C(255, 216, 150), BackgroundTransparency = info[2], Parent = g }, { Kit.Corner(400) })
				end
			end
			-- long soft clouds catching the light
			for _ = 1, ring == 2 and 3 or ring == 3 and 1 or 0 do
				local w, x, y = r:NextNumber(70, 150), r:NextNumber(0.35, 0.65), r:NextNumber(0.12, 0.9)
				for k = 0, 2 do
					New("UIGradient", {
						Color = ColorSequence.new(C(255, 206, 226), C(236, 130, 210)), Rotation = 90,
						Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 0.8) }),
						Parent = New("Frame", { Size = UDim2.fromOffset(w * (1 - k * 0.24), 6), Position = UDim2.new(x + (k - 1) * 0.03, 0, y, -k * 4), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Color3.new(1, 1, 1), Parent = g }, { Kit.Corner(4) }),
					})
				end
			end
			p.Parent = dome
		end
	end
	dome.Parent = workspace
	return parts
end

local function tween(inst, goal)
	TweenService:Create(inst, TweenInfo.new(1.2, Enum.EasingStyle.Sine), goal):Play()
end

function Vibe.Set(name)
	name = name == "Dusk" and "Dusk" or "Regular"
	Vibe.Name = name
	local dusk = name == "Dusk" and not Vibe.Space
	local air = Lighting:FindFirstChildOfClass("Atmosphere")
	local grade = Lighting:FindFirstChildOfClass("ColorCorrectionEffect")
	if air and not DAY.Density then
		DAY.Density, DAY.Haze, DAY.AirColor, DAY.AirDecay = air.Density, air.Haze, air.Color, air.Decay
	end
	if grade and not DAY.Tint then
		DAY.Tint, DAY.Sat, DAY.Contrast = grade.TintColor, grade.Saturation, grade.Contrast
	end
	local day = setmetatable({}, { __index = function(_, k)
		local v = Vibe.Day[k]
		return v == nil and DAY[k] or v
	end })
	local clouds = workspace.Terrain:FindFirstChildOfClass("Clouds")
	if clouds then
		clouds.Enabled = not Vibe.Space
	end
	Lighting.ClockTime = dusk and 17.15 or day.Clock
	tween(Lighting, {
		Brightness = dusk and 2.1 or day.Bright,
		Ambient = dusk and C(128, 104, 150) or day.Ambient,
		OutdoorAmbient = dusk and C(150, 116, 164) or day.Outdoor,
		ExposureCompensation = dusk and 0.05 or day.Exposure,
	})
	if air then
		air.Density = dusk and 0 or day.Density
		air.Haze = dusk and 0 or day.Haze
		air.Color, air.Decay = day.AirColor, day.AirDecay
	end
	if grade then
		tween(grade, { TintColor = dusk and C(255, 234, 226) or day.Tint, Saturation = dusk and 0.12 or day.Sat, Contrast = dusk and 0.06 or day.Contrast })
	end
	if dusk and not dome then
		local parts = buildDome()
		local list, cfs = {}, {}
		for p in parts do
			table.insert(list, p)
		end
		conn = RunService.RenderStepped:Connect(function()
			local at = workspace.CurrentCamera.CFrame.Position
			for i, p in list do
				cfs[i] = parts[p] + at
			end
			workspace:BulkMoveTo(list, cfs, Enum.BulkMoveMode.FireCFrameChanged)
		end)
	elseif not dusk and dome then
		conn:Disconnect()
		dome:Destroy()
		dome, conn = nil, nil
	end
	Sound.Vibe(name)
end

return Vibe
