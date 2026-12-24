-- Delta Executor God Menu
-- Aim 360, God Mode, Fly, Speed, ESP, NoClip, Drop All, Teleport

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local CoreGui = game:GetService("CoreGui")

local LP = Players.LocalPlayer
local Camera = Workspace.CurrentCamera
local Drawing = Drawing or nil

local Config = {
    AimBot = false,
    Aim360 = false,
    GodMode = false,
    Speed = false,
    Fly = false,
    ESP = false,
    NoClip = false,
    AutoDrop = false,
    AntiAFK = true,
    SpeedValue = 100,
    JumpPower = 100,
    AimRange = 500,
    AimPart = "Head",
    TeamCheck = false,
    FlySpeed = 50,
}

local espCache = {}
local flyBV = nil
local flyBG = nil
local lastFly = false
local noclipParts = {}

-- ====================== GUI ======================
local function makeGui()
    local gui = Instance.new("ScreenGui")
    gui.Name = "DeltaGod_" .. tostring(math.random(1000, 9999))
    gui.ResetOnSpawn = false
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.DisplayOrder = 999
    local ok = pcall(function() gui.Parent = CoreGui end)
    if not ok then gui.Parent = LP:WaitForChild("PlayerGui") end

    local main = Instance.new("Frame")
    main.Size = UDim2.new(0, 240, 0, 440)
    main.Position = UDim2.new(0, 20, 0, 60)
    main.BackgroundColor3 = Color3.fromRGB(18, 18, 22)
    main.BackgroundTransparency = 0.08
    main.BorderSizePixel = 0
    main.Parent = gui

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, 0, 0, 32)
    title.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
    title.BorderSizePixel = 0
    title.Text = "Delta God Menu"
    title.TextColor3 = Color3.fromRGB(255, 255, 255)
    title.Font = Enum.Font.GothamBold
    title.TextSize = 15
    title.Parent = main

    -- drag
    local dragging, dragInput, dragStart, startPos
    title.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = main.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                end
            end)
        end
    end)
    title.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch then
            dragInput = input
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if input == dragInput and dragging then
            local delta = input.Position - dragStart
            main.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + delta.X,
                startPos.Y.Scale, startPos.Y.Offset + delta.Y
            )
        end
    end)

    local scroll = Instance.new("ScrollingFrame")
    scroll.Size = UDim2.new(1, 0, 1, -36)
    scroll.Position = UDim2.new(0, 0, 0, 36)
    scroll.BackgroundTransparency = 1
    scroll.BorderSizePixel = 0
    scroll.ScrollBarThickness = 4
    scroll.CanvasSize = UDim2.new(0, 0, 0, 600)
    scroll.Parent = main

    local list = Instance.new("UIListLayout")
    list.Padding = UDim.new(0, 6)
    list.SortOrder = Enum.SortOrder.LayoutOrder
    list.Parent = scroll

    local function addToggle(name, key, callback)
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(1, -16, 0, 30)
        btn.BackgroundColor3 = Color3.fromRGB(35, 35, 45)
        btn.BorderSizePixel = 0
        btn.Text = name .. ": OFF"
        btn.TextColor3 = Color3.fromRGB(230, 230, 230)
        btn.Font = Enum.Font.Gotham
        btn.TextSize = 13
        btn.Parent = scroll
        btn.MouseButton1Click:Connect(function()
            Config[key] = not Config[key]
            btn.Text = name .. ": " .. (Config[key] and "ON" or "OFF")
            btn.BackgroundColor3 = Config[key]
                and Color3.fromRGB(0, 110, 60)
                or Color3.fromRGB(35, 35, 45)
            if callback then callback(Config[key]) end
        end)
        return btn
    end

    addToggle("Aim-Assist", "AimBot")
    addToggle("Aim 360", "Aim360")
    addToggle("God Mode", "GodMode")
    addToggle("Speed", "Speed")
    addToggle("Fly", "Fly")
    addToggle("ESP", "ESP")
    addToggle("NoClip", "NoClip")
    addToggle("Drop All", "AutoDrop")
    addToggle("Anti-AFK", "AntiAFK")

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -16, 0, 24)
    lbl.BackgroundTransparency = 1
    lbl.Text = "F1 — hide | F2 — drop all | F3 — tp to target"
    lbl.TextColor3 = Color3.fromRGB(150, 150, 160)
    lbl.Font = Enum.Font.Gotham
    lbl.TextSize = 11
    lbl.Parent = scroll

    return gui, main
end

local gui, mainFrame = makeGui()

-- ====================== Helpers ======================
local function getChar()
    return LP.Character
end

local function getHRP()
    local c = getChar()
    return c and c:FindFirstChild("HumanoidRootPart")
end

local function getHum()
    local c = getChar()
    return c and c:FindFirstChildOfClass("Humanoid")
end

local function isAlive(plr)
    return plr and plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
        and plr.Character:FindFirstChildOfClass("Humanoid").Health > 0
end

local function getPart(plr)
    local c = plr.Character
    if not c then return nil end
    return c:FindFirstChild(Config.AimPart) or c:FindFirstChild("HumanoidRootPart")
end

local function teamCheck(plr)
    if not Config.TeamCheck then return true end
    if LP.Team == nil then return true end
    return LP.Team ~= plr.Team
end

local function getClosestTarget()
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
local godConn = nil
local function setGodMode(on)
    local hum = getHum()
    if not hum then return end
    if godConn then godConn:Disconnect() godConn = nil end
    if on then
        hum.MaxHealth = 100000
        hum.Health = 100000
        godConn = hum.HealthChanged:Connect(function()
            if Config.GodMode then
                hum.Health = hum.MaxHealth
            end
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
            if on then
                part.CanCollide = false
                noclipParts[part] = true
            else
                part.CanCollide = true
                noclipParts[part] = nil
            end
        end
    end
end

-- ====================== ESP ======================
local function createESP(plr)
    if not Drawing or plr == LP then return end
    if espCache[plr] then return end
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

    espCache[plr] = { box = box, name = name }
end

local function removeESP(plr)
    local e = espCache[plr]
    if e then
        if e.box then e.box:Remove() end
        if e.name then e.name:Remove() end
        espCache[plr] = nil
    end
end

Players.PlayerAdded:Connect(createESP)
Players.PlayerRemoving:Connect(removeESP)
for _, p in ipairs(Players:GetPlayers()) do createESP(p) end

-- ====================== Drop All ======================
local function dropAll()
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP and isAlive(p) and teamCheck(p) then
            local hum = p.Character:FindFirstChildOfClass("Humanoid")
            if hum then
                pcall(function() hum.Health = 0 end)
            end
        end
    end
end

-- ====================== Teleport ======================
local function teleportToTarget()
    local target = getClosestTarget()
    if not target then return end
    local hrp = getHRP()
    local tpart = getPart(target)
    if hrp and tpart then
        hrp.CFrame = CFrame.new(tpart.Position + Vector3.new(0, 3, 0))
    end
end

-- ====================== Main Loop ======================
local screenCenter = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)

RunService.RenderStepped:Connect(function(dt)
    screenCenter = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)

    -- Aim 360
    if Config.Aim360 then
        local target = getClosestTarget()
        if target then
            local part = getPart(target)
            if part then
                local camPos = Camera.CFrame.Position
                Camera.CFrame = CFrame.new(camPos, part.Position)
            end
        end
    end

    -- Aim-Assist
    if Config.AimBot and not Config.Aim360 then
        local target = getClosestTarget()
        if target then
            local part = getPart(target)
            if part then
                local sp = Camera:WorldToViewportPoint(part.Position)
                local dx = sp.X - screenCenter.X
                local dy = sp.Y - screenCenter.Y
                if mousemoverel then
                    mousemoverel(dx * 0.35, dy * 0.35)
                end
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

    -- NoClip refresh (for new parts)
    if Config.NoClip then
        local char = getChar()
        if char then
            for _, part in ipairs(char:GetDescendants()) do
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

-- Fly toggle handling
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

-- Re-apply on respawn
LP.CharacterAdded:Connect(function(char)
    wait(1)
    if Config.GodMode then setGodMode(true) end
    if Config.Speed then applySpeed() end
    if Config.NoClip then setNoClip(true) end
end)

-- ====================== Hotkeys ======================
UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    if input.KeyCode == Enum.KeyCode.F1 then
        gui.Enabled = not gui.Enabled
    elseif input.KeyCode == Enum.KeyCode.F2 then
        dropAll()
    elseif input.KeyCode == Enum.KeyCode.F3 then
        teleportToTarget()
    end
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

-- ====================== Init ======================
applySpeed()
print("Delta God Menu loaded. F1 hide, F2 drop all, F3 tp.")
