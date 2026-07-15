-- [[ BFmenuBF v5.0 - ULTRA LIGHT & STABLE FOR MOBILE ]] --

-- Очистка старых версий
if game:GetService("CoreGui"):FindFirstChild("BF_Mobile_Gui") then
    game:GetService("CoreGui"):FindFirstChild("BF_Mobile_Gui"):Destroy()
end

-- Переменные
_G.AutoFarm = false
_G.AutoChests = false
_G.AutoStats = false
_G.SelectedStat = "Melee"
_G.WeaponType = "Melee" -- Melee, Sword, Fruit
_G.FruitEsp = false
_G.PvpTarget = ""
_G.AimActive = false

local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local VirtualUser = game:GetService("VirtualUser")

-- Определение текущего моря
local CurrentSea = 1
if game.PlaceId == 2753915549 then CurrentSea = 1
elseif game.PlaceId == 4442272183 then CurrentSea = 2
elseif game.PlaceId == 7449423635 then CurrentSea = 3 end

-- База квестов
local QuestDatabase = {
    [1] = {
        {Level = 1, NPC = "Bandit Recruiter", Target = "Bandit", QuestName = "Bandits", QuestId = 1, QuestPos = Vector3.new(1059, 16, 1550), SpawnPos = Vector3.new(1060, 15, 1500)},
        {Level = 10, NPC = "Monkey Quest Giver", Target = "Monkey", QuestName = "Monkeys", QuestId = 1, QuestPos = Vector3.new(-1600, 37, 150), SpawnPos = Vector3.new(-1620, 40, 120)},
        {Level = 15, NPC = "Monkey Quest Giver", Target = "Gorilla", QuestName = "Gorillas", QuestId = 2, QuestPos = Vector3.new(-1600, 37, 150), SpawnPos = Vector3.new(-1200, 15, -450)},
        {Level = 30, NPC = "Pirate Quest Giver", Target = "Pirate", QuestName = "Pirates", QuestId = 1, QuestPos = Vector3.new(-1141, 4, 3825), SpawnPos = Vector3.new(-1200, 10, 3900)},
    },
    [2] = {
        {Level = 700, NPC = "Quest Giver", Target = "Raider", QuestName = "Raiders", QuestId = 1, QuestPos = Vector3.new(-426, 7, 1823), SpawnPos = Vector3.new(-500, 10, 1900)},
    },
    [3] = {
        {Level = 1500, NPC = "Quest Giver", Target = "Pirate Millionaire", QuestName = "PirateMillionaire", QuestId = 1, QuestPos = Vector3.new(-285, 7, 5320), SpawnPos = Vector3.new(-300, 10, 5400)},
    }
}

-- Поиск квеста
local function GetCurrentQuest()
    local myLevel = LocalPlayer.Data.Level.Value
    local seaSet = QuestDatabase[CurrentSea] or QuestDatabase[1]
    local best = seaSet[1]
    for _, q in ipairs(seaSet) do
        if myLevel >= q.Level then best = q end
    end
    return best
end

-- Безопасный телепорт (Без киков)
local function SafeTeleport(targetPos)
    local char = LocalPlayer.Character
    if char and char:FindFirstChild("HumanoidRootPart") then
        local hrp = char.HumanoidRootPart
        local dist = (hrp.Position - targetPos).Magnitude
        if dist > 150 then
            local tween = TweenService:Create(hrp, TweenInfo.new(dist / 250, Enum.EasingStyle.Linear), {CFrame = CFrame.new(targetPos)})
            tween:Play()
            tween.Completed:Wait()
        else
            hrp.CFrame = CFrame.new(targetPos)
        end
    end
end

-- Авто-кликер
local function Attack()
    VirtualUser:CaptureController()
    VirtualUser:ClickButton1(Vector2.new(50, 50))
end

-- Экипировка оружия
local function EquipWeapon()
    local char = LocalPlayer.Character
    if char then
        local tool = char:FindFirstChildOfClass("Tool")
        if not tool then
            for _, t in pairs(LocalPlayer.Backpack:GetChildren()) do
                if t:IsA("Tool") then
                    if _G.WeaponType == "Melee" and (t.ToolTip == "Melee" or t.Name:find("Style") or t.Name:find("Combat")) then
                        char.Humanoid:EquipTool(t)
                        break
                    elseif _G.WeaponType == "Sword" and t.ToolTip == "Sword" then
                        char.Humanoid:EquipTool(t)
                        break
                    elseif _G.WeaponType == "Fruit" and t.ToolTip == "Blox Fruit" then
                        char.Humanoid:EquipTool(t)
                        break
                    end
                end
            end
        end
    end
end

-- Невидимая платформа под ногами, чтобы не падать
local Platform = Instance.new("Part")
Platform.Size = Vector3.new(10, 1, 10)
Platform.Transparency = 1
Platform.Anchored = true
Platform.Parent = workspace

RunService.Heartbeat:Connect(function()
    local char = LocalPlayer.Character
    if char and char:FindFirstChild("HumanoidRootPart") then
        if _G.AutoFarm or _G.AutoChests then
            -- Выключаем коллизию мобов
            for _, v in pairs(char:GetDescendants()) do
                if v:IsA("BasePart") then v.CanCollide = false end
            end
            Platform.CFrame = char.HumanoidRootPart.CFrame * CFrame.new(0, -3.5, 0)
        else
            Platform.CFrame = CFrame.new(0, -9999, 0)
        end
    end
end)

-- --- ЦИКЛ АВТОФАРМА МОБОВ ---
spawn(function()
    while task.wait(0.1) do
        if _G.AutoFarm then
            pcall(function()
                local q = GetCurrentQuest()
                local char = LocalPlayer.Character
                if not char or not char:FindFirstChild("HumanoidRootPart") then return end
                
                local hasQuest = LocalPlayer.PlayerGui.Main:FindFirstChild("Quest") and LocalPlayer.PlayerGui.Main.Quest.Visible
                
                if not hasQuest then
                    -- Летим к NPC и берем квест напрямую через Remote
                    SafeTeleport(q.QuestPos)
                    task.wait(0.5)
                    ReplicatedStorage.Remotes.CommF_:InvokeServer("StartQuest", q.QuestName, q.QuestId)
                else
                    -- Ищем моба
                    local enemy = nil
                    for _, m in pairs(workspace.Enemies:GetChildren()) do
                        if m.Name == q.Target and m:FindFirstChild("Humanoid") and m.Humanoid.Health > 0 then
                            enemy = m
                            break
                        end
                    end
                    
                    if enemy and enemy:FindFirstChild("HumanoidRootPart") then
                        -- Встаем НАД мобом на безопасную высоту 20 studs
                        char.HumanoidRootPart.CFrame = enemy.HumanoidRootPart.CFrame * CFrame.new(0, 20, 0)
                        EquipWeapon()
                        Attack()
                    else
                        -- Мобов нет - летим на точку их спавна
                        SafeTeleport(q.SpawnPos)
                    end
                end
            end)
        end
    end
end)

-- --- УМНАЯ ОЧЕРЕДЬ СБОРА СУНДУКОВ ---
spawn(function()
    while task.wait(0.2) do
        if _G.AutoChests then
            pcall(function()
                -- Собираем сундуки по очереди, чтобы не прыгать хаотично
                local targetChest = nil
                local maxDist = 999999
                
                for _, child in pairs(workspace:GetChildren()) do
                    if child.Name:find("Chest") and child:IsA("BasePart") then
                        local dist = (LocalPlayer.Character.HumanoidRootPart.Position - child.Position).Magnitude
                        if dist < maxDist then
                            maxDist = dist
                            targetChest = child
                        end
                    end
                end
                
                if not targetChest then
                    for _, child in pairs(workspace:GetDescendants()) do
                        if child.Name:find("Chest") and child:IsA("BasePart") then
                            targetChest = child
                            break
                        end
                    end
                end
                
                if targetChest then
                    -- Летим строго к одному выбранному сундуку, пока не заберем
                    while targetChest and targetChest.Parent and _G.AutoChests do
                        SafeTeleport(targetChest.Position)
                        task.wait(0.2)
                    end
                end
            end)
        end
    end
end)

-- --- АВТО-ПРОКАЧКА СТАТОВ ---
spawn(function()
    while task.wait(1) do
        if _G.AutoStats then
            local points = LocalPlayer.Data.Points.Value
            if points > 0 then
                local statMap = {["Melee"] = "Melee", ["Defense"] = "Defense", ["Sword"] = "Sword", ["Blox Fruit"] = "Demon Fruit"}
                ReplicatedStorage.Remotes.CommF_:InvokeServer("AddPoint", statMap[_G.SelectedStat], points)
            end
        end
    end
end)

-- --- ПРОСТЕЙШИЙ И НАДЕЖНЫЙ GUI (БЕЗ СКРИПТОВ КРАША) ---
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "BF_Mobile_Gui"
ScreenGui.Parent = game:GetService("CoreGui")
ScreenGui.ResetOnSpawn = false

-- Маленькая кнопка открытия/закрытия
local ToggleButton = Instance.new("TextButton")
ToggleButton.Parent = ScreenGui
ToggleButton.Size = UDim2.new(0, 50, 0, 50)
ToggleButton.Position = UDim2.new(0, 10, 0, 10)
ToggleButton.BackgroundColor3 = Color3.fromRGB(15, 15, 20)
ToggleButton.TextColor3 = Color3.fromRGB(0, 255, 150)
ToggleButton.Text = "MENU"
ToggleButton.TextSize = 12
ToggleButton.Font = Enum.Font.SourceSansBold

local RoundBtn = Instance.new("UICorner")
RoundBtn.CornerRadius = UDim.new(0.5, 0)
RoundBtn.Parent = ToggleButton

-- Главное Окно
local Frame = Instance.new("ScrollingFrame")
Frame.Parent = ScreenGui
Frame.Size = UDim2.new(0, 260, 0, 300)
Frame.Position = UDim2.new(0.5, -130, 0.5, -150)
Frame.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
Frame.CanvasSize = UDim2.new(0, 0, 2, 0)
Frame.ScrollBarThickness = 4
Frame.Visible = true

local FrameCorner = Instance.new("UICorner")
FrameCorner.CornerRadius = UDim.new(0, 10)
FrameCorner.Parent = Frame

-- Сворачивание
ToggleButton.MouseButton1Click:Connect(function()
    Frame.Visible = not Frame.Visible
end)

local UIListLayout = Instance.new("UIListLayout")
UIListLayout.Parent = Frame
UIListLayout.Padding = UDim.new(0, 6)
UIListLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center

-- Заголовок
local Title = Instance.new("TextLabel")
Title.Parent = Frame
Title.Size = UDim2.new(0.9, 0, 0, 30)
Title.BackgroundTransparency = 1
Title.Text = "BFmenuBF Mobile"
Title.TextColor3 = Color3.fromRGB(0, 255, 150)
Title.TextSize = 16
Title.Font = Enum.Font.SourceSansBold

-- Кнопки и тумблеры (Легкий шаблон)
local function AddToggle(text, globalVar)
    local Btn = Instance.new("TextButton")
    Btn.Parent = Frame
    Btn.Size = UDim2.new(0.9, 0, 0, 32)
    Btn.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
    Btn.TextColor3 = Color3.fromRGB(255, 80, 80)
    Btn.Text = text .. ": OFF"
    Btn.TextSize = 12
    Btn.Font = Enum.Font.SourceSansBold
    
    local Corner = Instance.new("UICorner")
    Corner.CornerRadius = UDim.new(0, 6)
    Corner.Parent = Btn
    
    local function update()
        if _G[globalVar] then
            Btn.TextColor3 = Color3.fromRGB(0, 255, 150)
            Btn.Text = text .. ": ON"
            Btn.BackgroundColor3 = Color3.fromRGB(35, 45, 35)
        else
            Btn.TextColor3 = Color3.fromRGB(255, 80, 80)
            Btn.Text = text .. ": OFF"
            Btn.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
        end
    end
    
    Btn.MouseButton1Click:Connect(function()
        _G[globalVar] = not _G[globalVar]
        update()
    end)
    update()
end

local function AddDropdown(text, list, globalVar)
    local Btn = Instance.new("TextButton")
    Btn.Parent = Frame
    Btn.Size = UDim2.new(0.9, 0, 0, 32)
    Btn.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
    Btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    Btn.Text = text .. ": " .. tostring(_G[globalVar])
    Btn.TextSize = 12
    Btn.Font = Enum.Font.SourceSansBold
    
    local Corner = Instance.new("UICorner")
    Corner.CornerRadius = UDim.new(0, 6)
    Corner.Parent = Btn
    
    local idx = 1
    Btn.MouseButton1Click:Connect(function()
        idx = idx + 1
        if idx > #list then idx = 1 end
        _G[globalVar] = list[idx]
        Btn.Text = text .. ": " .. tostring(_G[globalVar])
    end)
end

local function AddButton(text, callback)
    local Btn = Instance.new("TextButton")
    Btn.Parent = Frame
    Btn.Size = UDim2.new(0.9, 0, 0, 32)
    Btn.BackgroundColor3 = Color3.fromRGB(40, 40, 50)
    Btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    Btn.Text = text
    Btn.TextSize = 12
    Btn.Font = Enum.Font.SourceSansBold
    
    local Corner = Instance.new("UICorner")
    Corner.CornerRadius = UDim.new(0, 6)
    Corner.Parent = Btn
    
    Btn.MouseButton1Click:Connect(callback)
end

-- НАПОЛНЕНИЕ МЕНЮ (По порядку)
AddToggle("Автофарм уровня", "AutoFarm")
AddDropdown("Оружие фарма", {"Melee", "Sword", "Fruit"}, "WeaponType")

AddToggle("Фарм сундуков", "AutoChests")

AddToggle("Автостаты", "AutoStats")
AddDropdown("Стат", {"Melee", "Defense", "Sword", "Blox Fruit"}, "SelectedStat")

AddButton("Купить рандом фрукт", function()
    ReplicatedStorage.Remotes.CommF_:InvokeServer("Cousin", "Buy")
end)

-- Быстрые Телепорты по островам
AddButton("ТП: Кафе / Стартовый", function()
    if CurrentSea == 1 then SafeTeleport(Vector3.new(1059, 15, 1549))
    elseif CurrentSea == 2 then SafeTeleport(Vector3.new(-380, 72, 295))
    elseif CurrentSea == 3 then SafeTeleport(Vector3.new(-5497, 312, -2825)) end
end)
