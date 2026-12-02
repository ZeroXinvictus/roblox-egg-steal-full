-- Config: all game tuning in one place
local Config = {}

Config.EggTiers = {
    {Name = "Common",    Value = 5,     Weight = 40, Color = Color3.fromRGB(180, 180, 180), Material = Enum.Material.SmoothPlastic, Size = 1.0},
    {Name = "Uncommon",  Value = 15,    Weight = 25, Color = Color3.fromRGB(80, 200, 80),  Material = Enum.Material.SmoothPlastic, Size = 1.2},
    {Name = "Rare",      Value = 50,    Weight = 15, Color = Color3.fromRGB(60, 120, 255),  Material = Enum.Material.Neon,        Size = 1.5},
    {Name = "Epic",      Value = 150,   Weight = 8,  Color = Color3.fromRGB(180, 60, 255),  Material = Enum.Material.Neon,        Size = 1.8},
    {Name = "Legendary", Value = 500,   Weight = 4,  Color = Color3.fromRGB(255, 180, 0),   Material = Enum.Material.Neon,        Size = 2.0},
    {Name = "Mythic",    Value = 1500,  Weight = 2,  Color = Color3.fromRGB(255, 60, 60),   Material = Enum.Material.Neon,        Size = 2.4},
    {Name = "Cosmic",    Value = 5000,  Weight = 1,  Color = Color3.fromRGB(0, 200, 255),   Material = Enum.Material.Neon,        Size = 2.8},
    {Name = "Eternal",   Value = 20000, Weight = 0.5,Color = Color3.fromRGB(255, 255, 255), Material = Enum.Material.Neon,        Size = 3.2},
    {Name = "Divine",    Value = 100000,Weight = 0.1,Color = Color3.fromRGB(255, 220, 120), Material = Enum.Material.Neon,        Size = 3.5},
}

Config.Biomes = {
    {Name = "Forest", MinSpeed = 0,   EggCount = 5, GuardianType = "Dodo",    Color = Color3.fromRGB(80, 160, 60),  Location = Vector3.new(-60, 2, 0)},
    {Name = "Desert", MinSpeed = 1,   EggCount = 5, GuardianType = "Scorpion",Color = Color3.fromRGB(200, 180, 100), Location = Vector3.new(60, 2, 0)},
    {Name = "Snowy",  MinSpeed = 50,  EggCount = 4, GuardianType = "Yeti",    Color = Color3.fromRGB(200, 220, 255), Location = Vector3.new(0, 2, -80)},
    {Name = "Swamp",  MinSpeed = 100, EggCount = 4, GuardianType = "Crocodile",Color = Color3.fromRGB(80, 120, 80),  Location = Vector3.new(0, 2, 80)},
    {Name = "Hell",   MinSpeed = 500, EggCount = 3, GuardianType = "Imp",     Color = Color3.fromRGB(180, 60, 20),   Location = Vector3.new(-80, 2, -60)},
}

Config.Guardians = {
    ["Dodo"]      = {Damage = 5,  AttackRate = 1.0, Speed = 8,  Range = 10},
    ["Scorpion"]  = {Damage = 10, AttackRate = 0.8, Speed = 10, Range = 12},
    ["Yeti"]      = {Damage = 15, AttackRate = 0.6, Speed = 12, Range = 14},
    ["Crocodile"] = {Damage = 20, AttackRate = 0.5, Speed = 14, Range = 16},
    ["Imp"]       = {Damage = 30, AttackRate = 0.4, Speed = 16, Range = 18},
}

Config.Game = {
    MaxEggs = 12,
    SpawnInterval = 4,
    SpawnCycle = 300,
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
}

Config.AntiCheat = {
    MaxWalkSpeed = 24,
    MaxJumpPower = 72,
    MovementCheckInterval = 1.0,
    MovementTolerance = 1.4,
    ViolationDecayRate = 0.1,
    ViolationThreshold = 10,
    HoneypotRemoteNames = {"AdminGiveCoins", "DebugSpawnEgg", "SetWalkSpeed"},
}

return Config
