-- Starts everything on the player's device.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

local player = Players.LocalPlayer
local G = require(script.G)
local Sound = require(script.Sound)
local World = require(script.World)
local Dig = require(script.Dig)
local Hud = require(script.Hud)
local Menus = require(script.Menus)
local Show = require(script.Show)
local Vibe = require(script.Vibe)
local Fight = require(script.Fight)
local Life = require(script.Life)
local Coaster = require(script.Coaster)
local Driller = require(script.Driller)
local Bubble = require(script.Bubble)
local Crafter = require(script.Crafter)

pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.EmotesMenu, false)
	-- the player list sits right on top of the company value
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
end)
-- start with chat folded away so it doesn't cover the bag (the chat icon still opens it)
task.spawn(function()
	for _ = 1, 10 do
		if pcall(StarterGui.SetCore, StarterGui, "ChatActive", false) then
			break
		end
		task.wait(0.5)
	end
end)

ReplicatedStorage.Remotes.Push.OnClientEvent:Connect(function(kind, info)
	if kind == "State" then
		G.State = info
	elseif kind == "Market" then
		G.Market = info
	end
	G.Fire(kind, info)
end)

World.Start()
Dig.Start()
Hud.Start()
Menus.Start()
Show.Start()
Fight.Start()
Life.Start()
Coaster.Start()
Driller.Start()
Bubble.Start()
Crafter.Start()

while not G.State do
	task.wait()
end
local set = G.State.Settings
Sound.SetPack(set.Click)
Sound.PickSong("Regular", set.SongRegular)
Sound.PickSong("Dusk", set.SongDusk)
Vibe.Set(set.Vibe)
G.On("World", Vibe.World)
Sound.Music(set.Music)
