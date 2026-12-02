-- Roblox Egg Steal - Single Server Script
-- Paste into: ServerScriptService > Script > "EggSteal"
-- Self-contained: all game logic in one file.

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local function Log(tag, msg)
    print(("[EGG_STEAL] %s: %s"):format(tag, tostring(msg)))
end

-- CONFIG
local Config = {
    EggTiers = {
        {Name = "Common",    Value = 5,     Weight = 40, Color = Color3.fromRGB(180, 180, 180), Material = Enum.Material.SmoothPlastic, Size = 1.0},
        {Name = "Uncommon",  Value = 15,    Weight = 25, Color = Color3.fromRGB(80, 200, 80),  Material = Enum.Material.SmoothPlastic, Size = 1.2},
        {Name = "Rare",      Value = 50,    Weight = 15, Color = Color3.fromRGB(60, 120, 255),  Material = Enum.Material.Neon,        Size = 1.5},
        {Name = "Epic",      Value = 150,   Weight = 8,  Color = Color3.fromRGB(180, 60, 255),  Material = Enum.Material.Neon,        Size = 1.8},
        {Name = "Legendary", Value = 500,   Weight = 4,  Color = Color3.fromRGB(255, 180, 0),   Material = Enum.Material.Neon,        Size = 2.0},
        {Name = "Mythic",    Value = 1500,  Weight = 2,  Color = Color3.fromRGB(255, 60, 60),   Material = Enum.Material.Neon,        Size = 2.4},
        {Name = "Cosmic",    Value = 5000,  Weight = 1,  Color = Color3.fromRGB(0, 200, 255),   Material = Enum.Material.Neon,        Size = 2.8},
        {Name = "Eternal",   Value = 20000, Weight = 0.5,Color = Color3.fromRGB(255, 255, 255), Material = Enum.Material.Neon,        Size = 3.2},
        {Name = "Divine",    Value = 100000,Weight = 0.1,Color = Color3.fromRGB(255, 220, 120), Material = Enum.Material.Neon,        Size = 3.5},
    },
    Biomes = {
        {Name = "Forest", MinSpeed = 0,   EggCount = 5, GuardianType = "Dodo",    Color = Color3.fromRGB(80, 160, 60),  Location = Vector3.new(-60, 2, 0)},
        {Name = "Desert", MinSpeed = 1,   EggCount = 5, GuardianType = "Scorpion",Color = Color3.fromRGB(200, 180, 100), Location = Vector3.new(60, 2, 0)},
        {Name = "Snowy",  MinSpeed = 50,  EggCount = 4, GuardianType = "Yeti",    Color = Color3.fromRGB(200, 220, 255), Location = Vector3.new(0, 2, -80)},
        {Name = "Swamp",  MinSpeed = 100, EggCount = 4, GuardianType = "Crocodile",Color = Color3.fromRGB(80, 120, 80),  Location = Vector3.new(0, 2, 80)},
        {Name = "Hell",   MinSpeed = 500, EggCount = 3, GuardianType = "Imp",     Color = Color3.fromRGB(180, 60, 20),   Location = Vector3.new(-80, 2, -60)},
    },
    Guardians = {
        ["Dodo"]      = {Damage = 5,  AttackRate = 1.0, Speed = 8,  Range = 10},
        ["Scorpion"]  = {Damage = 10, AttackRate = 0.8, Speed = 10, Range = 12},
        ["Yeti"]      = {Damage = 15, AttackRate = 0.6, Speed = 12, Range = 14},
        ["Crocodile"] = {Damage = 20, AttackRate = 0.5, Speed = 14, Range = 16},
        ["Imp"]       = {Damage = 30, AttackRate = 0.4, Speed = 16, Range = 18},
    },
    Game = {
        MaxEggs = 12,
        SpawnInterval = 4,
        StealCooldown = 5,
        StealRadius = 15,
        BaseScoreRadius = 20,
        MaxCarry = 1,
        RoundLength = 600,
        BaseLocations = {
            Vector3.new(-40, 2, -40),
            Vector3.new(40, 2, -40),
            Vector3.new(-40, 2, 40),
            Vector3.new(40, 2, 40),
        },
        BaseColors = {
            Color3.fromRGB(200, 60, 60),
            Color3.fromRGB(60, 120, 255),
            Color3.fromRGB(255, 200, 0),
            Color3.fromRGB(60, 200, 100),
        },
    },
    AntiCheat = {
        MaxWalkSpeed = 24,
        MaxJumpPower = 72,
        MovementCheckInterval = 0.5,
        MovementTolerance = 1.4,
        ViolationDecayRate = 0.1,
        ViolationThreshold = 10,
        HoneypotRemoteNames = {"AdminGiveCoins", "DebugSpawnEgg", "SetWalkSpeed"},
    },
}

-- NETWORK SETUP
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

-- STATE
local state = {
    active = false,
    round = 1,
    roundEndsAt = 0,
    scores = {},
    playerBase = {},
}

local currentRound = 1

local playerState = {}
local eggs = {}
local eggOwners = {}
local biomes = {}
local bases = {}
local playerViolations = {}
local playerLastPos = {}
local playerLastTime = {}
local flaggedPlayers = {}

-- UTILITY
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

local function NotifyPickedUp(player, eggType)
    StealResultEvent:FireClient(player, "PICKED_EGG", eggType, nil)
end

local function NotifyStolen(player, eggType, playerName)
    StealResultEvent:FireClient(player, "LOST_EGG", eggType, playerName)
end

local function NotifyScored(player, eggType, value, baseIndex)
    BaseNotifyEvent:FireClient(player, "SCORED", eggType, value, baseIndex)
end

local function AddScore(player, value)
    local stateRef = GetOrCreateState(player)
    stateRef.score += value
    state.scores[player] = (state.scores[player] or 0) + value
    BroadcastScoreUpdate()
end

local function FlagPlayer(player, reason)
    flaggedPlayers[player] = (flaggedPlayers[player] or 0) + 1
    Log("FLAG", player.Name .. " for " .. reason)
    if flaggedPlayers[player] >= 3 then
        Log("KICK", player.Name .. " after " .. flaggedPlayers[player] .. " flags")
        player:Kick("Unauthorized behavior detected.")
    end
end

-- EGG FUNCTIONS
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
        HandleTouch(player, character, part)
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

local function ClearAllEggs()
    for part, _ in pairs(eggs) do
        if part and part.Parent then
            part:Destroy()
        end
        eggs[part] = nil
        eggOwners[part] = nil
    end
    Log("CLEAR", "All eggs cleared")
end

local function HandleTouch(player, character, eggPart)
    local data = eggs[eggPart]
    if not data then return end
    if data.inBase then return end

    local eggOwner = data.owner

    if eggOwner and eggOwner ~= player.Name then
        local now = os.clock()
        local stealData = GetOrCreateState(player)
        if (now - stealData.lastStealTime) < Config.Game.StealCooldown then
            return
        end

        local eggPos = eggPart.Position
        local playerPos = character.HumanoidRootPart.Position
        if (eggPos - playerPos).Magnitude <= Config.Game.StealRadius then
            local oldOwner = eggOwner
            data.owner = player.Name
            eggOwners[eggPart] = player.Name
            stealData.lastStealTime = now
            Log("STEAL", player.Name .. " stole " .. data.tier.Name .. " from " .. oldOwner)

            local oldOwnerPlayer = Players:FindFirstChild(oldOwner)
            if oldOwnerPlayer then
                NotifyStolen(oldOwnerPlayer, data.tier.Name, player.Name)
            end
            NotifyStolen(player, data.tier.Name, oldOwner)
        end
        return
    end

    if not data.owner or data.owner == "" then
        local carryData = GetOrCreateState(player)
        if carryData.eggsCarried >= Config.Game.MaxCarry then
            return
        end

        data.owner = player.Name
        eggOwners[eggPart] = player.Name
        carryData.eggsCarried += 1
        carryData.lastPickedEgg = data.tier.Name
        Log("PICKUP", player.Name .. " picked up " .. data.tier.Name)
        NotifyPickedUp(player, data.tier.Name)
    end
end

local function ScoreAtBase(player, character, basePart)
    local carryData = GetOrCreateState(player)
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
                AddScore(player, scoreValue)
                Log("SCORE", player.Name .. " +" .. scoreValue .. " (" .. eggType .. " at base " .. baseIndex .. ")")
                NotifyScored(player, eggType, scoreValue, baseIndex)
                break
            end
        end
    end
end

-- BASE FUNCTIONS
local function CreateBase(index)
    local location = Config.Game.BaseLocations[index]
    local color = Config.Game.BaseColors[index]

    local platform = Instance.new("Part")
    platform.Name = "Base_" .. index
    platform.Size = Vector3.new(24, 1, 24)
    platform.Color = color
    platform.Material = Enum.Material.Neon
    platform.Position = location
    platform.Anchored = true
    platform.CanCollide = true
    platform.Transparency = 0.15
    platform.Parent = Workspace
    platform:SetAttribute("BaseIndex", index)
    platform:SetAttribute("IsBase", true)

    local labelBillboard = Instance.new("BillboardGui")
    labelBillboard.Name = "BaseLabel"
    labelBillboard.Size = UDim2.fromScale(3, 0.8)
    labelBillboard.StudsOffset = Vector3.new(0, 6, 0)
    labelBillboard.AlwaysOnTop = true
    labelBillboard.MaxDistance = 150
    labelBillboard.Parent = platform

    local labelFrame = Instance.new("Frame")
    labelFrame.Name = "LabelFrame"
    labelFrame.Size = UDim2.fromScale(1, 1)
    labelFrame.BackgroundColor3 = Color3.fromRGB(15, 15, 25)
    labelFrame.BackgroundTransparency = 0.2
    labelFrame.BorderSizePixel = 0
    labelFrame.Parent = labelBillboard

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0.15, 0)
    corner.Parent = labelFrame

    local stroke = Instance.new("UIStroke")
    stroke.Color = color
    stroke.Thickness = 2
    stroke.Parent = labelFrame

    local padding = Instance.new("UIPadding")
    padding.PaddingTop = UDim.new(0, 12)
    padding.PaddingBottom = UDim.new(0, 12)
    padding.PaddingLeft = UDim.new(0, 16)
    padding.PaddingRight = UDim.new(0, 16)
    padding.Parent = labelFrame

    local nameLabel = Instance.new("TextLabel")
    nameLabel.Name = "NameLabel"
    nameLabel.Size = UDim2.fromScale(1, 0.45)
    nameLabel.BackgroundTransparency = 1
    nameLabel.Font = Enum.Font.GothamBold
    nameLabel.Text = "BASE " .. index
    nameLabel.TextColor3 = color
    nameLabel.TextScaled = true
    nameLabel.TextSize = 28
    nameLabel.Parent = labelFrame

    local scoreLabel = Instance.new("TextLabel")
    scoreLabel.Name = "ScoreLabel"
    scoreLabel.Size = UDim2.fromScale(1, 0.45)
    scoreLabel.Position = UDim2.fromScale(0, 0.55)
    scoreLabel.BackgroundTransparency = 1
    scoreLabel.Font = Enum.Font.Gotham
    scoreLabel.Text = "Eggs Here: 0"
    scoreLabel.TextColor3 = Color3.fromRGB(230, 237, 243)
    scoreLabel.TextScaled = true
    scoreLabel.TextSize = 16
    scoreLabel.Parent = labelFrame

    bases[index] = platform

    platform.Touched:Connect(function(other)
        if not other.Parent then return end
        local character = other.Parent
        local root = character:FindFirstChild("HumanoidRootPart")
        if not root then return end
        local player = Players:GetPlayerFromCharacter(character)
        if not player then return end
        if not platform.Parent then return end
        ScoreAtBase(player, character, platform)
    end)
end

local function SpawnAllBases()
    for index in ipairs(Config.Game.BaseLocations) do
        CreateBase(index)
    end
    Log("BASES", "Spawned " .. #Config.Game.BaseLocations .. " bases")
end

local function ClearAllBases()
    for index, base in pairs(bases) do
        if base and base.Parent then
            base:Destroy()
        end
        bases[index] = nil
    end
    Log("BASES", "Cleared all bases")
end

-- BIOME FUNCTIONS
local function CreateGuardian(guardianType, location, biomeIndex)
    local stats = Config.Guardians[guardianType]
    local model = Instance.new("Model")
    model.Name = "Guardian_" .. guardianType .. "_" .. biomeIndex
    model.Parent = Workspace

    local root = Instance.new("Part")
    root.Name = "HumanoidRootPart"
    root.Size = Vector3.new(2, 4, 2)
    root.Color = Color3.fromRGB(120, 80, 200)
    root.Material = Enum.Material.Neon
    root.Position = location + Vector3.new(0, 6, 0)
    root.Anchored = false
    root.CanCollide = true
    root.Parent = model
    root:SetAttribute("Guardian", true)

    local humanoid = Instance.new("Humanoid")
    humanoid.MaxHealth = 100
    humanoid.WalkSpeed = stats.Speed
    humanoid.Parent = model

    task.spawn(function()
        while model.Parent do
            task.wait(0.5)
            local humanoidRef = model:FindFirstChildOfClass("Humanoid")
            if not humanoidRef or humanoidRef.Health <= 0 then
                model:Destroy()
                break
            end

            for _, player in ipairs(Players:GetPlayers()) do
                local character = player.Character
                if not character then continue end
                local playerRoot = character:FindFirstChild("HumanoidRootPart")
                if not playerRoot then continue end

                local dist = (root.Position - playerRoot.Position).Magnitude
                if dist < stats.Range then
                    local playerHumanoid = character:FindFirstChildOfClass("Humanoid")
                    if playerHumanoid and playerHumanoid.Health > 0 then
                        if math.random() < 0.2 then
                            playerHumanoid:TakeDamage(stats.Damage)
                        end
                        break
                    end
                end
            end
        end
    end)

    return model
end

local function CreateBiomePlatform(index)
    local biomeData = Config.Biomes[index]
    local location = biomeData.Location

    local platform = Instance.new("Part")
    platform.Name = "Biome_" .. biomeData.Name
    platform.Size = Vector3.new(30, 1, 30)
    platform.Color = biomeData.Color
    platform.Material = Enum.Material.Neon
    platform.Position = location
    platform.Anchored = true
    platform.CanCollide = true
    platform.Transparency = 0.15
    platform.Parent = Workspace
    platform:SetAttribute("IsBiome", true)
    platform:SetAttribute("BiomeIndex", index)

    local labelBillboard = Instance.new("BillboardGui")
    labelBillboard.Name = "BiomeLabel"
    labelBillboard.Size = UDim2.fromScale(2.5, 0.6)
    labelBillboard.StudsOffset = Vector3.new(0, 8, 0)
    labelBillboard.AlwaysOnTop = true
    labelBillboard.MaxDistance = 120
    labelBillboard.Parent = platform

    local labelFrame = Instance.new("Frame")
    labelFrame.Name = "Frame"
    labelFrame.Size = UDim2.fromScale(1, 1)
    labelFrame.BackgroundColor3 = Color3.fromRGB(22, 27, 34)
    labelFrame.BackgroundTransparency = 0.15
    labelFrame.BorderSizePixel = 0
    labelFrame.Parent = labelBillboard

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 10)
    corner.Parent = labelFrame

    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(60, 70, 85)
    stroke.Thickness = 1
    stroke.Parent = labelFrame

    local nameLabel = Instance.new("TextLabel")
    nameLabel.Name = "Name"
    nameLabel.Size = UDim2.fromScale(1, 0.5)
    nameLabel.Position = UDim2.fromScale(0, 0.1)
    nameLabel.BackgroundTransparency = 1
    nameLabel.Font = Enum.Font.GothamBold
    nameLabel.Text = biomeData.Name
    nameLabel.TextColor3 = Color3.fromRGB(230, 237, 243)
    nameLabel.TextScaled = true
    nameLabel.TextSize = 24
    nameLabel.Parent = labelFrame

    local speedLabel = Instance.new("TextLabel")
    speedLabel.Name = "Speed"
    speedLabel.Size = UDim2.fromScale(1, 0.35)
    speedLabel.Position = UDim2.fromScale(0, 0.55)
    speedLabel.BackgroundTransparency = 1
    speedLabel.Font = Enum.Font.Gotham
    speedLabel.Text = "Min Speed: " .. biomeData.MinSpeed
    speedLabel.TextColor3 = Color3.fromRGB(150, 160, 180)
    speedLabel.TextScaled = true
    speedLabel.TextSize = 14
    speedLabel.Parent = labelFrame

    local guardian = CreateGuardian(biomeData.GuardianType, location, index)
    biomes[index] = {
        platform = platform,
        guardian = guardian,
        index = index,
    }
end

local function SpawnAllBiomes()
    for index in ipairs(Config.Biomes) do
        CreateBiomePlatform(index)
    end
    Log("BIOMES", "Spawned " .. #Config.Biomes .. " biomes")
end

local function ClearAllBiomes()
    for index, biome in pairs(biomes) do
        if biome.platform and biome.platform.Parent then
            biome.platform:Destroy()
        end
        if biome.guardian and biome.guardian.Parent then
            biome.guardian:Destroy()
        end
        biomes[index] = nil
    end
    Log("BIOMES", "Cleared all biomes")
end

-- ANTI-CHEAT FUNCTIONS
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
        Log("SPEED", player.Name .. " speed " .. speed .. " (max " .. maxAllowed .. ")")

        if violations >= Config.AntiCheat.ViolationThreshold then
            FlagPlayer(player, "speed_hack")
            playerViolations[player] = 0
        end

        root.CFrame = lastPos.CFrame
        Log("RUBBER", "Rubber-banded " .. player.Name)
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
        Log("NOCLIP", player.Name .. " no floor detected")
        local violations = playerViolations[player] or 0
        playerViolations[player] = violations + 1
        if playerViolations[player] >= Config.AntiCheat.ViolationThreshold then
            FlagPlayer(player, "noclip")
            playerViolations[player] = 0
        end
    end
end

local function StartAntiCheatMonitoring()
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

local function CleanupPlayer(player)
    playerViolations[player] = nil
    playerLastPos[player] = nil
    playerLastTime[player] = nil
    flaggedPlayers[player] = nil
    playerState[player] = nil
    Log("CLEANUP", player.Name .. " cleaned up")
end

-- ROUND LOOP
local function AssignBase(player)
    local baseIndex = math.random(1, #Config.Game.BaseLocations)
    state.playerBase[player] = baseIndex
    BaseNotifyEvent:FireClient(player, "ASSIGNED_BASE", baseIndex)
end

local function OnPlayerAdded(player)
    Log("JOIN", player.Name)
    state.scores[player] = 0
    AssignBase(player)
end

local function OnPlayerRemoving(player)
    Log("LEAVE", player.Name)
    CleanupPlayer(player)
    state.scores[player] = nil
    state.playerBase[player] = nil
    BroadcastScoreUpdate()
end

local function EndRound()
    state.active = false
    RoundEvent:FireAllClients("ROUND_END", state.round)
    GameStatusEvent:FireAllClients("ROUND_END", state.round)
    Log("ROUND", "Round " .. state.round .. " ended")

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

    ClearAllEggs()
    ClearAllBiomes()
    ClearAllBases()
    SpawnAllBases()

    task.spawn(function()
        for _ = 1, Config.Game.MaxEggs do
            SpawnEggAtBase()
        end
        Log("SPAWN", "Spawned initial " .. Config.Game.MaxEggs .. " eggs")
    end)

    SpawnAllBiomes()

    BroadcastScoreUpdate()
    RoundEvent:FireAllClients("ROUND_START", state.round)
    GameStatusEvent:FireAllClients("ROUND_START", state.round)
    Log("ROUND", "Round " .. state.round .. " started")
end

local function StartRoundLoop()
    state.roundEndsAt = os.clock() + Config.Game.RoundLength
    state.active = true
    currentRound = 1
    state.round = 1

    RoundEvent:FireAllClients("ROUND_START", state.round)
    GameStatusEvent:FireAllClients("ROUND_START", state.round)
    Log("ROUND", "Round 1 started")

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

-- MAIN
Log("INIT", "Starting EggSteal")

SpawnAllBases()
SpawnAllBiomes()
StartAntiCheatMonitoring()

for _, player in ipairs(Players:GetPlayers()) do
    OnPlayerAdded(player)
end
Players.PlayerAdded:Connect(OnPlayerAdded)
Players.PlayerRemoving:Connect(OnPlayerRemoving)

StartRoundLoop()

HoneypotRemote.OnServerEvent:Connect(function(player)
    Log("HONEYPOT", "Exploiter: " .. player.Name)
    player:Kick("Unauthorized access detected.")
    task.wait(0.1)
    FlagPlayer(player, "honeypot")
end)

Log("READY", "EggSteal is live")
