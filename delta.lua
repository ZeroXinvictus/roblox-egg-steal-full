-- Load in Delta:
--   loadstring(game:HttpGet("https://raw.githubusercontent.com/ZeroXinvictus/roblox-egg-steal-full/main/delta.lua", true))()

local BASE = "https://raw.githubusercontent.com/ZeroXinvictus/roblox-egg-steal-full/main"

local serverSrc = game:HttpGet(BASE .. "/single_server.lua", true)
local clientSrc = game:HttpGet(BASE .. "/single_client.lua", true)

if not serverSrc or not clientSrc then
    print("[EGG] fetch failed")
    return
end

local chunk, err = loadstring(serverSrc, "EggStealServer")
if not chunk then
    print("[EGG] server compile error: " .. tostring(err))
    return
end
chunk()

local Players = game:GetService("Players")
local localPlayer = Players.LocalPlayer
if localPlayer and localPlayer.Parent then
    local playerGui = localPlayer:WaitForChild("PlayerGui")
    local clientScript = Instance.new("LocalScript")
    clientScript.Name = "EggStealClientMain"
    clientScript.Source = clientSrc
    clientScript.Parent = playerGui
end

print("[EGG] server live, client HUD injected")
