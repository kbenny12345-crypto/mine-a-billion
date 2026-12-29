-- Every sound in the game. Swap an Id here to change a sound everywhere.
local SoundService = game:GetService("SoundService")

local Sound = {}

-- Vol evens out recordings that are quiet or loud. From/To trims silence.
local defs = {
	-- button packs
	Creamy = { Id = 9113145639, Vol = 1.3, Speed = 0.58, Soft = true },
	CreamyLow = { Id = 6703174277, Vol = 1.5, Speed = 0.72, Soft = true },
	Squishy = { Id = 135374150434314, Vol = 2.4, Speed = 1, From = 0.2, To = 0.45 },
	SquishyLow = { Id = 90416226721742, Vol = 2.2, Speed = 0.95, From = 0.1, To = 0.5, Soft = true },
	Clicky = { Id = 9120094991, Vol = 2.6, Speed = 1.15 },
	Poppy = { Id = 109359226723492, Vol = 1.4, Speed = 1, From = 0.05, To = 0.6 },
	-- digging and actions
	Drop = { Id = 6703174577, Vol = 1.4, Speed = 0.9, From = 0.05, To = 0.4, Soft = true },
	Slice = { Id = 9120094991, Vol = 3, Speed = 1.7 },
	Bell = { Id = 135994245531128, Vol = 0.9, Speed = 1, From = 0.08, To = 1.3 },
	Wrong = { Id = 8828232582, Vol = 1.6, Speed = 0.55, Soft = true },
	Whoosh = { Id = 9126229255, Vol = 0.7, Speed = 1.3, From = 0.08, To = 0.6 },
	-- rewards
	Cash = { Id = 9113728049, Vol = 3, Speed = 1.15, From = 0.18, To = 1.2 },
	Coin = { Id = 135994245531128, Vol = 0.45, Speed = 1.7, From = 0.08, To = 0.8 },
	Tick = { Id = 9113885617, Vol = 6, Speed = 1 },
	Star = { Id = 123626946290219, Vol = 0.8, Speed = 1 },
	Upgrade = { Id = 135996502799215, Vol = 0.8, Speed = 1 },
	Goal = { Id = 79679432766240, Vol = 0.8, Speed = 1 },
	Fanfare = { Id = 72113358333237, Vol = 0.8, Speed = 1 },
	-- machines and big events
	Engine = { Id = 77366972374862, Vol = 0.22, Speed = 1, Loop = true, Soft = true },
	Horn = { Id = 9114402335, Vol = 3.4, Speed = 0.85 },
	Crash = { Id = 6703174577, Vol = 2.6, Speed = 0.45, From = 0.05, To = 0.5, Soft = true },
	Order = { Id = 125668431395078, Vol = 0.45, Speed = 1.2 },
	-- music
	Music = { Id = 1839850592, Vol = 0.26, Speed = 1, Loop = true },
}

Sound.Packs = {
	{ Id = "Creamy", Name = "Creamy", Layers = { "Creamy", "CreamyLow" } },
	{ Id = "Squishy", Name = "Squishy", Layers = { "Squishy", "SquishyLow" } },
	{ Id = "Clicky", Name = "Clicky", Layers = { "Clicky" } },
	{ Id = "Poppy", Name = "Bubbles", Layers = { "Poppy" } },
}
local pack = Sound.Packs[4] -- bubbles

local folder = Instance.new("Folder")
folder.Name = "GameAudio"
folder.Parent = SoundService
local output = Instance.new("AudioDeviceOutput")
output.Parent = folder
local function wire(from, to)
	local w = Instance.new("Wire")
	w.SourceInstance = from
	w.TargetInstance = to
	w.Parent = to
end
local fader = Instance.new("AudioFader")
fader.Volume = 1
fader.Parent = folder
wire(fader, output)
-- 'Soft' sounds pass through this to lose their sharp edge, which makes them feel creamy
local soft = Instance.new("AudioEqualizer")
soft.LowGain = 4
soft.MidGain = 0
soft.HighGain = -16
soft.Parent = folder
wire(soft, fader)

local voices = {}
for name, def in defs do
	voices[name] = { Next = 1 }
	for i = 1, def.Loop and 1 or 4 do
		local p = Instance.new("AudioPlayer")
		p.Name = name .. i
		p.Asset = "rbxassetid://" .. def.Id
		p.Looping = def.Loop or false
		p.Volume = def.Vol
		if def.From then
			p.PlaybackRegion = NumberRange.new(def.From, def.To)
		end
		p.Parent = folder
		wire(p, def.Soft and soft or fader)
		voices[name][i] = p
	end
end

function Sound.Play(name, pitch, volume)
	local def, v = defs[name], voices[name]
	local p = v[v.Next]
	v.Next = v.Next % #v + 1
	p:Stop()
	p.PlaybackSpeed = def.Speed * (pitch or 1)
	p.Volume = def.Vol * (volume or 1)
	p.TimePosition = def.From or 0
	p:Play()
end

-- The satisfying button press. step climbs a happy scale as you combo.
local scale = { 0, 2, 4, 7, 9, 12, 14, 16, 19, 21, 24 }
function Sound.Click(step, volume)
	local pitch = 2 ^ ((scale[math.clamp((step or 0) + 1, 1, #scale)]) / 24)
	pitch *= 1 + (math.random() - 0.5) * 0.05 -- tiny variation so it never sounds robotic
	for _, layer in pack.Layers do
		Sound.Play(layer, pitch, volume)
	end
end

function Sound.SetPack(id)
	for _, p in Sound.Packs do
		if p.Id == id then
			pack = p
		end
	end
end
function Sound.PackId()
	return pack.Id
end

function Sound.Loop(name, on, pitch, volume)
	local def, p = defs[name], voices[name][1]
	if on then
		p.PlaybackSpeed = def.Speed * (pitch or 1)
		p.Volume = def.Vol * (volume or 1)
		if not p.IsPlaying then
			p:Play()
		end
	elseif p.IsPlaying then
		p:Stop()
	end
end

function Sound.Music(on)
	Sound.Loop("Music", on)
end
-- SONGS: each vibe has its own list, and the player can skip to the next one in Settings
Sound.Songs = {
	Regular = {
		{ Id = 1839850592, Name = "Trumpet Swing" },
		{ Id = 1839176610, Name = "Funky Brass" },
		{ Id = 86576030090815, Name = "Boombap Trumpet" },
		{ Id = 1846380553, Name = "Funky Kid" },
	},
	Dusk = {
		{ Id = 9038505848, Name = "Paris by Night" },
		{ Id = 119161735268703, Name = "Midnight Trumpet" },
		{ Id = 9038506583, Name = "Diamond Heist" },
	},
}
local vibe, picks = "Regular", { Regular = 1, Dusk = 1 }
local function loadSong()
	local list = Sound.Songs[vibe]
	local song = list[picks[vibe] ] or list[1]
	local p = voices.Music[1]
	local asset = "rbxassetid://" .. song.Id
	if p.Asset ~= asset then
		local was = p.IsPlaying
		p:Stop()
		p.Asset = asset
		p.TimePosition = 0
		if was then
			p:Play()
		end
	end
end
function Sound.Vibe(name)
	vibe = name
	loadSong()
end
function Sound.PickSong(name, index)
	picks[name] = Sound.Songs[name][index] and index or 1
	if name == vibe then
		loadSong()
	end
end
function Sound.Song()
	return Sound.Songs[vibe][picks[vibe] ].Name, picks[vibe]
end
function Sound.NextSong()
	Sound.PickSong(vibe, picks[vibe] % #Sound.Songs[vibe] + 1)
	return picks[vibe]
end

return Sound
