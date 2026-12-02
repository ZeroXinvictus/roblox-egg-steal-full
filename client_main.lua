-- Roblox Egg Steal - Client Entry Point
-- Paste into: StarterPlayerScripts > LocalScript > "EggStealClient"
-- Loads the client UI module from GitHub.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BASE = "https://raw.githubusercontent.com/ZeroXinvictus/roblox-egg-steal-full/main"

local function Fetch(url)
    return game:HttpGet(url)
end

local src = Fetch(BASE .. "/Client/EggStealClient.lua")
if not src then
    print("[EGG_STEAL] Failed to fetch client module")
    return
end

local chunk, err = loadstring(src, "EggStealClient")
if not chunk then
    print("[EGG_STEAL] Failed to compile client module: " .. tostring(err))
    return
end
chunk()
