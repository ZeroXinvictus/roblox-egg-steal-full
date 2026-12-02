-- ServerScriptService > EggSteal > Core > GameManager
-- Orchestrates the full game: round loop, spawning, scoring, end conditions.
-- All state is server-authoritative; client sends intent only.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameFolder = script.Parent
local Core = GameFolder:WaitForChild("Core")
local Services = GameFolder:WaitForChild("Services")

local Config = require(Core:WaitForChild("Config"))
local EggService = require(Services:WaitForChild("EggService"))
local BiomeService = require(Services:WaitForChild("BiomeService"))
local PlayerService = require(Services:WaitForChild("PlayerService"))
local BaseService = require(Services:WaitForChild("BaseService"))
local AntiCheat = require(Services:WaitForChild("AntiCheat"))

local ReplicatedNet = ReplicatedStorage:FindFirstChild("EggNet")
if not ReplicatedNet then
    ReplicatedNet = Instance.new("Folder")
    ReplicatedNet.Name = "EggNet"
    ReplicatedNet.Parent = ReplicatedStorage
end

local Events = Instance.new("Folder")
Events.Name = "Events"
Events.Parent = ReplicatedNet

local function EnsureRemote(name)
    local remote = Events:FindFirstChild(name)
    if not remote then
        remote = Instance.new("RemoteEvent")
        remote.Name = name
        remote.Parent = Events
    end
    return remote
end

local ScoreUpdateEvent = EnsureRemote("ScoreUpdate")
local StealResultEvent = EnsureRemote("StealResult")
local RoundEvent = EnsureRemote("RoundEvent")
local BaseNotifyEvent = EnsureRemote("BaseNotify")
local GameStatusEvent = EnsureRemote("GameStatus")
local HoneypotRemote = EnsureRemote(Config.AntiCheat.HoneypotRemoteNames[1])

local state = {
    active = false,
    round = 1,
    roundEndsAt = 0,
    scores = {},
    playerBase = {},
}

local function Log(tag, msg)
    print(("[EGG_STEAL] %s: %s"):format(tag, tostring(msg)))
end

local function AssignBase(player)
    local baseIndex = math.random(1, #Config.Game.BaseLocations)
    state.playerBase[player] = baseIndex
    BaseNotifyEvent:FireClient(player, "ASSIGNED_BASE", baseIndex)
end

local function OnPlayerAdded(player)
    Log("JOIN", player.Name)
    state.scores[player] = 0
    AssignBase(player)
    PlayerService.OnPlayerAdded(player)
end

local function OnPlayerRemoving(player)
    Log("LEAVE", player.Name)
    AntiCheat.CleanupPlayer(player)
    PlayerService.CleanupPlayer(player)
    state.scores[player] = nil
    state.playerBase[player] = nil
    BroadcastScoreUpdate()
end

local function BroadcastScoreUpdate()
    local table = {}
    for player, score in pairs(state.scores) do
        if player.Parent then
            table[player.Name] = {
                Score = score,
                EggsInBase = 0,
                BaseIndex = state.playerBase[player] or 0,
            }
        end
    end
    ScoreUpdateEvent:FireAllClients(table)
end

local currentRound = 1

local function EndRound()
    state.active = false
    RoundEvent:FireAllClients("ROUND_END", state.round)
    GameStatusEvent:FireAllClients("ROUND_END", state.round)
    Log("ROUND_END", "Round " .. state.round .. " ended")

    task.wait(5)

    local topScore, topPlayer = 0, nil
    for player, score in pairs(state.scores) do
        if player.Parent and score > topScore then
            topScore = score
            topPlayer = player
        end
    end
    if topPlayer then
        RoundEvent:FireAllClients("WINNER", topPlayer.Name, topScore)
    end

    currentRound = currentRound + 1
    state.round = currentRound
    state.roundEndsAt = os.clock() + Config.Game.RoundLength
    state.active = true

    for player in pairs(state.scores) do
        state.scores[player] = 0
    end

    EggService.ClearAll()
    BiomeService.ClearAll()
    BaseService.ClearAll()
    BaseService.SpawnBases()
    EggService.StartSpawning()
    BiomeService.SpawnBiomes()

    BroadcastScoreUpdate()
    RoundEvent:FireAllClients("ROUND_START", state.round)
    GameStatusEvent:FireAllClients("ROUND_START", state.round)
    Log("ROUND_START", "Round " .. state.round .. " started")
end

local function StartRoundLoop()
    state.roundEndsAt = os.clock() + Config.Game.RoundLength
    state.active = true
    currentRound = 1
    state.round = 1

    RoundEvent:FireAllClients("ROUND_START", state.round)
    GameStatusEvent:FireAllClients("ROUND_START", state.round)
    Log("ROUND_START", "Round 1 started")

    task.spawn(function()
        while true do
            if state.active then
                local timeLeft = state.roundEndsAt - os.clock()
                if timeLeft <= 0 then
                    EndRound()
                else
                    task.wait(1)
                end
            else
                task.wait(1)
            end
        end
    end)
end

local function Main()
    Log("INIT", "EggSteal GameManager starting")

    EggService.Initialize()
    BiomeService.Initialize()
    BaseService.Initialize()
    AntiCheat.Initialize()

    BaseService.SpawnBases()
    EggService.StartSpawning()
    BiomeService.SpawnBiomes()

    for _, player in ipairs(Players:GetPlayers()) do
        OnPlayerAdded(player)
    end
    Players.PlayerAdded:Connect(OnPlayerAdded)
    Players.PlayerRemoving:Connect(OnPlayerRemoving)

    StartRoundLoop()
end

Main()

HoneypotRemote.OnServerEvent:Connect(function(player)
    Log("HONEYPOT", "Exploiter detected: " .. player.Name)
    player:Kick("Unauthorized access detected.")
    task.wait(0.1)
    AntiCheat.FlagPlayer(player)
end)
