-- ServerScriptService > EggSteal > Services > PlayerService
-- Manages per-player state: carry, score, base assignment, notifications.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameFolder = script.Parent.Parent
local Core = GameFolder:WaitForChild("Core")
local Config = require(Core:WaitForChild("Config"))

local PlayerService = {}

local playerState = {}

local function Log(msg)
    print("[PLAYER_SERVICE] " .. tostring(msg))
end

local function GetOrCreateState(player)
    if not playerState[player] then
        playerState[player] = {
            score = 0,
            eggsCarried = 0,
            lastPickedEgg = nil,
            lastStealTime = 0,
            baseIndex = nil,
            eggsInBase = 0,
            alive = true,
        }
    end
    return playerState[player]
end

function PlayerService.GetCarryData(player)
    return GetOrCreateState(player)
end

function PlayerService.GetStealData(player)
    return GetOrCreateState(player)
end

function PlayerService.AddScore(player, value)
    local state = GetOrCreateState(player)
    state.score += value
    Log(player.Name .. " score +" .. value .. " (total " .. state.score .. ")")

    local net = ReplicatedStorage:FindFirstChild("EggNet")
    if not net then return end
    local events = net:FindFirstChild("Events")
    if not events then return end
    local remote = events:FindFirstChild("ScoreUpdate")
    if not remote then return end
    remote:FireAllClients({ [player.Name] = {
        Score = state.score,
        EggsInBase = state.eggsInBase,
        BaseIndex = state.baseIndex,
    } })
end

function PlayerService.NotifyPickedUp(player, eggType)
    local net = ReplicatedStorage:FindFirstChild("EggNet")
    if not net then return end
    local events = net:FindFirstChild("Events")
    if not events then return end
    local remote = events:FindFirstChild("StealResult")
    if not remote then return end
    remote:FireClient(player, "PICKED_EGG", eggType, nil)
end

function PlayerService.NotifyStolen(player, eggType, playerName)
    local net = ReplicatedStorage:FindFirstChild("EggNet")
    if not net then return end
    local events = net:FindFirstChild("Events")
    if not events then return end
    local remote = events:FindFirstChild("StealResult")
    if not remote then return end
    remote:FireClient(player, "LOST_EGG", eggType, playerName)
end

function PlayerService.NotifyScored(player, eggType, value, baseIndex)
    local net = ReplicatedStorage:FindFirstChild("EggNet")
    if not net then return end
    local events = net:FindFirstChild("Events")
    if not events then return end
    local remote = events:FindFirstChild("BaseNotify")
    if not remote then return end
    remote:FireClient(player, "SCORED", eggType, value, baseIndex)
end

function PlayerService.OnPlayerAdded(player)
    GetOrCreateState(player)
    Log(player.Name .. " added")
end

function PlayerService.CleanupPlayer(player)
    if playerState[player] then
        playerState[player] = nil
    end
    Log(player.Name .. " cleaned up")
end

return PlayerService
