-- Delta Executor - SINGLE LOAD
-- Load this in Delta. It fetches both server + client modules and injects them.
-- Server code runs in ServerScriptService, client code in StarterPlayerScripts.

local BASE = "https://raw.githubusercontent.com/ZeroXinvictus/roblox-egg-steal-full/main"

local serverSrc = game:HttpGet(BASE .. "/single_server.lua")
local clientSrc = game:HttpGet(BASE .. "/single_client.lua")

if not serverSrc or not clientSrc then
    print("[EGG] fetch failed, check connection")
    return
end

local serverFolder = Instance.new("Folder")
serverFolder.Name = "EggStealServer"
serverFolder.Parent = game:GetService("ServerScriptService")

local serverScript = Instance.new("Script")
serverScript.Name = "EggStealServerMain"
serverScript.Source = serverSrc
serverScript.Parent = serverFolder

local clientFolder = Instance.new("Folder")
clientFolder.Name = "EggStealClient"
clientFolder.Parent = game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts")

local clientScript = Instance.new("LocalScript")
clientScript.Name = "EggStealClientMain"
clientScript.Source = clientSrc
clientScript.Parent = clientFolder

print("[EGG] injected server + client scripts")
print("[EGG] game should start. If not, reload the place.")
