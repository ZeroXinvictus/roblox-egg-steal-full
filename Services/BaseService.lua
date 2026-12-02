-- ServerScriptService > EggSteal > Services > BaseService
-- Creates the 4 team bases at map corners. Players are assigned randomly.

local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameFolder = script.Parent.Parent
local Core = GameFolder:WaitForChild("Core")
local Config = require(Core:WaitForChild("Config"))

local BaseService = {}

local bases = {}

local function Log(msg)
    print("[BASE_SERVICE] " .. tostring(msg))
end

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
    nameLabel.Position = UDim2.fromScale(0, 0)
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

        local EggService = require(script.Parent:WaitForChild("EggService"))
        EggService.ScoreAtBase(player, character, platform)
    end)
end

function BaseService.Initialize()
    Log("Initialized")
end

function BaseService.SpawnBases()
    for index in ipairs(Config.Game.BaseLocations) do
        CreateBase(index)
    end
    Log("Spawned " .. #Config.Game.BaseLocations .. " bases")
end

function BaseService.ClearAll()
    for index, base in pairs(bases) do
        if base and base.Parent then
            base:Destroy()
        end
        bases[index] = nil
    end
    Log("Cleared all bases")
end

function BaseService.UpdateBaseDisplays()
    for index, base in pairs(bases) do
        if base and base.Parent then
            local labelFrame = base:FindFirstChild("BaseLabel"):FindFirstChild("LabelFrame")
            if labelFrame then
                local scoreLabel = labelFrame:FindFirstChild("ScoreLabel")
                if scoreLabel then
                    local eggCount = 0
                    for _, egg in ipairs(Workspace:GetChildren()) do
                        if egg:IsA("Part") and egg.Name:startswith("Egg_") then
                            if egg:GetAttribute("InBase") and egg:GetAttribute("BaseIndex") == index then
                                eggCount += 1
                            end
                        end
                    end
                    scoreLabel.Text = "Eggs Here: " .. eggCount
                end
            end
        end
    end
end

return BaseService
