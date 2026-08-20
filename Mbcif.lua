-- ФАРМБОТ + ESP ДЛЯ ЛИСТЬЕВ (запоминает позиции)
-- Меню с плавающей кнопкой, индикация красный/зелёный

local player = game.Players.LocalPlayer
local character = player.Character or player.CharacterAdded:Wait()
local hrp = character:WaitForChild("HumanoidRootPart")

-- ===== GUI =====
local screenGui = Instance.new("ScreenGui")
screenGui.Parent = player.PlayerGui

-- Плавающая кнопка
local toggleBtn = Instance.new("ImageButton")
toggleBtn.Size = UDim2.new(0, 55, 0, 55)
toggleBtn.Position = UDim2.new(0.02, 0, 0.02, 0)
toggleBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
toggleBtn.BackgroundTransparency = 0.2
toggleBtn.Image = "rbxassetid://6031091070"
toggleBtn.ImageColor3 = Color3.fromRGB(255, 255, 255)
toggleBtn.Parent = screenGui

-- Меню
local mainFrame = Instance.new("Frame")
mainFrame.Size = UDim2.new(0, 340, 0, 480)
mainFrame.Position = UDim2.new(0.5, -170, 0.5, -240)
mainFrame.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
mainFrame.BackgroundTransparency = 0.3
mainFrame.Active = true
mainFrame.Draggable = true
mainFrame.Visible = false
mainFrame.Parent = screenGui

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 40)
title.Position = UDim2.new(0, 0, 0, 0)
title.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
title.Text = "🍃 Фармбот + ESP"
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.TextScaled = true
title.Parent = mainFrame

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 35, 0, 35)
closeBtn.Position = UDim2.new(1, -40, 0, 2)
closeBtn.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
closeBtn.Text = "✕"
closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
closeBtn.TextScaled = true
closeBtn.Parent = mainFrame

local function toggleMenu()
    mainFrame.Visible = not mainFrame.Visible
end
toggleBtn.MouseButton1Click:Connect(toggleMenu)
closeBtn.MouseButton1Click:Connect(function() mainFrame.Visible = false end)

-- Прокрутка
local scroll = Instance.new("ScrollingFrame")
scroll.Size = UDim2.new(1, 0, 1, -45)
scroll.Position = UDim2.new(0, 0, 0, 45)
scroll.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
scroll.BackgroundTransparency = 0.5
scroll.BorderSizePixel = 0
scroll.ScrollBarThickness = 6
scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
scroll.Parent = mainFrame

-- ===== СОСТОЯНИЯ =====
local states = {}
local function getState(name) return states[name] or false end
local function setState(name, val) states[name] = val end

-- ===== ПЕРЕМЕННЫЕ ФАРМБОТА =====
local botRunning = false
local espEnabled = false
local collectedLeaves = {}   -- запомненные уже собранные объекты
local leafList = {}         -- текущий список листьев
local highlightObjects = {} -- для ESP

-- ===== ПОИСК ЛИСТЬЕВ (с расширенными именами) =====
local function findLeaves()
    local leaves = {}
    for _, obj in pairs(workspace:GetDescendants()) do
        if obj:IsA("BasePart") or obj:IsA("Model") then
            local name = obj.Name:lower()
            if name:find("leaf") or name:find("лист") or name:find("foliage") or name:find("tree") or name:find("plant") then
                table.insert(leaves, obj)
            end
        end
    end
    return leaves
end

-- ===== ОБНОВЛЕНИЕ ESP (подсветка листьев) =====
local function updateESP()
    -- Удаляем старые подсветки
    for _, h in pairs(highlightObjects) do
        if h and h.Parent then h:Destroy() end
    end
    highlightObjects = {}

    if not espEnabled then return end

    -- Подсвечиваем все листья, которые ещё не собраны
    for _, leaf in ipairs(leafList) do
        if not collectedLeaves[leaf] then
            local part
            if leaf:IsA("BasePart") then
                part = leaf
            elseif leaf:IsA("Model") and leaf.PrimaryPart then
                part = leaf.PrimaryPart
            else
                part = leaf:FindFirstChildWhichIsA("BasePart")
            end
            if part then
                local highlight = Instance.new("Highlight")
                highlight.Parent = part
                highlight.FillColor = Color3.fromRGB(0, 255, 0)   -- зелёный
                highlight.FillTransparency = 0.3
                highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
                table.insert(highlightObjects, highlight)
            end
        end
    end
end

-- ===== ФАРМБОТ =====
local function farmLeaves()
    -- Получаем актуальный список листьев
    leafList = findLeaves()

    -- Отфильтровываем уже собранные
    local remaining = {}
    for _, leaf in ipairs(leafList) do
        if not collectedLeaves[leaf] then
            table.insert(remaining, leaf)
        end
    end

    if #remaining == 0 then
        print("✅ Все листья собраны!")
        -- Обновляем ESP на случай, если появятся новые
        updateESP()
        return
    end

    -- Сортируем по расстоянию (ближайший первым)
    table.sort(remaining, function(a, b)
        local posA = a:IsA("BasePart") and a.Position or (a.PrimaryPart and a.PrimaryPart.Position) or Vector3.new(0,0,0)
        local posB = b:IsA("BasePart") and b.Position or (b.PrimaryPart and b.PrimaryPart.Position) or Vector3.new(0,0,0)
        return (hrp.Position - posA).Magnitude < (hrp.Position - posB).Magnitude
    end)

    for _, leaf in ipairs(remaining) do
        if not botRunning then break end  -- выключили бота

        -- Получаем позицию
        local pos
        if leaf:IsA("BasePart") then
            pos = leaf.Position
        elseif leaf:IsA("Model") and leaf.PrimaryPart then
            pos = leaf.PrimaryPart.Position
        else
            continue
        end

        -- Телепорт к листу
        hrp.CFrame = CFrame.new(pos + Vector3.new(0, 2, 0))
        wait(0.1)

        -- Пытаемся собрать (клик по объекту или по экрану)
        if leaf:IsA("BasePart") and leaf:FindFirstChild("ClickDetector") then
            leaf.ClickDetector:Click()
        else
            mouse1click()  -- клик в центре экрана
        end

        -- Помечаем как собранное
        collectedLeaves[leaf] = true
        wait(0.3)
    end

    -- Обновляем ESP, чтобы убрать подсветку собранных
    updateESP()

    -- Если бот всё ещё включён, продолжаем (рекурсивно, но с новым списком)
    if botRunning then
        farmLeaves()
    end
end

-- ===== ВКЛ/ВЫКЛ ФАРМБОТА =====
local function toggleFarmBot()
    botRunning = not botRunning
    setState("farmbot", botRunning)
    if botRunning then
        -- При запуске обновляем список и ESP
        leafList = findLeaves()
        updateESP()
        spawn(farmLeaves)
    else
        -- Останавливаем, но ESP оставляем, чтобы видеть листья
    end
end

-- ===== ВКЛ/ВЫКЛ ESP =====
local function toggleESP()
    espEnabled = not espEnabled
    setState("esp", espEnabled)
    if espEnabled then
        updateESP()
    else
        -- Удаляем все подсветки
        for _, h in pairs(highlightObjects) do
            if h and h.Parent then h:Destroy() end
        end
        highlightObjects = {}
    end
end

-- ===== СБРОС ПРОГРЕССА =====
local function resetProgress()
    collectedLeaves = {}
    leafList = findLeaves()
    updateESP()
    print("🔄 Прогресс сброшен")
end

-- ===== ТЕЛЕПОРТ В ЦЕНТР =====
local function teleportCenter()
    hrp.CFrame = CFrame.new(0, 10, 0)
end

-- ===== СОЗДАНИЕ КНОПОК =====
local yPos = 10

local function addToggle(text, name, callback)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0.9, 0, 0, 40)
    btn.Position = UDim2.new(0.05, 0, 0, yPos)
    btn.BackgroundColor3 = Color3.fromRGB(200, 0, 0)
    btn.Text = text .. " ⚪"
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.TextScaled = true
    btn.Parent = scroll
    btn.MouseButton1Click:Connect(function()
        callback()
        local state = getState(name)
        btn.BackgroundColor3 = state and Color3.fromRGB(0, 200, 0) or Color3.fromRGB(200, 0, 0)
        btn.Text = text .. (state and " 🟢" or " ⚪")
    end)
    yPos = yPos + 50
    return btn
end

local function addAction(text, callback, color)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0.9, 0, 0, 40)
    btn.Position = UDim2.new(0.05, 0, 0, yPos)
    btn.BackgroundColor3 = color or Color3.fromRGB(70, 70, 70)
    btn.Text = text
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.TextScaled = true
    btn.Parent = scroll
    btn.MouseButton1Click:Connect(callback)
    yPos = yPos + 50
    return btn
end

-- Кнопки
addToggle("🍃 Фармбот", "farmbot", toggleFarmBot)
addToggle("👁️ ESP (подсветка)", "esp", toggleESP)
addAction("Сброс прогресса", resetProgress, Color3.fromRGB(200, 150, 0))
addAction("Телепорт в центр", teleportCenter, Color3.fromRGB(60, 120, 200))
addAction("Удалить GUI", function() screenGui:Destroy() end, Color3.fromRGB(100, 100, 100))

scroll.CanvasSize = UDim2.new(0, 0, 0, yPos + 20)

-- Автоматически включаем ESP при запуске
espEnabled = true
setState("esp", true)
updateESP()

print("✅ Фармбот + ESP загружены. Нажмите ☰ для меню.")
print("🍃 Бот запоминает собранные листья, ESP показывает все оставшиеся.")
