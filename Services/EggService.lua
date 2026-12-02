-- ServerScriptService > EggSteal > Services > EggService
-- Manages egg spawning, pickup, scoring, and cleanup.
-- Server-authoritative: all egg state lives here, never in client.

local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")

local GameFolder = script.Parent.Parent
local Core = GameFolder:WaitForChild("Core")
local Config = require(Core:WaitForChild("Config"))
local PlayerService = require(script.Parent:WaitForChild("PlayerService"))

local EggService = {}

local eggs = {}
local eggOwners = {}

local function Log(msg)
    print("[EGG_SERVICE] " .. tostring(msg))
end

local function PickEggType()
    local totalWeight = 0
    for tier in ipairs(Config.EggTiers) do
        totalWeight += Config.EggTiers[tier].Weight
    end
    local roll = math.random() * totalWeight
    local acc = 0
    for index, tier in ipairs(Config.EggTiers) do
        acc += tier.Weight
        if roll <= acc then
            return tier
        end
    end
    return Config.EggTiers[1]
end

local function CreateEgg(tier, position, biomeIndex)
    local part = Instance.new("Part")
    part.Name = "Egg_" .. tier.Name
    part.Shape = Enum.PartType.Ball
    part.Size = Vector3.new(tier.Size * 1.5, tier.Size * 2.2, tier.Size * 1.5)
    part.Color = tier.Color
    part.Material = tier.Material
    part.CanCollide = false
    part.CanTouch = true
    part.CanBeDropped = true
    part.Transparency = 0.25
    part.Position = position + Vector3.new(0, 2, 0)
    part.Parent = Workspace
    part:SetAttribute("EggType", tier.Name)
    part:SetAttribute("EggValue", tier.Value)
    part:SetAttribute("SpawnedAt", os.time())
    part:SetAttribute("BiomeIndex", biomeIndex)
    part:SetAttribute("InBase", false)

    if tier.Name ~= "Common" then
        local fire = Instance.new("Fire")
        fire.Name = "Glow"
        fire.Size = tier.Size * 3
        fire.Lifetime = 1.2
        fire.Rate = 20
        fire.Color = tier.Color
        fire.LightEmission = 0.4
        fire.Parent = part
    end

    local billboard = Instance.new("BillboardGui")
    billboard.Name = "EggLabel"
    billboard.Size = UDim2.fromScale(1.2, 0.4)
    billboard.StudsOffset = Vector3.new(0, tier.Size * 1.5, 0)
    billboard.AlwaysOnTop = true
    billboard.MaxDistance = 80
    billboard.Parent = part

    local label = Instance.new("TextLabel")
    label.Name = "Label"
    label.Size = UDim2.fromScale(1, 1)
    label.BackgroundTransparency = 1
    label.Font = Enum.Font.GothamBold
    label.Text = tier.Name .. " (" .. tier.Value .. ")"
    label.TextColor3 = Color3.fromRGB(230, 237, 243)
    label.TextStrokeTransparency = 0.4
    label.TextScaled = true
    label.TextSize = 18
    label.Parent = billboard

    eggs[part] = {
        part = part,
        tier = tier,
        owner = nil,
        inBase = false,
        biomeIndex = biomeIndex,
    }

    part.Touched:Connect(function(other)
        if not other.Parent or not eggs[part] then return end
        local character = other.Parent
        local root = character:FindFirstChild("HumanoidRootPart")
        if not root then return end
        local player = Players:GetPlayerFromCharacter(character)
        if not player then return end
        if not part.Parent then
            eggs[part] = nil
            return
        end
        EggService.HandleTouch(player, character, part)
    end)

    return part
end

local function SpawnEggAtBase()
    local biomeIndex = math.random(1, #Config.Game.BaseLocations)
    local basePos = Config.Game.BaseLocations[biomeIndex]
    local radius = math.random(20, 60)
    local angle = math.rad(math.random(0, 359))
    local offset = Vector3.new(
        math.cos(angle) * radius,
        0,
        math.sin(angle) * radius
    )
    local spawnPos = basePos + offset
    local tier = PickEggType()
    return CreateEgg(tier, spawnPos, biomeIndex)
end

function EggService.Initialize()
    Log("Initialized")
end

function EggService.StartSpawning()
    task.spawn(function()
        for _ = 1, Config.Game.MaxEggs do
            SpawnEggAtBase()
        end
        Log("Spawned initial " .. Config.Game.MaxEggs .. " eggs")
    end)

    task.spawn(function()
        while true do
            local activeEggs = 0
            for _ in pairs(eggs) do
                activeEggs += 1
            end
            if activeEggs < Config.Game.MaxEggs then
                SpawnEggAtBase()
            end
            task.wait(Config.Game.SpawnInterval)
        end
    end)
end

function EggService.ClearAll()
    for part, _ in pairs(eggs) do
        if part and part.Parent then
            part:Destroy()
        end
        eggs[part] = nil
        eggOwners[part] = nil
    end
    Log("Cleared all eggs")
end

function EggService.GetEggData(part)
    return eggs[part]
end

function EggService.HandleTouch(player, character, eggPart)
    local data = eggs[eggPart]
    if not data then return end

    if data.inBase then return end

    local eggOwner = data.owner

    if eggOwner and eggOwner ~= player.Name then
        local now = os.clock()
        local stealData = PlayerService.GetStealData(player)
        if stealData and (now - stealData.lastStealTime) < Config.Game.StealCooldown then
            return
        end

        local eggPos = eggPart.Position
        local playerPos = character.HumanoidRootPart.Position
        if (eggPos - playerPos).Magnitude <= Config.Game.StealRadius then
            local oldOwner = eggOwner
            data.owner = player.Name
            eggOwners[eggPart] = player.Name
            if stealData then
                stealData.lastStealTime = now
            end
            Log(player.Name .. " stole " .. data.tier.Name .. " from " .. oldOwner)

            local oldOwnerPlayer = Players:FindFirstChild(oldOwner)
            if oldOwnerPlayer then
                PlayerService.NotifyStolen(oldOwnerPlayer, data.tier.Name, player.Name)
            end
            PlayerService.NotifyStolen(player, data.tier.Name, oldOwner)
        end
        return
    end

    if not data.owner or data.owner == "" then
        local carryData = PlayerService.GetCarryData(player)
        if carryData and carryData.eggsCarried >= Config.Game.MaxCarry then
            return
        end

        data.owner = player.Name
        eggOwners[eggPart] = player.Name
        if carryData then
            carryData.eggsCarried += 1
            carryData.lastPickedEgg = data.tier.Name
        end
        Log(player.Name .. " picked up " .. data.tier.Name)
        PlayerService.NotifyPickedUp(player, data.tier.Name)
    end
end

function EggService.ScoreAtBase(player, character, basePart)
    local carryData = PlayerService.GetCarryData(player)
    if not carryData or carryData.eggsCarried <= 0 then return end

    local baseIndex = basePart:GetAttribute("BaseIndex")
    if not baseIndex then return end

    local eggType = carryData.lastPickedEgg or "Common"
    local tier = nil
    for _, t in ipairs(Config.EggTiers) do
        if t.Name == eggType then
            tier = t
            break
        end
    end
    if not tier then
        tier = Config.EggTiers[1]
    end

    for eggPart, data in pairs(eggs) do
        if data and data.owner == player.Name and not data.inBase then
            local eggPos = eggPart.Position
            local basePos = basePart.Position
            if (eggPos - basePos).Magnitude <= Config.Game.BaseScoreRadius then
                data.inBase = true
                data.owner = nil
                eggOwners[eggPart] = nil
                eggPart.Anchored = true
                eggPart.CanCollide = true
                eggPart.Transparency = 0.5

                carryData.eggsCarried -= 1
                if carryData.eggsCarried == 0 then
                    carryData.lastPickedEgg = nil
                end

                local scoreValue = tier.Value
                PlayerService.AddScore(player, scoreValue)
                Log(player.Name .. " scored " .. scoreValue .. " (" .. eggType .. " at base " .. baseIndex .. ")")
                PlayerService.NotifyScored(player, eggType, scoreValue, baseIndex)
                break
            end
        end
    end
end

return EggService
