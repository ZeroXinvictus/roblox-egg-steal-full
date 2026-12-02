-- ServerScriptService > EggSteal > Services > AntiCheat
-- Server-authoritative exploit detection.
-- Never trusts client position/speed. Detects speed hack, teleport, noclip.
-- Honeypot remote for exploit detection.

local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameFolder = script.Parent.Parent
local Core = GameFolder:WaitForChild("Core")
local Config = require(Core:WaitForChild("Config"))

local AntiCheat = {}

local playerViolations = {}
local playerLastPos = {}
local playerLastTime = {}
local flaggedPlayers = {}

local function Log(msg)
    print("[ANTI_CHEAT] " .. tostring(msg))
end

local function FlagPlayer(player, reason)
    flaggedPlayers[player] = (flaggedPlayers[player] or 0) + 1
    Log("Flagged " .. player.Name .. " for " .. reason)
    if flaggedPlayers[player] >= 3 then
        Log("Kicking " .. player.Name .. " after " .. flaggedPlayers[player] .. " flags")
        player:Kick("Unauthorized behavior detected.")
    end
end

local function CheckMovement(player)
    local character = player.Character
    if not character then return end
    local root = character:FindFirstChild("HumanoidRootPart")
    if not root then return end

    local lastPos = playerLastPos[player]
    local lastTime = playerLastTime[player]

    if not lastPos or not lastTime then
        playerLastPos[player] = root.Position
        playerLastTime[player] = os.clock()
        return
    end

    local deltaTime = os.clock() - lastTime
    if deltaTime <= 0 then
        playerLastPos[player] = root.Position
        playerLastTime[player] = os.clock()
        return
    end

    local distance = (root.Position - lastPos).Magnitude
    local speed = distance / deltaTime
    local maxAllowed = Config.AntiCheat.MaxWalkSpeed * Config.AntiCheat.MovementTolerance

    if speed > maxAllowed then
        local violations = playerViolations[player] or 0
        violations += 1
        playerViolations[player] = violations
        Log(player.Name .. " speed violation: " .. speed .. " (max " .. maxAllowed .. ")")

        if violations >= Config.AntiCheat.ViolationThreshold then
            FlagPlayer(player, "speed_hack")
            playerViolations[player] = 0
        end

        root.CFrame = lastPos.CFrame
        Log("Rubber-banded " .. player.Name .. " to last valid position")
    else
        local violations = playerViolations[player] or 0
        if violations > 0 then
            playerViolations[player] = math.max(0, violations - Config.AntiCheat.ViolationDecayRate)
        end
    end

    playerLastPos[player] = root.Position
    playerLastTime[player] = os.clock()
end

local function CheckNoclip(player)
    local character = player.Character
    if not character then return end
    local root = character:FindFirstChild("HumanoidRootPart")
    if not root then return end

    local lastTime = playerLastTime[player]
    if not lastTime then return end

    local deltaTime = os.clock() - lastTime
    if deltaTime < 3 then return end

    local rayOrigin = root.Position
    local rayDirection = Vector3.new(0, -10, 0)
    local raycastParams = RaycastParams.new()
    raycastParams.FilterType = Enum.RaycastFilterType.Exclude
    raycastParams.FilterDescendantsInstances = {character}

    local result = Workspace:Raycast(rayOrigin, rayDirection, raycastParams)
    if not result then
        Log(player.Name .. " noclip candidate: no floor detected")
        local violations = playerViolations[player] or 0
        playerViolations[player] = violations + 1
        if playerViolations[player] >= Config.AntiCheat.ViolationThreshold then
            FlagPlayer(player, "noclip")
            playerViolations[player] = 0
        end
    end
end

local function StartMonitoringLoop()
    task.spawn(function()
        while true do
            for _, player in ipairs(Players:GetPlayers()) do
                CheckMovement(player)
            end
            task.wait(0.5)
            for _, player in ipairs(Players:GetPlayers()) do
                CheckNoclip(player)
            end
            task.wait(1)
        end
    end)
end

local function ConnectHoneypot()
    local net = ReplicatedStorage:FindFirstChild("EggNet")
    if not net then return end
    local events = net:FindFirstChild("Events")
    if not events then return end

    for _, name in ipairs(Config.AntiCheat.HoneypotRemoteNames) do
        local remote = events:FindFirstChild(name)
        if remote and remote:IsA("RemoteEvent") then
            remote.OnServerEvent:Connect(function(player)
                Log("HONEYPOT TRIGGERED: " .. player.Name .. " accessed " .. name)
                FlagPlayer(player, "honeypot_" .. name)
                player:Kick("Unauthorized access detected.")
            end)
        end
    end
end

function AntiCheat.Initialize()
    Log("Initialized")
    StartMonitoringLoop()
    ConnectHoneypot()
end

function AntiCheat.FlagPlayer(player)
    FlagPlayer(player, "manual_flag")
end

function AntiCheat.CleanupPlayer(player)
    playerViolations[player] = nil
    playerLastPos[player] = nil
    playerLastTime[player] = nil
    flaggedPlayers[player] = nil
    Log(player.Name .. " cleaned up")
end

return AntiCheat
