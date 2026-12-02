-- Delta Executor - SINGLE LOAD
-- Load this in Delta mid-session. Fetches server + client modules and forces
-- immediate execution (does not wait for a rejoin or place reload).

local BASE = "https://raw.githubusercontent.com/ZeroXinvictus/roblox-egg-steal-full/main"

local serverSrc = game:HttpGet(BASE .. "/single_server.lua")
local clientSrc = game:HttpGet(BASE .. "/single_client.lua")

if not serverSrc or not clientSrc then
    print("[EGG] fetch failed, check connection")
    return
end

local function CompileAndRun(src, label, targetService)
    local chunk, err = loadstring(src, label)
    if not chunk then
        print("[EGG] " .. label .. " compile error: " .. tostring(err))
        return false
    end

    local holder = Instance.new("Script")
    holder.Name = label .. "Holder"
    holder.Source = src
    holder.Parent = targetService

    chunk()
    holder:Destroy()
    return true
end

local okServer = CompileAndRun(serverSrc, "EggStealServer", game:GetService("ServerScriptService"))

local Players = game:GetService("Players")
local localPlayer = Players.LocalPlayer
if localPlayer and localPlayer.Parent then
    local playerGui = localPlayer:WaitForChild("PlayerGui")
    local clientScript = Instance.new("LocalScript")
    clientScript.Name = "EggStealClientMain"
    clientScript.Source = clientSrc
    clientScript.Parent = playerGui

    print("[EGG] client HUD injected into " .. localPlayer.Name .. "'s PlayerGui")
end

if okServer then
    print("[EGG] server logic running. Game is live.")
else
    print("[EGG] server failed to start, check output above")
end
