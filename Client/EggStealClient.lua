-- StarterPlayerScripts > EggStealClient
-- Dark minimalist HUD panel: score, carry state, base, steal cooldown, leaderboard.
-- All state comes from server via remote events. Client only renders.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local character = player.Character or player.CharacterAdded:Wait()

local net = ReplicatedStorage:WaitForChild("EggNet")
local events = net:WaitForChild("Events")

local function GetEvent(name)
    return events:WaitForChild(name)
end

local ScoreUpdateEvent = GetEvent("ScoreUpdate")
local StealResultEvent = GetEvent("StealResult")
local RoundEvent = GetEvent("RoundEvent")
local BaseNotifyEvent = GetEvent("BaseNotify")
local GameStatusEvent = GetEvent("GameStatus")

local THEME = {
    PanelBG = Color3.fromRGB(22, 27, 34),
    CardBG = Color3.fromRGB(31, 31, 42),
    CardBorder = Color3.fromRGB(60, 70, 85),
    TextPrimary = Color3.fromRGB(230, 237, 243),
    TextSecondary = Color3.fromRGB(150, 160, 180),
    Accent = Color3.fromRGB(90, 130, 220),
    Success = Color3.fromRGB(80, 200, 120),
    Danger = Color3.fromRGB(220, 90, 90),
    Warning = Color3.fromRGB(255, 200, 60),
}

local function CreateScreenGui()
    local gui = Instance.new("ScreenGui")
    gui.Name = "EggStealHUD"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.DisplayOrder = 10
    gui.Parent = player:WaitForChild("PlayerGui")
    return gui
end

local function CreatePanel(gui, size, position, name)
    local panel = Instance.new("Frame")
    panel.Name = name
    panel.Size = size
    panel.Position = position
    panel.BackgroundColor3 = THEME.PanelBG
    panel.BackgroundTransparency = 0
    panel.BorderSizePixel = 0
    panel.Parent = gui

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 12)
    corner.Parent = panel

    local stroke = Instance.new("UIStroke")
    stroke.Color = THEME.CardBorder
    stroke.Thickness = 1
    stroke.Parent = panel

    local padding = Instance.new("UIPadding")
    padding.PaddingTop = UDim.new(0, 14)
    padding.PaddingBottom = UDim.new(0, 14)
    padding.PaddingLeft = UDim.new(0, 14)
    padding.PaddingRight = UDim.new(0, 14)
    padding.Parent = panel

    return panel
end

local function CreateLabel(parent, name, text, size, position, color, font, scaled)
    local label = Instance.new("TextLabel")
    label.Name = name
    label.Text = text
    label.Size = size
    label.Position = position
    label.BackgroundColor3 = Color3.new(0, 0, 0)
    label.BackgroundTransparency = 1
    label.Font = font or Enum.Font.Gotham
    label.TextColor3 = color or THEME.TextPrimary
    label.TextScaled = scaled or false
    label.TextSize = 18
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Parent = parent
    return label
end

local function BuildHUD()
    local gui = CreateScreenGui()

    local infoPanel = CreatePanel(gui, UDim2.fromScale(0.2, 0.18), UDim2.fromScale(0.02, 0.04), "InfoPanel")

    local title = CreateLabel(infoPanel, "Title", "Egg Steal", UDim2.fromScale(1, 0.2), UDim2.fromScale(0, 0), THEME.TextSecondary, Enum.Font.GothamBold, false)
    title.TextSize = 14

    local scoreLabel = CreateLabel(infoPanel, "Score", "Score 0", UDim2.fromScale(1, 0.25), UDim2.fromScale(0, 0.25), THEME.TextPrimary, Enum.Font.GothamBold, true)
    scoreLabel.TextSize = 22

    local carryLabel = CreateLabel(infoPanel, "Carry", "Carrying None", UDim2.fromScale(1, 0.2), UDim2.fromScale(0, 0.5), THEME.TextSecondary, Enum.Font.Gotham, true)
    carryLabel.TextSize = 14

    local baseLabel = CreateLabel(infoPanel, "Base", "Base --", UDim2.fromScale(1, 0.2), UDim2.fromScale(0, 0.7), THEME.TextSecondary, Enum.Font.Gotham, true)
    baseLabel.TextSize = 14

    local stealLabel = CreateLabel(infoPanel, "StealReady", "Steal ready", UDim2.fromScale(1, 0.2), UDim2.fromScale(0, 0.9), THEME.Success, Enum.Font.Gotham, true)
    stealLabel.TextSize = 14

    local timerPanel = CreatePanel(gui, UDim2.fromScale(0.18, 0.05), UDim2.fromScale(0.41, 0.02), "TimerPanel")
    local timerLabel = CreateLabel(timerPanel, "Timer", "Round 1  5:00", UDim2.fromScale(1, 1), UDim2.fromScale(0, 0), THEME.TextPrimary, Enum.Font.GothamBold, true)
    timerLabel.TextSize = 18
    timerLabel.TextXAlignment = Enum.TextXAlignment.Center

    local leaderboardPanel = CreatePanel(gui, UDim2.fromScale(0.2, 0.35), UDim2.fromScale(0.78, 0.02), "LeaderboardPanel")

    local lbTitle = CreateLabel(leaderboardPanel, "LbTitle", "Leaderboard", UDim2.fromScale(1, 0.12), UDim2.fromScale(0, 0), THEME.TextSecondary, Enum.Font.GothamBold, false)
    lbTitle.TextSize = 13

    local lbList = Instance.new("ScrollingFrame")
    lbList.Name = "LeaderboardList"
    lbList.Size = UDim2.fromScale(1, 0.85)
    lbList.Position = UDim2.fromScale(0, 0.12)
    lbList.BackgroundTransparency = 1
    lbList.BorderSizePixel = 0
    lbList.ScrollBarImageColor3 = THEME.CardBorder
    lbList.ScrollBarThickness = 4
    lbList.CanvasSize = UDim2.new()
    lbList.AbsoluteContentSize = UDim2.new()
    lbList.Parent = leaderboardPanel

    local layout = Instance.new("UIListLayout")
    layout.Name = "Layout"
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Padding = UDim.new(0, 4)
    layout.Parent = lbList

    local notificationPanel = CreatePanel(gui, UDim2.fromScale(0.5, 0.06), UDim2.fromScale(0.25, 0.88), "NotificationPanel")
    notificationPanel.Visible = false

    local notificationLabel = CreateLabel(notificationPanel, "Notification", "", UDim2.fromScale(1, 1), UDim2.fromScale(0, 0), THEME.TextPrimary, Enum.Font.Gotham, true)
    notificationLabel.TextSize = 16
    notificationLabel.TextXAlignment = Enum.TextXAlignment.Center

    local roundPanel = CreatePanel(gui, UDim2.fromScale(0.3, 0.08), UDim2.fromScale(0.35, 0.41), "RoundPanel")
    roundPanel.Visible = false

    local roundMessage = CreateLabel(roundPanel, "Message", "", UDim2.fromScale(1, 0.5), UDim2.fromScale(0, 0), THEME.TextPrimary, Enum.Font.GothamBold, true)
    roundMessage.TextSize = 24
    roundMessage.TextXAlignment = Enum.TextXAlignment.Center

    local roundSub = CreateLabel(roundPanel, "Sub", "", UDim2.fromScale(1, 0.45), UDim2.fromScale(0, 0.5), THEME.TextSecondary, Enum.Font.Gotham, true)
    roundSub.TextSize = 16
    roundSub.TextXAlignment = Enum.TextXAlignment.Center

    return {
        gui = gui,
        infoPanel = infoPanel,
        scoreLabel = scoreLabel,
        carryLabel = carryLabel,
        baseLabel = baseLabel,
        stealLabel = stealLabel,
        timerPanel = timerPanel,
        timerLabel = timerLabel,
        leaderboardPanel = leaderboardPanel,
        leaderboardList = lbList,
        notificationPanel = notificationPanel,
        notificationLabel = notificationLabel,
        roundPanel = roundPanel,
        roundMessage = roundMessage,
        roundSub = roundSub,
    }
end

local hud = BuildHUD()

local state = {
    score = 0,
    eggsCarried = 0,
    lastPickedEgg = nil,
    baseIndex = 0,
    round = 1,
    roundTimeLeft = 0,
    inRound = false,
    lastStealTime = 0,
}

local StealCooldown = 5

local function FormatTime(seconds)
    local mins = math.floor(seconds / 60)
    local secs = math.floor(seconds % 60)
    return string.format("%d:%02d", mins, secs)
end

local function UpdateStealCooldown()
    local now = os.clock()
    local remaining = StealCooldown - (now - state.lastStealTime)
    if remaining > 0 then
        hud.stealLabel.Text = "Steal " .. math.ceil(remaining) .. "s"
        hud.stealLabel.TextColor3 = THEME.Warning
    else
        hud.stealLabel.Text = "Steal ready"
        hud.stealLabel.TextColor3 = THEME.Success
    end
end

local function ShowNotification(message, color)
    hud.notificationLabel.Text = message
    hud.notificationLabel.TextColor3 = color or THEME.TextPrimary
    hud.notificationPanel.Visible = true
    task.spawn(function()
        task.wait(3)
        if hud.notificationPanel then
            hud.notificationPanel.Visible = false
        end
    end)
end

local function ShowRoundMessage(message, sub)
    hud.roundMessage.Text = message
    hud.roundSub.Text = sub
    hud.roundPanel.Visible = true
    task.spawn(function()
        task.wait(4)
        if hud.roundPanel then
            hud.roundPanel.Visible = false
        end
    end)
end

local function UpdateLeaderboard(scoreTable)
    local list = hud.leaderboardList
    for _, child in ipairs(list:GetChildren()) do
        if child:IsA("Frame") then
            child:Destroy()
        end
    end

    local entries = {}
    for playerName, data in pairs(scoreTable) do
        table.insert(entries, {Name = playerName, Score = data.Score})
    end
    table.sort(entries, function(a, b) return a.Score > b.Score end)

    for index, entry in ipairs(entries) do
        if index > 8 then break end

        local row = Instance.new("Frame")
        row.Name = "Entry_" .. index
        row.Size = UDim2.fromScale(1, 0.1)
        row.LayoutOrder = index
        row.BackgroundColor3 = (index <= 3) and THEME.CardBG or Color3.fromRGB(25, 28, 35)
        row.BorderSizePixel = 0
        row.Parent = list

        local rowCorner = Instance.new("UICorner")
        rowCorner.CornerRadius = UDim.new(0, 6)
        rowCorner.Parent = row

        local rankLabel = CreateLabel(row, "Rank", index .. ".", UDim2.fromScale(0.12, 1), UDim2.fromScale(0.02, 0),
            (index <= 3) and THEME.Warning or THEME.TextSecondary, Enum.Font.GothamBold, true)
        rankLabel.TextSize = 12

        local nameLabel = CreateLabel(row, "Name", entry.Name, UDim2.fromScale(0.55, 1), UDim2.fromScale(0.14, 0),
            (player.Name == entry.Name) and THEME.TextPrimary or THEME.TextSecondary, Enum.Font.Gotham, true)
        nameLabel.TextSize = 14

        local scoreLabel = CreateLabel(row, "Score", entry.Score .. " pts", UDim2.fromScale(0.3, 1), UDim2.fromScale(0.7, 0),
            THEME.TextPrimary, Enum.Font.GothamBold, true)
        scoreLabel.TextSize = 14
        scoreLabel.TextXAlignment = Enum.TextXAlignment.Right

        local rowPadding = Instance.new("UIPadding")
        rowPadding.PaddingTop = UDim.new(0, 6)
        rowPadding.PaddingBottom = UDim.new(0, 6)
        rowPadding.PaddingLeft = UDim.new(0, 8)
        rowPadding.PaddingRight = UDim.new(0, 8)
        rowPadding.Parent = row
    end

    list.CanvasSize = UDim2.fromScale(1, 0)
    list.AbsoluteContentSize = UDim2.new(0, 0, 0, math.min(#entries, 8) * 22)
end

ScoreUpdateEvent.OnClientEvent:Connect(function(scoreTable)
    local myData = scoreTable[player.Name]
    if myData then
        state.score = myData.Score
        state.baseIndex = myData.BaseIndex or 0
    end
    hud.scoreLabel.Text = "Score " .. tostring(state.score)
    if state.baseIndex > 0 then
        hud.baseLabel.Text = "Base " .. state.baseIndex
    else
        hud.baseLabel.Text = "Base --"
    end
    UpdateLeaderboard(scoreTable)
end)

StealResultEvent.OnClientEvent:Connect(function(action, eggType, playerName)
    if action == "PICKED_EGG" then
        state.lastPickedEgg = eggType
        state.eggsCarried = state.eggsCarried + 1
        hud.carryLabel.Text = "Carrying " .. eggType
        ShowNotification("Picked up " .. eggType, THEME.Success)
    elseif action == "STOLEN_EGG" then
        state.lastPickedEgg = eggType
        state.eggsCarried = state.eggsCarried + 1
        state.lastStealTime = os.clock()
        hud.carryLabel.Text = "Carrying " .. eggType
        ShowNotification("Stole " .. eggType .. " from " .. (playerName or "world"), THEME.Warning)
    elseif action == "LOST_EGG" then
        state.eggsCarried = math.max(0, state.eggsCarried - 1)
        hud.carryLabel.Text = "Carrying " .. (state.eggsCarried > 0 and state.lastPickedEgg or "None")
        ShowNotification("Lost " .. eggType .. " to " .. (playerName or "someone"), THEME.Danger)
    end
end)

BaseNotifyEvent.OnClientEvent:Connect(function(action, eggType, value, baseIndex)
    if action == "ASSIGNED_BASE" then
        state.baseIndex = baseIndex
        hud.baseLabel.Text = "Base " .. baseIndex
    elseif action == "SCORED" then
        state.eggsCarried = math.max(0, state.eggsCarried - 1)
        hud.carryLabel.Text = "Carrying " .. (state.eggsCarried > 0 and state.lastPickedEgg or "None")
        ShowNotification("Scored " .. value .. " (" .. eggType .. " at Base " .. baseIndex .. ")", THEME.Accent)
    end
end)

RoundEvent.OnClientEvent:Connect(function(action, roundNum, extra)
    if action == "ROUND_START" then
        state.round = roundNum
        state.inRound = true
        state.roundTimeLeft = 300
        hud.timerLabel.Text = "Round " .. roundNum .. "  " .. FormatTime(state.roundTimeLeft)
        ShowRoundMessage("Round " .. roundNum, "Collect and score eggs")
    elseif action == "ROUND_END" then
        state.inRound = false
        state.roundTimeLeft = 0
        hud.timerLabel.Text = "Round " .. roundNum .. "  Ended"
        ShowRoundMessage("Round Over", "Next round starting")
    elseif action == "WINNER" then
        ShowRoundMessage("Winner: " .. extra, "Best score this round")
    end
end)

task.spawn(function()
    while true do
        if state.inRound then
            state.roundTimeLeft = state.roundTimeLeft - 1
            if state.roundTimeLeft < 0 then state.roundTimeLeft = 0 end
            hud.timerLabel.Text = "Round " .. state.round .. "  " .. FormatTime(state.roundTimeLeft)
        end
        UpdateStealCooldown()
        task.wait(1)
    end
end)
