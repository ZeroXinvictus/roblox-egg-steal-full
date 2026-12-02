-- ServerScriptService > EggSteal > Services > BiomeService
-- Manages biome zones, guardians, and spawn locations.
-- Guardians protect eggs in their biome; hitting them drops your egg.

local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")

local GameFolder = script.Parent.Parent
local Core = GameFolder:WaitForChild("Core")
local Config = require(Core:WaitForChild("Config"))

local BiomeService = {}

local biomes = {}

local function Log(msg)
    print("[BIOME_SERVICE] " .. tostring(msg))
end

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
    root:SetAttribute("GuardianType", guardianType)

    local humanoid = Instance.new("Humanoid")
    humanoid.MaxHealth = 100
    humanoid.WalkSpeed = stats.Speed
    humanoid.Parent = model

    local label = Instance.new("BillboardGui")
    label.Name = "GuardLabel"
    label.Size = UDim2.fromScale(2, 0.5)
    label.StudsOffset = Vector3.new(0, 6, 0)
    label.AlwaysOnTop = true
    label.MaxDistance = 60
    label.Parent = root

    local labelFrame = Instance.new("Frame")
    labelFrame.Name = "Frame"
    labelFrame.Size = UDim2.fromScale(1, 1)
    labelFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
    labelFrame.BackgroundTransparency = 0.2
    labelFrame.BorderSizePixel = 0
    labelFrame.Parent = label

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = labelFrame

    local nameText = Instance.new("TextLabel")
    nameText.Name = "Name"
    nameText.Size = UDim2.fromScale(1, 1)
    nameText.BackgroundTransparency = 1
    nameText.Font = Enum.Font.GothamBold
    nameText.Text = guardianType
    nameText.TextColor3 = Color3.fromRGB(255, 100, 100)
    nameText.TextScaled = true
    nameText.TextSize = 20
    nameText.Parent = labelFrame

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
                            Log("Guardian " .. guardianType .. " hit " .. player.Name .. " for " .. stats.Damage)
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
    platform:SetAttribute("BiomeName", biomeData.Name)
    platform:SetAttribute("BiomeIndex", index)
    platform:SetAttribute("MinSpeed", biomeData.MinSpeed)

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

function BiomeService.Initialize()
    Log("Initialized")
end

function BiomeService.SpawnBiomes()
    for index in ipairs(Config.Biomes) do
        CreateBiomePlatform(index)
    end
    Log("Spawned " .. #Config.Biomes .. " biomes")
end

function BiomeService.ClearAll()
    for index, biome in pairs(biomes) do
        if biome.platform and biome.platform.Parent then
            biome.platform:Destroy()
        end
        if biome.guardian and biome.guardian.Parent then
            biome.guardian:Destroy()
        end
        biomes[index] = nil
    end
    Log("Cleared all biomes")
end

function BiomeService.GetBiomeAtPosition(position)
    for index, biome in pairs(biomes) do
        if biome.platform and biome.platform.Parent then
            local dist = (position - biome.platform.Position).Magnitude
            if dist <= 15 then
                return index
            end
        end
    end
    return nil
end

return BiomeService
