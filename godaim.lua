-- Delta God Menu v2 — mobile-fixed
-- Drag, close button, strong aim, silent camera lock

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local CoreGui = game:GetService("CoreGui")

local LP = Players.LocalPlayer
local Camera = Workspace.CurrentCamera
local Drawing = Drawing

local Config = {
    AimAssist = false,
    Aim360 = false,
    SilentAim = false,
    GodMode = false,
    Speed = false,
    Fly = false,
    ESP = false,
    NoClip = false,
    AutoDrop = false,
    AntiAFK = true,
    SpeedValue = 100,
    JumpPower = 120,
    AimRange = 600,
    AimPart = "Head",
    TeamCheck = false,
    FlySpeed = 60,
    AimSmooth = 0.45,   -- 0.1 = плавно, 1.0 = мгновенно
}

local espCache = {}
local flyBV, flyBG
local lastFly = false
local aimTarget = nil

-- ====================== GUI ======================
local function makeGui()
    local gui = Instance.new("ScreenGui")
    gui.Name = "DeltaGod_" .. tostring(math.random(1000, 9999))
    gui.ResetOnSpawn = false
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.DisplayOrder = 999
    gui.IgnoreGuiInset = true
    local ok = pcall(function() gui.Parent = CoreGui end)
    if not ok then gui.Parent = LP:WaitForChild("PlayerGui") end

    local main = Instance.new("Frame")
    main.Size = UDim2.new(0, 230, 0, 400)
    main.Position = UDim2.new(0, 12, 0, 140)
    main.BackgroundColor3 = Color3.fromRGB(15, 15, 20)
    main.BackgroundTransparency = 0.05
    main.BorderSizePixel = 0
    main.Active = true
    main.ClipsDescendants = true
    main.Parent = gui

    local header = Instance.new("Frame")
    header.Size = UDim2.new(1, 0, 0, 34)
    header.BackgroundColor3 = Color3.fromRGB(28, 28, 38)
    header.BorderSizePixel = 0
    header.Active = true
    header.Parent = main

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -70, 1, 0)
    title.Position = UDim2.new(0, 8, 0, 0)
    title.BackgroundTransparency = 1
    title.Text = "Delta God v2"
    title.TextColor3 = Color3.fromRGB(255, 255, 255)
    title.Font = Enum.Font.GothamBold
    title.TextSize = 14
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = header

    -- close button
    local close = Instance.new("TextButton")
    close.Size = UDim2.new(0, 32, 0, 32)
    close.Position = UDim2.new(1, -66, 0, 1)
    close.BackgroundColor3 = Color3.fromRGB(180, 40, 40)
    close.BorderSizePixel = 0
    close.Text = "X"
    close.TextColor3 = Color3.fromRGB(255, 255, 255)
    close.Font = Enum.Font.GothamBold
    close.TextSize = 16
    close.Parent = header
    close.MouseButton1Click:Connect(function()
        gui.Enabled = false
    end)

    -- minimize
    local hide = Instance.new("TextButton")
    hide.Size = UDim2.new(0, 32, 0, 32)
    hide.Position = UDim2.new(1, -32, 0, 1)
    hide.BackgroundColor3 = Color3.fromRGB(60, 60, 80)
    hide.BorderSizePixel = 0
    hide.Text = "-"
    hide.TextColor3 = Color3.fromRGB(255, 255, 255)
    hide.Font = Enum.Font.GothamBold
    hide.TextSize = 18
    hide.Parent = header
    hide.MouseButton1Click:Connect(function()
        main.Visible = not main.Visible
    end)

    -- DRAG FIX: InputBegan на header, InputChanged через UserInputService
    local dragging, dragStart, startPos
    header.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = main.Position
        end
    end)
    header.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - dragStart
            main.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + delta.X,
                startPos.Y.Scale, startPos.Y.Offset + delta.Y
            )
        end
    end)

    -- scroll content
    local scroll = Instance.new("ScrollingFrame")
    scroll.Size = UDim2.new(1, 0, 1, -38)
    scroll.Position = UDim2.new(0, 0, 0, 38)
    scroll.BackgroundTransparency = 1
    scroll.BorderSizePixel = 0
    scroll.ScrollBarThickness = 3
    scroll.ScrollBarImageColor3 = Color3.fromRGB(100, 100, 120)
    scroll.CanvasSize = UDim2.new(0, 0, 0, 520)
    scroll.Active = true
    scroll.Parent = main

    local list = Instance.new("UIListLayout")
    list.Padding = UDim.new(0, 5)
    list.SortOrder = Enum.SortOrder.LayoutOrder
    list.Parent = scroll

    local function addToggle(name, key, callback)
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(1, -14, 0, 32)
        btn.BackgroundColor3 = Color3.fromRGB(32, 32, 42)
        btn.BorderSizePixel = 0
        btn.Text = name .. ": OFF"
        btn.TextColor3 = Color3.fromRGB(220, 220, 230)
        btn.Font = Enum.Font.Gotham
        btn.TextSize = 13
        btn.Parent = scroll
        btn.MouseButton1Click:Connect(function()
            Config[key] = not Config[key]
            btn.Text = name .. ": " .. (Config[key] and "ON" or "OFF")
            btn.BackgroundColor3 = Config[key]
                and Color3.fromRGB(0, 110, 60)
                or Color3.fromRGB(32, 32, 42)
            if callback then callback(Config[key]) end
        end)
    end

    local function addAction(name, callback)
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(1, -14, 0, 32)
        btn.BackgroundColor3 = Color3.fromRGB(45, 45, 65)
        btn.BorderSizePixel = 0
        btn.Text = name
        btn.TextColor3 = Color3.fromRGB(230, 230, 240)
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 13
        btn.Parent = scroll
        btn.MouseButton1Click:Connect(callback)
    end

    addToggle("Aim Assist", "AimAssist")
    addToggle("Silent Aim", "SilentAim")
    addToggle("Aim 360 (spin)", "Aim360")
    addToggle("God Mode", "GodMode")
    addToggle("Speed", "Speed")
    addToggle("Fly", "Fly")
    addToggle("ESP", "ESP")
    addToggle("NoClip", "NoClip")
    addToggle("Anti-AFK", "AntiAFK")

    addAction(">>> TELEPORT TO TARGET", function()
        local t = getClosestTarget()
        if t then
            local hrp = getHRP()
            local p = getPart(t)
            if hrp and p then
                hrp.CFrame = CFrame.new(p.Position + Vector3.new(0, 3, 0))
            end
        end
    end)

    addAction(">>> DROP ALL", function() dropAll() end)

    addAction(">>> SHOW MENU", function()
        main.Visible = true
    end)

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -14, 0, 20)
    lbl.BackgroundTransparency = 1
    lbl.Text = "v2 · mobile · drag header"
    lbl.TextColor3 = Color3.fromRGB(120, 120, 140)
    lbl.Font = Enum.Font.Gotham
    lbl.TextSize = 10
    lbl.Parent = scroll

    return gui, main
end

-- ====================== Helpers ======================
local function getChar() return LP.Character end
local function getHRP()
    local c = getChar()
    return c and c:FindFirstChild("HumanoidRootPart")
end
local function getHum()
    local c = getChar()
    return c and c:FindFirstChildOfClass("Humanoid")
end
local function isAlive(p)
    local h = p and p.Character and p.Character:FindFirstChildOfClass("Humanoid")
    return h ~= nil and h.Health > 0
end
local function getPart(p)
    local c = p.Character
    if not c then return nil end
    return c:FindFirstChild(Config.AimPart) or c:FindFirstChild("HumanoidRootPart")
end
local function teamCheck(p)
    if not Config.TeamCheck then return true end
    if LP.Team == nil then return true end
    return LP.Team ~= p.Team
end
function getClosestTarget()
    local closest, dist = nil, Config.AimRange
    local camPos = Camera.CFrame.Position
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP and isAlive(p) and teamCheck(p) then
            local part = getPart(p)
            if part then
                local d = (part.Position - camPos).Magnitude
                if d < dist then
                    dist = d
                    closest = p
                end
            end
        end
    end
    return closest
end

-- ====================== God Mode ======================
local godConn
local function setGodMode(on)
    local hum = getHum()
    if not hum then return end
    if godConn then godConn:Disconnect() godConn = nil end
    if on then
        hum.MaxHealth = 100000
        hum.Health = 100000
        godConn = hum.HealthChanged:Connect(function()
            if Config.GodMode then hum.Health = hum.MaxHealth end
        end)
    else
        hum.MaxHealth = 100
        hum.Health = 100
    end
end

-- ====================== Speed ======================
local function applySpeed()
    local hum = getHum()
    if hum then
        hum.WalkSpeed = Config.Speed and Config.SpeedValue or 16
        hum.JumpPower = Config.Speed and Config.JumpPower or 50
    end
end

-- ====================== Fly ======================
local function setFly(on)
    local char = getChar()
    if not char then return end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hrp or not hum then return end
    if on then
        hum.PlatformStand = true
        flyBV = Instance.new("BodyVelocity")
        flyBV.MaxForce = Vector3.new(1e9, 1e9, 1e9)
        flyBV.Velocity = Vector3.zero
        flyBV.Parent = hrp
        flyBG = Instance.new("BodyGyro")
        flyBG.MaxTorque = Vector3.new(1e9, 1e9, 1e9)
        flyBG.P = 10000
        flyBG.D = 500
        flyBG.CFrame = Camera.CFrame
        flyBG.Parent = hrp
    else
        hum.PlatformStand = false
        if flyBV then flyBV:Destroy() flyBV = nil end
        if flyBG then flyBG:Destroy() flyBG = nil end
    end
end

-- ====================== NoClip ======================
local function setNoClip(on)
    local char = getChar()
    if not char then return end
    for _, part in ipairs(char:GetDescendants()) do
        if part:IsA("BasePart") then
            part.CanCollide = not on
        end
    end
end

-- ====================== ESP ======================
local function createESP(p)
    if not Drawing or p == LP then return end
    if espCache[p] then return end
    local box = Drawing.new("Square")
    box.Thickness = 1
    box.Color = Color3.fromRGB(255, 60, 60)
    box.Filled = false
    box.Visible = false
    local name = Drawing.new("Text")
    name.Size = 14
    name.Center = true
    name.Outline = true
    name.Color = Color3.fromRGB(255, 255, 255)
    name.Visible = false
    espCache[p] = { box = box, name = name }
end

local function removeESP(p)
    local e = espCache[p]
    if e then
        if e.box then e.box:Remove() end
        if e.name then e.name:Remove() end
        espCache[p] = nil
    end
end

Players.PlayerAdded:Connect(createESP)
Players.PlayerRemoving:Connect(removeESP)
for _, p in ipairs(Players:GetPlayers()) do createESP(p) end

-- ====================== Drop All ======================
function dropAll()
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP and isAlive(p) and teamCheck(p) then
            local hum = p.Character:FindFirstChildOfClass("Humanoid")
            if hum then pcall(function() hum.Health = 0 end) end
        end
    end
end

-- ====================== Main Loop ======================
local screenCenter = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)

RunService.RenderStepped:Connect(function(dt)
    screenCenter = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)

    -- Aim 360 spin
    if Config.Aim360 then
        local t = getClosestTarget()
        if t then
            local p = getPart(t)
            if p then
                Camera.CFrame = CFrame.new(Camera.CFrame.Position, p.Position)
            end
        end
    end

    -- Aim Assist (сильный, интерполяция к цели)
    if Config.AimAssist and not Config.Aim360 and not Config.SilentAim then
        local t = getClosestTarget()
        if t then
            local p = getPart(t)
            if p then
                local sp = Camera:WorldToViewportPoint(p.Position)
                local dx = sp.X - screenCenter.X
                local dy = sp.Y - screenCenter.Y
                if mousemoverel then
                    local s = Config.AimSmooth
                    mousemoverel(dx * s, dy * s)
                else
                    -- fallback: прямой поворот камеры с интерполяцией
                    local cur = Camera.CFrame
                    local target = CFrame.new(cur.Position, p.Position)
                    Camera.CFrame = cur:Lerp(target, Config.AimSmooth)
                end
            end
        end
    end

    -- Silent Aim (камера жёстко на цель каждый кадр)
    if Config.SilentAim then
        local t = getClosestTarget()
        if t then
            local p = getPart(t)
            if p then
                Camera.CFrame = CFrame.new(Camera.CFrame.Position, p.Position)
            end
        end
    end

    -- Speed
    if Config.Speed then
        local hum = getHum()
        if hum then
            hum.WalkSpeed = Config.SpeedValue
            hum.JumpPower = Config.JumpPower
        end
    end

    -- Fly movement
    if Config.Fly then
        local hrp = getHRP()
        if hrp and flyBV then
            local dir = Vector3.zero
            if UserInputService:IsKeyDown(Enum.KeyCode.W) then dir += Camera.CFrame.LookVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.S) then dir -= Camera.CFrame.LookVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.A) then dir -= Camera.CFrame.RightVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.D) then dir += Camera.CFrame.RightVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.Space) then dir += Vector3.new(0, 1, 0) end
            if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then dir -= Vector3.new(0, 1, 0) end
            if dir.Magnitude > 0 then
                flyBV.Velocity = dir.Unit * Config.FlySpeed
            else
                flyBV.Velocity = Vector3.zero
            end
            if flyBG then flyBG.CFrame = Camera.CFrame end
        end
    end

    -- NoClip refresh
    if Config.NoClip then
        local c = getChar()
        if c then
            for _, part in ipairs(c:GetDescendants()) do
                if part:IsA("BasePart") and part.CanCollide then
                    part.CanCollide = false
                end
            end
        end
    end

    -- ESP
    if Drawing then
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LP then
                local e = espCache[p]
                if not e then createESP(p) e = espCache[p] end
                if e then
                    if Config.ESP and isAlive(p) and teamCheck(p) then
                        local part = getPart(p)
                        if part then
                            local pos, onScreen = Camera:WorldToViewportPoint(part.Position)
                            if onScreen then
                                local dist = (Camera.CFrame.Position - part.Position).Magnitude
                                local size = Vector2.new(1800 / dist, 2600 / dist)
                                e.box.Size = size
                                e.box.Position = Vector2.new(pos.X - size.X / 2, pos.Y - size.Y / 2)
                                e.box.Visible = true
                                e.name.Text = p.Name .. " [" .. math.floor(dist) .. "m]"
                                e.name.Position = Vector2.new(pos.X, pos.Y - size.Y / 2 - 16)
                                e.name.Visible = true
                            else
                                e.box.Visible = false
                                e.name.Visible = false
                            end
                        else
                            e.box.Visible = false
                            e.name.Visible = false
                        end
                    else
                        e.box.Visible = false
                        e.name.Visible = false
                    end
                end
            end
        end
    end
end)

RunService.Heartbeat:Connect(function()
    if Config.Fly ~= lastFly then
        lastFly = Config.Fly
        setFly(Config.Fly)
    end
    if Config.GodMode then
        local hum = getHum()
        if hum and hum.Health < hum.MaxHealth then
            hum.Health = hum.MaxHealth
        end
    end
    if not Config.Speed then
        local hum = getHum()
        if hum then
            if hum.WalkSpeed ~= 16 then hum.WalkSpeed = 16 end
            if hum.JumpPower ~= 50 then hum.JumpPower = 50 end
        end
    end
end)

LP.CharacterAdded:Connect(function(char)
    wait(1)
    if Config.GodMode then setGodMode(true) end
    if Config.Speed then applySpeed() end
    if Config.NoClip then setNoClip(true) end
end)

-- ====================== Anti-AFK ======================
task.spawn(function()
    while true do
        wait(60)
        if Config.AntiAFK and LP then
            pcall(function()
                local vu = game:GetService("VirtualUser")
                vu:CaptureController()
                vu:ClickButton1(Vector2.new(1280, 720))
            end)
        end
    end
end)

applySpeed()
print("Delta God v2 loaded. Drag header, X to close, - to minimize.")
