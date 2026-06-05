-- Ждём загрузки игры
repeat task.wait() until game:IsLoaded()

local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local CoreGui = game:GetService("CoreGui")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local SoundService = game:GetService("SoundService")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")

-- ============================================
-- ОПРЕДЕЛЕНИЕ УСТРОЙСТВА
-- ============================================
local isMobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local isConsole = UserInputService.GamepadEnabled and not UserInputService.KeyboardEnabled
print("[Nullscape] Device: " .. (isMobile and "MOBILE" or isConsole and "CONSOLE" or "PC"))

-- ============================================
-- НАСТРОЙКИ (СОХРАНЯЮТСЯ В getgenv)
-- ============================================
if not getgenv().NullscapeProSettings then
    getgenv().NullscapeProSettings = {
        rejoinLevel = 10,
        flySpeed = 30,
        keys = {fly = "Q", saveBlock = "E", autoFarm = "X"}
    }
end

local savedSettings = getgenv().NullscapeProSettings

local function saveSettings()
    getgenv().NullscapeProSettings = {
        rejoinLevel = config.rejoinLevel,
        flySpeed = config.flySpeed,
        keys = config.keys
    }
end

local ExecutorDatabase = {
    ["solara"] = "GOOD/MID (Level 3-4)", ["velocity"] = "GOOD/MID (Level 3-4)",
    ["sirhurt"] = "GOOD/MID (Level 3-4)", ["vegax"] = "GOOD/MID (Mobile Level 4-5)",
    ["vega x"] = "GOOD/MID (Mobile Level 4-5)", ["cryptic"] = "OUTDATED (Mobile Level 0 - CRITICAL)",
    ["madium"] = "EXCELLENT (Level 7)", ["delta"] = "EXCELLENT (Mobile Level 7)",
    ["codex"] = "EXCELLENT (Level 8)", ["wave"] = "ELITE (Level 9)",
    ["synapse"] = "ELITE (Level 8)", ["seliware"] = "ELITE (Level 8)",
    ["volt"] = "ELITE (Level 8)", ["potassium"] = "ELITE (Level 8)"
}

local function detectExecutor()
    local en, er = "Unknown Executor", "MID (Level 3-4)"
    pcall(function()
        if identifyexecutor then local s, r = pcall(identifyexecutor); if s and r then en = tostring(r) end
        elseif syn then en = "Synapse X" elseif Krnl then en = "Krnl" elseif fluxus then en = "Fluxus" end
        for name, rank in pairs(ExecutorDatabase) do if en:lower():find(name:lower()) then er = rank; en = name; break end end
    end)
    return en, er
end

local executorName, executorRank = detectExecutor()
print("[Nullscape] " .. executorName .. " | " .. executorRank)

for _, n in ipairs({"NullscapeHelper_GUI","NullscapeHelper_V2","NullscapeHelper_V3","NullscapeHelper_V4","NullscapeHelper_V4_5","NullscapeHelper_V5","NullscapeHelper_V6","Nullscape_Pro_Hub","Nullscape_Pro_Hub_V2","ExecutorInfo","CloseConfirmGUI","WarningGUI","MobileButtons"}) do
    pcall(function() local o = CoreGui:FindFirstChild(n) or (gethui and gethui():FindFirstChild(n)); if o then o:Destroy() end end)
end

-- SOLO ПРОВЕРКА
if #Players:GetPlayers() > 1 then
    local ag = Instance.new("ScreenGui"); ag.Name = "NullscapeAlert_Solo"
    pcall(function() ag.Parent = (gethui and gethui()) or CoreGui end)
    local af = Instance.new("Frame", ag); af.Size = UDim2.new(0, 300, 0, 60); af.Position = UDim2.new(0.5, -150, 0.5, -30); af.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
    Instance.new("UICorner", af).CornerRadius = UDim.new(0, 8)
    local l = Instance.new("TextLabel", af); l.Size = UDim2.new(1, -10, 0.6, 0); l.Position = UDim2.new(0, 5, 0, 2); l.BackgroundTransparency = 1; l.Font = Enum.Font.GothamBold; l.Text = "ALERT: Play SOLO"; l.TextColor3 = Color3.fromRGB(255, 200, 100); l.TextSize = 13
    local cb = Instance.new("TextButton", af); cb.Size = UDim2.new(0, 50, 0, 20); cb.Position = UDim2.new(0.5, -25, 0.63, 0); cb.BackgroundColor3 = Color3.fromRGB(100, 60, 255); cb.Font = Enum.Font.GothamBold; cb.Text = "OK"; cb.TextColor3 = Color3.fromRGB(255, 255, 255); cb.TextSize = 11
    Instance.new("UICorner", cb).CornerRadius = UDim.new(0, 5)
    cb.MouseButton1Click:Connect(function() ag:Destroy() end)
    return
end

if not getgenv().NullscapeConfig_V2 then
    getgenv().NullscapeConfig_V2 = {
        flySpeed = savedSettings.flySpeed or 30,
        states = {effects = false, enemies = false, gifts = false, fly = false, saveBlock = false, autoFarm = false},
        keys = savedSettings.keys or {fly = "Q", saveBlock = "E", autoFarm = "X"},
        rejoinLevel = savedSettings.rejoinLevel or 10,
        styles = {mainColor = Color3.fromRGB(25, 25, 30), btnColor = Color3.fromRGB(40, 40, 45), textColor = Color3.fromRGB(255, 255, 255)}
    }
end
local config = getgenv().NullscapeConfig_V2

local bodyVelocity = nil
local isScriptDestroyed = false
local isPlayerDetected = false
local editModeActive = false
local bindingTarget = nil
local buttonStates = {}
local farmState = "CHECK"
local farmTimer = 0
local ped2ClickCount = 0
local espEnabled = false
local lobbyPhase = 0
local lastRefreshTime = 0

local currentLevel = 1
local levelStartTime = 0
local selectedPed = "Ped1"
local totalGiftsCollected = 0
local totalGoldGiftsCollected = 0
local gameStartTime = os.clock()
local lastRejoinLevel = 0
local guiHidden = false

local tracerBeam = nil
local tracerAtt0 = nil
local tracerAtt1 = nil

local activeGifts = {}
local giftList = {}
local currentGiftIndex = 1
local giftCacheNeedsSort = true

local blacklistedGifts = {}
local stuckTimer = 0
local lastGiftTarget = nil

local TRIPMINE_BASE_RADIUS = 2.5
local avoidTarget = nil
local lastTripmineScan = 0
local cachedTripmines = {}

local originalLighting = {Brightness = Lighting.Brightness, FogColor = Lighting.FogColor, FogEnd = Lighting.FogEnd, FogStart = Lighting.FogStart, GlobalShadows = Lighting.GlobalShadows, Ambient = Lighting.Ambient, OutdoorAmbient = Lighting.OutdoorAmbient}

-- ============================================
-- ВСПОМОГАТЕЛЬНЫЕ ФУНКЦИИ GUI
-- ============================================
local function showHighlightWarning()
    local wg = Instance.new("ScreenGui"); wg.Name = "WarningGUI"; wg.Parent = (gethui and gethui()) or CoreGui
    local wf = Instance.new("Frame", wg); wf.Size = UDim2.new(0, 280, 0, 90); wf.Position = UDim2.new(0.5, -140, 0.5, -45); wf.BackgroundColor3 = Color3.fromRGB(20, 20, 28); wf.ZIndex = 21
    Instance.new("UICorner", wf).CornerRadius = UDim.new(0, 10)
    Instance.new("UIStroke", wf).Thickness = 1.5; wf.UIStroke.Color = Color3.fromRGB(100, 60, 255)
    local wt = Instance.new("TextLabel", wf); wt.Size = UDim2.new(1, -20, 0, 25); wt.Position = UDim2.new(0, 10, 0, 8); wt.BackgroundTransparency = 1; wt.Font = Enum.Font.GothamBold; wt.Text = "WARNING"; wt.TextColor3 = Color3.fromRGB(255, 200, 100); wt.TextSize = 14; wt.ZIndex = 21
    local wm = Instance.new("TextLabel", wf); wm.Size = UDim2.new(1, -20, 0, 22); wm.Position = UDim2.new(0, 10, 0, 33); wm.BackgroundTransparency = 1; wm.Font = Enum.Font.Gotham; wm.Text = "Enable Highlight Gifts first!"; wm.TextColor3 = Color3.fromRGB(200, 200, 200); wm.TextSize = 11; wm.ZIndex = 21
    local bo = Instance.new("TextButton", wf); bo.Size = UDim2.new(0, 100, 0, 26); bo.Position = UDim2.new(0.5, -50, 0, 58); bo.BackgroundColor3 = Color3.fromRGB(100, 60, 255); bo.Font = Enum.Font.GothamBold; bo.Text = "BRUH OKAY"; bo.TextColor3 = Color3.fromRGB(255, 255, 255); bo.TextSize = 12; bo.AutoButtonColor = false; bo.ZIndex = 21
    Instance.new("UICorner", bo).CornerRadius = UDim.new(0, 6)
    bo.MouseButton1Click:Connect(function() wg:Destroy() end)
end

local function showCloseConfirmation()
    local cg = Instance.new("ScreenGui"); cg.Name = "CloseConfirmGUI"; cg.Parent = (gethui and gethui()) or CoreGui
    local cf = Instance.new("Frame", cg); cf.Size = UDim2.new(0, 280, 0, 100); cf.Position = UDim2.new(0.5, -140, 0.5, -50); cf.BackgroundColor3 = Color3.fromRGB(20, 20, 28); cf.ZIndex = 11
    Instance.new("UICorner", cf).CornerRadius = UDim.new(0, 10)
    Instance.new("UIStroke", cf).Thickness = 1.5; cf.UIStroke.Color = Color3.fromRGB(100, 60, 255)
    local ct = Instance.new("TextLabel", cf); ct.Size = UDim2.new(1, -20, 0, 22); ct.Position = UDim2.new(0, 10, 0, 8); ct.BackgroundTransparency = 1; ct.Font = Enum.Font.GothamBold; ct.Text = "WARNING"; ct.TextColor3 = Color3.fromRGB(255, 200, 100); ct.TextSize = 14; ct.ZIndex = 11
    local cm = Instance.new("TextLabel", cf); cm.Size = UDim2.new(1, -20, 0, 25); cm.Position = UDim2.new(0, 10, 0, 30); cm.BackgroundTransparency = 1; cm.Font = Enum.Font.Gotham; cm.Text = "Destroy script?"; cm.TextColor3 = Color3.fromRGB(200, 200, 200); cm.TextSize = 11; cm.ZIndex = 11
    local by = Instance.new("TextButton", cf); by.Size = UDim2.new(0, 110, 0, 25); by.Position = UDim2.new(0.5, -115, 0, 65); by.BackgroundColor3 = Color3.fromRGB(255, 80, 80); by.Font = Enum.Font.GothamBold; by.Text = "IDK LEMME PRESS"; by.TextColor3 = Color3.fromRGB(255, 255, 255); by.TextSize = 9; by.AutoButtonColor = false; by.ZIndex = 11
    Instance.new("UICorner", by).CornerRadius = UDim.new(0, 5)
    local bn = Instance.new("TextButton", cf); bn.Size = UDim2.new(0, 110, 0, 25); bn.Position = UDim2.new(0.5, 5, 0, 65); bn.BackgroundColor3 = Color3.fromRGB(100, 60, 255); bn.Font = Enum.Font.GothamBold; bn.Text = "HELL NAH"; bn.TextColor3 = Color3.fromRGB(255, 255, 255); bn.TextSize = 9; bn.AutoButtonColor = false; bn.ZIndex = 11
    Instance.new("UICorner", bn).CornerRadius = UDim.new(0, 5)
    by.MouseButton1Click:Connect(function() selfDestroyScript() end)
    bn.MouseButton1Click:Connect(function() cg:Destroy() end)
end

-- ============================================
-- СОЗДАНИЕ GUI (ПК или МОБИЛЬНЫЙ)
-- ============================================
local ScreenGui = Instance.new("ScreenGui"); ScreenGui.Name = "Nullscape_Pro_Hub_V2"; ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
pcall(function() if syn and syn.protect_gui then syn.protect_gui(ScreenGui) end; ScreenGui.Parent = (gethui and gethui()) or CoreGui end)

-- ОСНОВНОЕ МЕНЮ
local MainFrame = Instance.new("Frame", ScreenGui)
MainFrame.Size = isMobile and UDim2.new(0, 200, 0, 480) or UDim2.new(0, 240, 0, 570)
MainFrame.Position = isMobile and UDim2.new(0.5, -100, 0.08, 0) or UDim2.new(0.35, 0, 0.03, 0)
MainFrame.BackgroundColor3 = config.styles.mainColor
MainFrame.Active = true; MainFrame.Draggable = true
Instance.new("UICorner", MainFrame).CornerRadius = UDim.new(0, 12)
Instance.new("UIStroke", MainFrame).Thickness = 1.5; MainFrame.UIStroke.Color = Color3.fromRGB(100, 60, 255); MainFrame.UIStroke.Transparency = 0.3

-- ЗАГОЛОВОК
local TitleBar = Instance.new("Frame", MainFrame); TitleBar.Size = UDim2.new(1, 0, 0, 36); TitleBar.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
Instance.new("UICorner", TitleBar).CornerRadius = UDim.new(0, 12)
local TitleLabel = Instance.new("TextLabel", TitleBar); TitleLabel.Size = UDim2.new(1, -40, 1, 0); TitleLabel.Position = UDim2.new(0, 12, 0, 0); TitleLabel.BackgroundTransparency = 1; TitleLabel.Font = Enum.Font.GothamBlack; TitleLabel.Text = "NULLSCAPE PRO" .. (isMobile and " M" : ""); TitleLabel.TextColor3 = Color3.fromRGB(255, 255, 255); TitleLabel.TextSize = isMobile and 13 or 16; TitleLabel.TextXAlignment = Enum.TextXAlignment.Left

-- КНОПКА СКРЫТИЯ (только для мобильных)
local HideButton = Instance.new("TextButton", TitleBar)
HideButton.Size = UDim2.new(0, 22, 0, 22); HideButton.Position = UDim2.new(1, -50, 0, 7)
HideButton.BackgroundColor3 = Color3.fromRGB(80, 80, 90); HideButton.Font = Enum.Font.GothamBold
HideButton.Text = "−"; HideButton.TextColor3 = Color3.fromRGB(255, 255, 255); HideButton.TextSize = 14
HideButton.AutoButtonColor = false; HideButton.Visible = isMobile
Instance.new("UICorner", HideButton).CornerRadius = UDim.new(0, 5)

-- КНОПКА ЗАКРЫТИЯ
local CloseButton = Instance.new("TextButton", TitleBar)
CloseButton.Size = UDim2.new(0, 22, 0, 22); CloseButton.Position = UDim2.new(1, -25, 0, 7)
CloseButton.BackgroundColor3 = Color3.fromRGB(100, 60, 255); CloseButton.Font = Enum.Font.GothamBold
CloseButton.Text = "X"; CloseButton.TextColor3 = Color3.fromRGB(255, 255, 255); CloseButton.TextSize = 12
CloseButton.AutoButtonColor = false
Instance.new("UICorner", CloseButton).CornerRadius = UDim.new(0, 5)

-- ФУНКЦИЯ СОЗДАНИЯ КНОПОК
local function createBtn(name, text, posY)
    local btnW = isMobile and 170 or 200
    local b = Instance.new("TextButton", MainFrame); b.Name = name
    b.Size = UDim2.new(0, btnW, 0, isMobile and 28 or 32)
    b.Position = UDim2.new(0.5, -btnW/2, 0, posY)
    b.BackgroundColor3 = Color3.fromRGB(40, 40, 45); b.Font = Enum.Font.GothamBold
    b.Text = text; b.TextColor3 = Color3.fromRGB(255, 255, 255); b.TextSize = isMobile and 10 or 11; b.AutoButtonColor = false
    buttonStates[name] = {active = false, activeColor = Color3.fromRGB(40, 40, 45), isHovered = false}
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 7)
    local bs = Instance.new("UIStroke", b); bs.Thickness = 1; bs.Color = Color3.fromRGB(60, 60, 70); bs.Transparency = 0.5
    b.MouseEnter:Connect(function() buttonStates[name].isHovered = true; b.BackgroundColor3 = buttonStates[name].active and buttonStates[name].activeColor or Color3.fromRGB(60, 60, 70); bs.Color = Color3.fromRGB(100, 60, 255); bs.Transparency = 0 end)
    b.MouseLeave:Connect(function() buttonStates[name].isHovered = false; b.BackgroundColor3 = buttonStates[name].active and buttonStates[name].activeColor or Color3.fromRGB(40, 40, 45); bs.Color = Color3.fromRGB(60, 60, 70); bs.Transparency = 0.5 end)
    return b
end

local btnStartY = isMobile and 42 or 46
local btnSpacing = isMobile and 33 or 35

local BtnEffects = createBtn("BtnEffects", "Remove Effects", btnStartY)
local BtnEnemies = createBtn("BtnEnemies", "Remove Enemies", btnStartY + btnSpacing)
local BtnGifts = createBtn("BtnGifts", "Highlight Gifts", btnStartY + btnSpacing*2)
local BtnFly = createBtn("BtnFly", "Safe Fly [" .. config.keys.fly .. "]", btnStartY + btnSpacing*3)
local BtnSaveBlock = createBtn("BtnSaveBlock", "Save Block [" .. config.keys.saveBlock .. "]", btnStartY + btnSpacing*4)
local BtnAutoFarm = createBtn("BtnAutoFarm", "Auto Farm [" .. config.keys.autoFarm .. "]", btnStartY + btnSpacing*5)

-- СТАТУС И ИНФО
local infoStartY = btnStartY + btnSpacing*6 + 5
local StatusLabel = Instance.new("TextLabel", MainFrame)
StatusLabel.Size = UDim2.new(0, isMobile and 170 or 200, 0, 22); StatusLabel.Position = UDim2.new(0.5, -(isMobile and 85 or 100), 0, infoStartY)
StatusLabel.BackgroundTransparency = 1; StatusLabel.Font = Enum.Font.Gotham; StatusLabel.Text = ""; StatusLabel.TextColor3 = Color3.fromRGB(0, 200, 200); StatusLabel.TextSize = 8; StatusLabel.TextWrapped = true

local InfoLabel2 = Instance.new("TextLabel", MainFrame)
InfoLabel2.Size = UDim2.new(0, isMobile and 170 or 200, 0, 13); InfoLabel2.Position = UDim2.new(0.5, -(isMobile and 85 or 100), 0, infoStartY + 23)
InfoLabel2.BackgroundTransparency = 1; InfoLabel2.Font = Enum.Font.GothamBold; InfoLabel2.Text = "Lvl: 1 | Ped: Ped1"; InfoLabel2.TextColor3 = Color3.fromRGB(255, 200, 100); InfoLabel2.TextSize = 8

local GiftCounter = Instance.new("TextLabel", MainFrame)
GiftCounter.Size = UDim2.new(0, isMobile and 170 or 200, 0, 13); GiftCounter.Position = UDim2.new(0.5, -(isMobile and 85 or 100), 0, infoStartY + 36)
GiftCounter.BackgroundTransparency = 1; GiftCounter.Font = Enum.Font.GothamBold; GiftCounter.Text = "Normal: 0 | Gold: 0"; GiftCounter.TextColor3 = Color3.fromRGB(0, 255, 100); GiftCounter.TextSize = 8

local TotalCounter = Instance.new("TextLabel", MainFrame)
TotalCounter.Size = UDim2.new(0, isMobile and 170 or 200, 0, 13); TotalCounter.Position = UDim2.new(0.5, -(isMobile and 85 or 100), 0, infoStartY + 49)
TotalCounter.BackgroundTransparency = 1; TotalCounter.Font = Enum.Font.Gotham; TotalCounter.Text = "Total: 0"; TotalCounter.TextColor3 = Color3.fromRGB(200, 200, 200); TotalCounter.TextSize = 8

local TimeLabel = Instance.new("TextLabel", MainFrame)
TimeLabel.Size = UDim2.new(0, isMobile and 170 or 200, 0, 13); TimeLabel.Position = UDim2.new(0.5, -(isMobile and 85 or 100), 0, infoStartY + 62)
TimeLabel.BackgroundTransparency = 1; TimeLabel.Font = Enum.Font.Gotham; TimeLabel.Text = "Run: 00:00"; TimeLabel.TextColor3 = Color3.fromRGB(180, 180, 180); TimeLabel.TextSize = 8

-- REJOIN ПАНЕЛЬ
local rejoinY = infoStartY + 80
local RejoinPanel = Instance.new("Frame", MainFrame)
RejoinPanel.Size = UDim2.new(0, isMobile and 170 or 200, 0, 28); RejoinPanel.Position = UDim2.new(0.5, -(isMobile and 85 or 100), 0, rejoinY)
RejoinPanel.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
Instance.new("UICorner", RejoinPanel).CornerRadius = UDim.new(0, 7)
Instance.new("UIStroke", RejoinPanel).Thickness = 1; RejoinPanel.UIStroke.Color = Color3.fromRGB(255, 100, 100); RejoinPanel.UIStroke.Transparency = 0.3
local RejoinLabel = Instance.new("TextLabel", RejoinPanel); RejoinLabel.Size = UDim2.new(0, 100, 1, 0); RejoinLabel.Position = UDim2.new(0, 8, 0, 0); RejoinLabel.BackgroundTransparency = 1; RejoinLabel.Font = Enum.Font.GothamBold; RejoinLabel.Text = "Rejoin at lvl:"; RejoinLabel.TextColor3 = Color3.fromRGB(255, 150, 150); RejoinLabel.TextSize = 9; RejoinLabel.TextXAlignment = Enum.TextXAlignment.Left
local RejoinTextBox = Instance.new("TextBox", RejoinPanel); RejoinTextBox.Size = UDim2.new(0, 35, 0, 18); RejoinTextBox.Position = UDim2.new(1, -42, 0.5, -9); RejoinTextBox.BackgroundColor3 = Color3.fromRGB(20, 20, 25); RejoinTextBox.Font = Enum.Font.GothamBold; RejoinTextBox.Text = tostring(config.rejoinLevel); RejoinTextBox.TextColor3 = Color3.fromRGB(255, 255, 255); RejoinTextBox.TextSize = 10
Instance.new("UICorner", RejoinTextBox).CornerRadius = UDim.new(0, 4)
RejoinTextBox.FocusLost:Connect(function() local n = tonumber(RejoinTextBox.Text); if n and n > 0 then config.rejoinLevel = n; saveSettings() else RejoinTextBox.Text = tostring(config.rejoinLevel) end end)

-- SPEED ПАНЕЛЬ
local SpeedPanel = Instance.new("Frame", MainFrame)
SpeedPanel.Size = UDim2.new(0, isMobile and 170 or 200, 0, 28); SpeedPanel.Position = UDim2.new(0.5, -(isMobile and 85 or 100), 0, rejoinY + 34)
SpeedPanel.BackgroundColor3 = Color3.fromRGB(35, 35, 40)
Instance.new("UICorner", SpeedPanel).CornerRadius = UDim.new(0, 7)
local SpeedLabel = Instance.new("TextLabel", SpeedPanel); SpeedLabel.Size = UDim2.new(0, 80, 1, 0); SpeedLabel.Position = UDim2.new(0, 8, 0, 0); SpeedLabel.BackgroundTransparency = 1; SpeedLabel.Font = Enum.Font.Gotham; SpeedLabel.Text = "Fly Speed:"; SpeedLabel.TextColor3 = Color3.fromRGB(180, 180, 180); SpeedLabel.TextSize = 10
local SpeedTextBox = Instance.new("TextBox", SpeedPanel); SpeedTextBox.Size = UDim2.new(0, 45, 0, 18); SpeedTextBox.Position = UDim2.new(1, -52, 0.5, -9); SpeedTextBox.BackgroundColor3 = Color3.fromRGB(25, 25, 30); SpeedTextBox.Font = Enum.Font.GothamBold; SpeedTextBox.Text = tostring(config.flySpeed); SpeedTextBox.TextColor3 = Color3.fromRGB(100, 60, 255); SpeedTextBox.TextSize = 10
Instance.new("UICorner", SpeedTextBox).CornerRadius = UDim.new(0, 5)
SpeedTextBox.FocusLost:Connect(function() local n = tonumber(SpeedTextBox.Text); if n and n > 0 then config.flySpeed = n; saveSettings() else SpeedTextBox.Text = tostring(config.flySpeed) end end)

local BtnEditGui = createBtn("BtnEditGui", "Change Hotkeys", rejoinY + 68)
BtnEditGui.TextSize = isMobile and 10 or 11
buttonStates["BtnEditGui"] = {active = false, activeColor = Color3.fromRGB(40, 40, 45), isHovered = false}

local InfoPanel = Instance.new("Frame", MainFrame)
InfoPanel.Size = UDim2.new(0, isMobile and 170 or 200, 0, 18); InfoPanel.Position = UDim2.new(0.5, -(isMobile and 85 or 100), 0, rejoinY + 105)
InfoPanel.BackgroundTransparency = 1
local InfoLabel = Instance.new("TextLabel", InfoPanel); InfoLabel.Size = UDim2.new(1, 0, 1, 0); InfoLabel.BackgroundTransparency = 1; InfoLabel.Font = Enum.Font.Gotham; InfoLabel.Text = "END - Destroy | RShift - Hide"; InfoLabel.TextColor3 = Color3.fromRGB(120, 120, 120); InfoLabel.TextSize = 8

-- ============================================
-- МОБИЛЬНЫЕ КНОПКИ БЫСТРОГО ДОСТУПА (НЕ ПРЯЧУТСЯ)
-- ============================================
local MobileButtons = Instance.new("ScreenGui"); MobileButtons.Name = "MobileButtons"; MobileButtons.Visible = isMobile
pcall(function() MobileButtons.Parent = (gethui and gethui()) or CoreGui end)

local function createMobileBtn(name, text, posY, color)
    local b = Instance.new("TextButton", MobileButtons); b.Name = name
    b.Size = UDim2.new(0, 55, 0, 30); b.Position = UDim2.new(1, -65, 0, posY)
    b.BackgroundColor3 = color; b.Font = Enum.Font.GothamBold; b.Text = text
    b.TextColor3 = Color3.fromRGB(255, 255, 255); b.TextSize = 9; b.AutoButtonColor = false
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
    Instance.new("UIStroke", b).Thickness = 1; b.UIStroke.Color = Color3.fromRGB(255, 255, 255); b.UIStroke.Transparency = 0.5
    return b
end

local MBtnFly = createMobileBtn("MBtnFly", "FLY", 10, Color3.fromRGB(230, 130, 0))
local MBtnSave = createMobileBtn("MBtnSave", "SAVE", 45, Color3.fromRGB(140, 0, 200))
local MBtnFarm = createMobileBtn("MBtnFarm", "FARM", 80, Color3.fromRGB(0, 180, 180))
local MBtnHide = createMobileBtn("MBtnHide", "HIDE", 115, Color3.fromRGB(80, 80, 90))

-- ОБРАБОТЧИКИ МОБИЛЬНЫХ КНОПОК
MBtnFly.MouseButton1Click:Connect(function()
    if isScriptDestroyed or isPlayerDetected then return end
    config.states.fly = not config.states.fly
    MBtnFly.BackgroundColor3 = config.states.fly and Color3.fromRGB(255, 180, 0) or Color3.fromRGB(230, 130, 0)
    updateBtnVisuals()
end)

MBtnSave.MouseButton1Click:Connect(function()
    if isScriptDestroyed or isPlayerDetected then return end
    config.states.saveBlock = not config.states.saveBlock
    MBtnSave.BackgroundColor3 = config.states.saveBlock and Color3.fromRGB(200, 0, 255) or Color3.fromRGB(140, 0, 200)
    updateBtnVisuals()
end)

MBtnFarm.MouseButton1Click:Connect(function()
    if isScriptDestroyed or isPlayerDetected then return end
    if not config.states.autoFarm then
        if not config.states.gifts then showHighlightWarning(); return end
        config.states.autoFarm = true; farmState = "CHECK"; farmTimer = 0; ped2ClickCount = 0; lobbyPhase = 0
        lastRefreshTime = 0; avoidTarget = nil; giftCacheNeedsSort = true
        gameStartTime = os.clock(); currentLevel = 1; levelStartTime = os.clock()
        lastRejoinLevel = 0; selectedPed = selectRandomPed()
    else
        config.states.autoFarm = false; StatusLabel.Text = ""; farmState = "CHECK"; lobbyPhase = 0; removeTracer(); collectingActive = false
    end
    MBtnFarm.BackgroundColor3 = config.states.autoFarm and Color3.fromRGB(0, 255, 200) or Color3.fromRGB(0, 180, 180)
    updateBtnVisuals()
end)

MBtnHide.MouseButton1Click:Connect(function()
    MainFrame.Visible = not MainFrame.Visible
    MBtnHide.Text = MainFrame.Visible and "HIDE" or "SHOW"
end)

-- СКРЫТИЕ ГЛАВНОГО МЕНЮ (только мобильные)
HideButton.MouseButton1Click:Connect(function()
    MainFrame.Visible = not MainFrame.Visible
end)

-- ============================================
-- ESP + КЭШ
-- ============================================
local function isGiftPart(obj)
    if not obj:IsA("MeshPart") then return false end
    if obj.Name ~= "Gift" then return false end
    if obj.Transparency >= 0.9 then return false end
    local itemPools = Workspace:FindFirstChild("Item_Pools")
    if not itemPools then return false end
    return obj:IsDescendantOf(itemPools)
end

local function isGoldGift(obj)
    if not obj:IsA("MeshPart") then return false end
    if obj.Name ~= "Gift" then return false end
    if obj.Transparency >= 0.9 then return false end
    local parent = obj.Parent; if not parent then return false end
    return parent.Name == "GoldenGift"
end

local function addEsp(obj)
    if not obj or obj:FindFirstChild("NullscapeESP") then return end
    local box = Instance.new("BoxHandleAdornment"); box.Name = "NullscapeESP"
    box.Size = obj.Size + Vector3.new(0.1, 0.1, 0.1)
    box.Color3 = isGoldGift(obj) and Color3.fromRGB(255, 215, 0) or Color3.fromRGB(0, 255, 100)
    box.Transparency = 0.5; box.AlwaysOnTop = true; box.ZIndex = 10; box.Adornee = obj; box.Parent = obj
end

local function removeEsp(obj)
    if obj then local box = obj:FindFirstChild("NullscapeESP"); if box then box:Destroy() end end
end

local function refreshGiftCache()
    activeGifts = {}; giftList = {}; currentGiftIndex = 1; giftCacheNeedsSort = true
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if isGiftPart(obj) then
            if not isGoldGift(obj) then activeGifts[obj] = true end
            if espEnabled then addEsp(obj) end
        end
    end
end

local function enableEsp() espEnabled = true; refreshGiftCache()
    Workspace.DescendantAdded:Connect(function(obj) if espEnabled and isGiftPart(obj) then addEsp(obj); if not isGoldGift(obj) then activeGifts[obj] = true; giftCacheNeedsSort = true end end end)
    Workspace.DescendantRemoving:Connect(function(obj) if isGiftPart(obj) then removeEsp(obj); activeGifts[obj] = nil; giftCacheNeedsSort = true end end)
end

local function disableEsp() espEnabled = false; for mesh, _ in pairs(activeGifts) do local box = mesh:FindFirstChild("NullscapeESP"); if box then box:Destroy() end end; activeGifts = {}; giftList = {}; currentGiftIndex = 1 end

-- ТРЕЙСЕР
local function createTracerOnce()
    if tracerBeam then return end
    tracerBeam = Instance.new("Beam"); tracerBeam.Name = "NullscapeTracer"; tracerBeam.Color = ColorSequence.new(Color3.fromRGB(0, 255, 0)); tracerBeam.Transparency = NumberSequence.new(0.7)
    tracerBeam.Width0 = 0.3; tracerBeam.Width1 = 0.3; tracerBeam.FaceCamera = true; tracerBeam.Parent = Workspace
    tracerAtt0 = Instance.new("Attachment"); tracerAtt0.Name = "TracerAtt0"
    tracerAtt1 = Instance.new("Attachment"); tracerAtt1.Name = "TracerAtt1"; tracerAtt1.Parent = Workspace.Terrain
    tracerBeam.Attachment0 = tracerAtt0; tracerBeam.Attachment1 = tracerAtt1
end
local function updateTracer(p) createTracerOnce(); local h = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart"); if h then tracerAtt0.Parent = h; tracerAtt1.Position = p end end
local function removeTracer() if tracerBeam then tracerBeam:Destroy(); tracerBeam = nil end; if tracerAtt0 then tracerAtt0:Destroy(); tracerAtt0 = nil end; if tracerAtt1 then tracerAtt1:Destroy(); tracerAtt1 = nil end end

-- КЭШ
local function sortGiftsIfNeeded()
    if not giftCacheNeedsSort then return end; giftCacheNeedsSort = false
    local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart"); if not hrp then giftList = {}; return end
    local validGifts = {}
    for mesh, _ in pairs(activeGifts) do
        if mesh and mesh.Parent and mesh:IsA("MeshPart") and mesh.Transparency < 0.9 and mesh.Position.Y > -100 then
            local dist = (mesh.Position - hrp.Position).Magnitude; if dist < 500 then table.insert(validGifts, {obj = mesh, dist = dist}) end
        else activeGifts[mesh] = nil end
    end; table.sort(validGifts, function(a, b) return a.dist < b.dist end)
    giftList = {}; for _, g in ipairs(validGifts) do table.insert(giftList, g.obj) end; currentGiftIndex = 1
end

local function getCurrentGift()
    sortGiftsIfNeeded(); if #giftList == 0 then return nil end
    local gift = giftList[1]
    if blacklistedGifts[gift] then if os.clock() - blacklistedGifts[gift] < 30 then return nil else blacklistedGifts[gift] = nil end end
    if gift and gift.Parent and gift:IsA("MeshPart") and gift.Transparency < 0.9 and gift.Position.Y > -100 then return gift end
    activeGifts[gift] = nil; giftCacheNeedsSort = true; return getCurrentGift()
end
local function moveToNextGift() giftCacheNeedsSort = true; currentGiftIndex = 1 end

-- ФУНКЦИИ
local function getSpawnTarget()
    local spawn = Workspace:FindFirstChild("Spawn"); if spawn then local att = spawn:FindFirstChild("Attachment1"); if att and att:IsA("Attachment") then return att.WorldPosition end end
    local sd = Workspace:FindFirstChild("SpawnDecal"); if sd and sd:IsA("BasePart") then return sd.Position end
    if spawn and spawn:IsA("BasePart") then return spawn.Position end; return nil
end

local function findPedestal(pedName)
    local lobby = Workspace:FindFirstChild("Lobby"); if lobby then local shop = lobby:FindFirstChild("LobbyShopPedestals")
        if shop then for _, c in pairs(shop:GetChildren()) do if c.Name == pedName and c:IsA("MeshPart") then return c end end end
    end; return nil
end

local function isLevelActive() local p1 = findPedestal("Ped1"); local p2 = findPedestal("Ped2"); return (not p1 or not p2) or (p1.Transparency >= 0.9 and p2.Transparency >= 0.9) end

local function selectRandomPed()
    local peds = {}; if findPedestal("Ped1") then table.insert(peds, "Ped1") end; if findPedestal("Ped3") then table.insert(peds, "Ped3") end
    if #peds == 0 then return "Ped1" end; selectedPed = peds[math.random(1, #peds)]; return selectedPed
end

local function getTripmineRadius(mine) local s = mine.Size; local m = math.max(s.X, s.Y, s.Z); if m > 5 then return m * 0.8 elseif m > 3 then return m * 0.6 else return TRIPMINE_BASE_RADIUS end end
local function closestPointOnSegment(A, B, P) local AB = B - A; local AP = P - A; local t = AB:Dot(AP) / AB:Dot(AB); t = math.clamp(t, 0, 1); return A + AB * t end

local function checkTripmines(targetPos)
    local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart"); if not hrp then return targetPos end
    local myPos = hrp.Position; local now = os.clock()
    if now - lastTripmineScan > 0.3 then lastTripmineScan = now; cachedTripmines = {}
        for _, obj in pairs(Workspace:GetDescendants()) do if obj:IsA("MeshPart") and obj.Name == "Tripmine" and obj.Parent then table.insert(cachedTripmines, {obj = obj, radius = getTripmineRadius(obj)}) end end
    end
    for _, d in ipairs(cachedTripmines) do if d.obj.Parent and (d.obj.Position - myPos).Magnitude < d.radius then avoidTarget = myPos + Vector3.new(0, math.max(15, d.radius * 3), 0); return avoidTarget end end
    for _, d in ipairs(cachedTripmines) do if d.obj.Parent then local cp = closestPointOnSegment(myPos, targetPos, d.obj.Position); if (d.obj.Position - cp).Magnitude < d.radius then avoidTarget = myPos + Vector3.new(0, math.max(20, d.radius * 4), 0); return avoidTarget end end end
    if avoidTarget and (avoidTarget - myPos).Magnitude < 3 then avoidTarget = nil end; return targetPos
end

local function rejoinGame() task.delay(0.5, function() pcall(function() TeleportService:Teleport(game.PlaceId, LocalPlayer) end) end) end

local function checkLevelProgress()
    if isLevelActive() then if os.clock() - levelStartTime > 45 + (currentLevel * 5) then currentLevel = currentLevel + 1; levelStartTime = os.clock() end
    else levelStartTime = os.clock() end
end

local collectingActive = false
local function tryCollect()
    if collectingActive then return end; collectingActive = true
    if isMobile then pcall(function() VirtualInputManager:SendMouseButtonEvent(0, 0, 0, true, game, 1); task.wait(0.05); VirtualInputManager:SendMouseButtonEvent(0, 0, 0, false, game, 1) end)
    else pcall(function() VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.F, false, nil); task.wait(0.05); VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.F, false, nil) end) end
    task.delay(0.8, function() collectingActive = false; giftCacheNeedsSort = true; totalGiftsCollected = totalGiftsCollected + 1 end)
end

local function updateBtnVisuals()
    if isScriptDestroyed or isPlayerDetected then return end
    local function sc(btn, name, active, color)
        buttonStates[name].active = active; buttonStates[name].activeColor = color
        btn.BackgroundColor3 = buttonStates[name].isHovered and (active and color or Color3.fromRGB(60, 60, 70)) or (active and color or Color3.fromRGB(40, 40, 45))
    end
    sc(BtnEffects, "BtnEffects", config.states.effects, Color3.fromRGB(0, 180, 100))
    sc(BtnEnemies, "BtnEnemies", config.states.enemies, Color3.fromRGB(100, 60, 255))
    sc(BtnGifts, "BtnGifts", config.states.gifts, Color3.fromRGB(0, 130, 255))
    sc(BtnFly, "BtnFly", config.states.fly, Color3.fromRGB(230, 130, 0))
    sc(BtnSaveBlock, "BtnSaveBlock", config.states.saveBlock, Color3.fromRGB(140, 0, 200))
    sc(BtnAutoFarm, "BtnAutoFarm", config.states.autoFarm, Color3.fromRGB(0, 200, 200))
    BtnFly.Text = "Safe Fly [" .. config.keys.fly .. "]"; BtnSaveBlock.Text = "Save Block [" .. config.keys.saveBlock .. "]"
    BtnAutoFarm.Text = config.states.autoFarm and "Auto Farm: ON [" .. config.keys.autoFarm .. "]" or "Auto Farm [" .. config.keys.autoFarm .. "]"
end

local function selfDestroyScript()
    if isScriptDestroyed then return end; isScriptDestroyed = true
    for k, _ in pairs(config.states) do config.states[k] = false end; disableEsp(); removeTracer()
    pcall(function() Lighting.Brightness = originalLighting.Brightness; Lighting.FogColor = originalLighting.FogColor; Lighting.FogEnd = originalLighting.FogEnd; Lighting.FogStart = originalLighting.FogStart; Lighting.GlobalShadows = originalLighting.GlobalShadows; Lighting.Ambient = originalLighting.Ambient; Lighting.OutdoorAmbient = originalLighting.OutdoorAmbient end)
    if bodyVelocity then pcall(function() bodyVelocity:Destroy() end); bodyVelocity = nil end; ScreenGui:Destroy(); if MobileButtons then MobileButtons:Destroy() end
end

local function removeEnemies() pcall(function() local f = Workspace:FindFirstChild("Enemies"); if f then for _, e in pairs(f:GetChildren()) do pcall(function() e:Destroy() end) end end end) end

local function handleFuncButtonClick(fType, btnObj)
    if isScriptDestroyed or isPlayerDetected then return end
    if editModeActive then bindingTarget = fType; btnObj.Text = "Press any key..."; BtnEditGui.Text = "Setting key..."
    else
        if fType == "effects" then config.states.effects = not config.states.effects
            if not config.states.effects then pcall(function() Lighting.Brightness = originalLighting.Brightness; Lighting.FogColor = originalLighting.FogColor; Lighting.FogEnd = originalLighting.FogEnd; Lighting.FogStart = originalLighting.FogStart; Lighting.GlobalShadows = originalLighting.GlobalShadows; Lighting.Ambient = originalLighting.Ambient; Lighting.OutdoorAmbient = originalLighting.OutdoorAmbient end) end
        elseif fType == "enemies" then config.states.enemies = not config.states.enemies; if config.states.enemies then removeEnemies() end
        elseif fType == "gifts" then config.states.gifts = not config.states.gifts
            if config.states.gifts then enableEsp() else disableEsp() end
            if not config.states.gifts and config.states.autoFarm then config.states.autoFarm = false; StatusLabel.Text = ""; farmState = "CHECK"; lobbyPhase = 0; removeTracer() end
        elseif fType == "fly" then config.states.fly = not config.states.fly; if not config.states.fly and bodyVelocity then pcall(function() bodyVelocity:Destroy() end); bodyVelocity = nil end
        elseif fType == "saveBlock" then config.states.saveBlock = not config.states.saveBlock
        elseif fType == "autoFarm" then
            if not config.states.autoFarm then 
                if not config.states.gifts then showHighlightWarning(); return end
                config.states.autoFarm = true; farmState = "CHECK"; farmTimer = 0; ped2ClickCount = 0; lobbyPhase = 0
                lastRefreshTime = 0; avoidTarget = nil; giftCacheNeedsSort = true
                gameStartTime = os.clock(); currentLevel = 1; levelStartTime = os.clock()
                lastRejoinLevel = 0; selectedPed = selectRandomPed()
            else config.states.autoFarm = false; StatusLabel.Text = ""; farmState = "CHECK"; lobbyPhase = 0; removeTracer(); collectingActive = false end
        end; updateBtnVisuals()
    end
end

-- ОБРАБОТЧИКИ
CloseButton.MouseButton1Click:Connect(function() showCloseConfirmation() end)
BtnEffects.MouseButton1Click:Connect(function() handleFuncButtonClick("effects", BtnEffects) end)
BtnEnemies.MouseButton1Click:Connect(function() handleFuncButtonClick("enemies", BtnEnemies) end)
BtnGifts.MouseButton1Click:Connect(function() handleFuncButtonClick("gifts", BtnGifts) end)
BtnFly.MouseButton1Click:Connect(function() handleFuncButtonClick("fly", BtnFly) end)
BtnSaveBlock.MouseButton1Click:Connect(function() handleFuncButtonClick("saveBlock", BtnSaveBlock) end)
BtnAutoFarm.MouseButton1Click:Connect(function() handleFuncButtonClick("autoFarm", BtnAutoFarm) end)

BtnEditGui.MouseButton1Click:Connect(function()
    if isScriptDestroyed or isPlayerDetected then return end
    if editModeActive then editModeActive = false; bindingTarget = nil; BtnEditGui.Text = "Change Hotkeys"; BtnEditGui.BackgroundColor3 = Color3.fromRGB(40, 40, 45)
    else editModeActive = true; BtnEditGui.Text = "Select button to rebind..."; BtnEditGui.BackgroundColor3 = Color3.fromRGB(100, 50, 0) end
end)

UserInputService.InputBegan:Connect(function(i, g) if not g and i.KeyCode == Enum.KeyCode.End then selfDestroyScript() end end)
UserInputService.InputBegan:Connect(function(i, g) if g or isScriptDestroyed or isPlayerDetected then return end; if i.KeyCode == Enum.KeyCode.RightShift then MainFrame.Visible = not MainFrame.Visible end end)
SpeedTextBox.FocusLost:Connect(function() if not isScriptDestroyed then local n = tonumber(SpeedTextBox.Text); if n then config.flySpeed = n; saveSettings() else SpeedTextBox.Text = tostring(config.flySpeed) end end end)

UserInputService.InputBegan:Connect(function(input, gpe)
    if gpe or isScriptDestroyed or isPlayerDetected then return end
    if editModeActive and bindingTarget and input.UserInputType == Enum.UserInputType.Keyboard then
        local k = input.KeyCode.Name; if k ~= "RightShift" and k ~= "Unknown" and k ~= "End" then config.keys[bindingTarget] = k; editModeActive = false; bindingTarget = nil; BtnEditGui.Text = "Change Hotkeys"; BtnEditGui.BackgroundColor3 = Color3.fromRGB(40, 40, 45); saveSettings(); updateBtnVisuals() end; return
    end
    if input.KeyCode.Name == config.keys.autoFarm then
        if not config.states.autoFarm then if not config.states.gifts then showHighlightWarning(); return end; config.states.autoFarm = true; farmState = "CHECK"; farmTimer = 0; ped2ClickCount = 0; lobbyPhase = 0; lastRefreshTime = 0; avoidTarget = nil; giftCacheNeedsSort = true; gameStartTime = os.clock(); currentLevel = 1; levelStartTime = os.clock(); lastRejoinLevel = 0; selectedPed = selectRandomPed()
        else config.states.autoFarm = false; StatusLabel.Text = ""; farmState = "CHECK"; lobbyPhase = 0; removeTracer(); collectingActive = false end; updateBtnVisuals(); return
    end
    if input.KeyCode.Name == config.keys.saveBlock and config.states.saveBlock then pcall(function() local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        if hrp then local plat = Instance.new("Part"); plat.Size = Vector3.new(8, 0.6, 8); plat.CFrame = hrp.CFrame - Vector3.new(0, 3.3, 0); plat.Transparency = 0.4; plat.Color = Color3.fromRGB(0, 255, 150); plat.Material = Enum.Material.Neon; plat.Anchored = true; plat.CanCollide = true
            local f = Workspace:FindFirstChild("LocalVisuals") or Instance.new("Folder"); f.Name = "LocalVisuals"; f.Parent = Workspace; plat.Parent = f
            TweenService:Create(plat, TweenInfo.new(1.2), {CFrame = plat.CFrame + Vector3.new(0, 40, 0)}):Play(); task.delay(1.5, function() if plat then pcall(function() plat:Destroy() end) end end) end end)
    end
end)

local PlayerAddedConnection = Players.PlayerAdded:Connect(function()
    isPlayerDetected = true; for k, _ in pairs(config.states) do config.states[k] = false end; MainFrame.Visible = false
    disableEsp(); if bodyVelocity then pcall(function() bodyVelocity:Destroy() end); bodyVelocity = nil end; updateBtnVisuals(); removeTracer(); collectingActive = false
    if PlayerAddedConnection then PlayerAddedConnection:Disconnect() end
end)

-- ============================================
-- ИГРОВОЙ ЦИКЛ
-- ============================================
RunService.Heartbeat:Connect(function()
    if isScriptDestroyed then return end
    pcall(function()
        local char = LocalPlayer.Character; local hrp = char and char:FindFirstChild("HumanoidRootPart"); local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not hrp or not hum then if bodyVelocity then pcall(function() bodyVelocity:Destroy() end); bodyVelocity = nil end; return end
        if hrp.Position.Y < -50 then if bodyVelocity then bodyVelocity.Velocity = Vector3.new(0, 200, 0) end; return end
        if stuckTimer > 180 then if bodyVelocity then bodyVelocity.Velocity = Vector3.new(0, 100, 0) end; stuckTimer = 0; return end
        
        local flyActive = config.states.fly and (isMobile or UserInputService:IsKeyDown(Enum.KeyCode[config.keys.fly]))
        local farmActive = config.states.autoFarm
        
        if not flyActive and not farmActive then if bodyVelocity then pcall(function() bodyVelocity:Destroy() end); bodyVelocity = nil end; stuckTimer = 0; return end
        
        if not bodyVelocity or bodyVelocity.Parent ~= hrp then if bodyVelocity then pcall(function() bodyVelocity:Destroy() end) end; bodyVelocity = Instance.new("BodyVelocity"); bodyVelocity.MaxForce = Vector3.new(500000, 500000, 500000); bodyVelocity.Velocity = Vector3.new(0, 0, 0); bodyVelocity.Parent = hrp end
        
        for _, obj in pairs(Workspace:GetDescendants()) do if obj:IsA("Part") and obj.Name == "KillVoid" and (obj.Position - hrp.Position).Magnitude < 20 then bodyVelocity.Velocity = Vector3.new(0, 300, 0); return end end
        
        if farmActive then
            local now = os.clock(); if now - lastRefreshTime > 0.5 then lastRefreshTime = now; refreshGiftCache(); giftCacheNeedsSort = true end
            checkLevelProgress()
            if currentLevel >= config.rejoinLevel and currentLevel > lastRejoinLevel then lastRejoinLevel = currentLevel; rejoinGame(); return end
            local levelActive = isLevelActive()
            
            if levelActive then
                local gift = getCurrentGift(); local targetPos = nil
                if avoidTarget then targetPos = avoidTarget elseif gift then targetPos = gift.Position
                else local sp = Workspace:FindFirstChild("Spawn"); if sp and sp:IsA("BasePart") then targetPos = sp.Position + Vector3.new(0, 30, 0) else targetPos = getSpawnTarget(); if targetPos then targetPos = targetPos + Vector3.new(0, 30, 0) end end end
                
                if targetPos then
                    targetPos = checkTripmines(targetPos); local dir = targetPos - hrp.Position; local dist = dir.Magnitude; updateTracer(targetPos); hrp.CFrame = CFrame.lookAt(hrp.Position, targetPos)
                    local speed = 80; if gift and not avoidTarget then if dist > 30 then speed = 120 elseif dist > 15 then speed = 100 elseif dist > 8 then speed = 70 else speed = 30; tryCollect() end elseif avoidTarget then speed = 60 else speed = 50 end
                    if dist > 1 then bodyVelocity.Velocity = (dir / dist) * speed else bodyVelocity.Velocity = Vector3.new(0, 0, 0); if gift then tryCollect() end end
                    if gift then if lastGiftTarget == gift then stuckTimer = stuckTimer + 1 else stuckTimer = 0; lastGiftTarget = gift end else stuckTimer = 0; lastGiftTarget = nil end
                    local nc = #giftList; local gc = 0; for _, obj in pairs(Workspace:GetDescendants()) do if isGoldGift(obj) then gc = gc + 1 end end
                    GiftCounter.Text = "Normal: " .. nc .. " | Gold: " .. gc; TotalCounter.Text = "Total: " .. totalGiftsCollected; TimeLabel.Text = "Run: " .. string.format("%02d:%02d", math.floor((os.clock()-gameStartTime)/60), math.floor((os.clock()-gameStartTime)%60))
                end; InfoLabel2.Text = "Lvl: " .. currentLevel .. " | " .. selectedPed
            else
                removeTracer(); stuckTimer = 0; lastGiftTarget = nil; avoidTarget = nil; GiftCounter.Text = "Normal: 0 | Gold: 0"
                if lobbyPhase == 0 then local ped = findPedestal(selectedPed)
                    if ped then updateTracer(ped.Position); local d = ped.Position - hrp.Position; local dist = d.Magnitude
                        if dist > 0.01 then hrp.CFrame = CFrame.lookAt(hrp.Position, ped.Position); bodyVelocity.Velocity = (d / dist) * 40 end
                        if dist < 6 then farmTimer = farmTimer + 1; tryCollect(); StatusLabel.Text = "LOBBY: " .. selectedPed .. "[" .. farmTimer .. "/15]"
                            if farmTimer >= 15 then if math.random() > 0.3 then lobbyPhase = 2; farmTimer = 0 else selectedPed = "Ped2"; lobbyPhase = 1; farmTimer = 0; ped2ClickCount = 0 end end end
                    else StatusLabel.Text = "No " .. selectedPed; bodyVelocity.Velocity = Vector3.new(0, 0, 0) end
                elseif lobbyPhase == 1 then local ped2 = findPedestal("Ped2")
                    if ped2 then updateTracer(ped2.Position); local d = ped2.Position - hrp.Position; local dist = d.Magnitude
                        if dist > 0.01 then hrp.CFrame = CFrame.lookAt(hrp.Position, ped2.Position); bodyVelocity.Velocity = (d / dist) * 40 end
                        if dist < 6 then ped2ClickCount = ped2ClickCount + 1; tryCollect(); StatusLabel.Text = "LOBBY: Ped2[" .. ped2ClickCount .. "/3]"
                            if ped2ClickCount >= 3 then lobbyPhase = 2; farmTimer = 0 end end
                    else StatusLabel.Text = "No Ped2"; bodyVelocity.Velocity = Vector3.new(0, 0, 0) end
                elseif lobbyPhase == 2 then bodyVelocity.Velocity = Vector3.new(0, 0, 0); farmTimer = farmTimer + 1
                    if isLevelActive() then lobbyPhase = 0; farmTimer = 0; lastRefreshTime = 0; levelStartTime = os.clock(); selectedPed = selectRandomPed(); StatusLabel.Text = "LEVEL " .. currentLevel .. "!"
                    elseif farmTimer > 50 then lobbyPhase = 0; farmTimer = 0; StatusLabel.Text = "Retry" else StatusLabel.Text = "Wait[" .. farmTimer .. "/50s]" end end
            end
        elseif flyActive then removeTracer(); bodyVelocity.Velocity = hum.MoveDirection.Magnitude > 0 and hum.MoveDirection * 30 or Vector3.new(0, 0, 0) end
    end)
end)

task.spawn(function() while not isScriptDestroyed do task.wait(0.5); pcall(function() if config.states.effects then Lighting.Brightness = 3; Lighting.GlobalShadows = true; Lighting.FogColor = Color3.fromRGB(0, 0, 0); Lighting.FogEnd = 1000000000; Lighting.FogStart = 100 end; if config.states.enemies then removeEnemies() end end) end end)

updateBtnVisuals()
print("[Nullscape] " .. (isMobile and "MOBILE" : "PC") .. " READY | Mobile buttons: " .. (isMobile and "YES" : "NO"))
