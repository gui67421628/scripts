local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local lp = Players.LocalPlayer

if getgenv().EggUI then pcall(function() getgenv().EggUI:Destroy() end) end

local cfg = {
    keywords = "egg,ovo",
    speed = 130,
    height = 70,
    radius = 120,
    target = 1,
    areas = {},
    base = nil,
    running = false,
}

-- util
local function hrp()
    local c = lp.Character
    return c and c:FindFirstChild("HumanoidRootPart")
end

local function keywordList()
    local list = {}
    for k in string.gmatch(cfg.keywords:lower(), "[^,%s]+") do table.insert(list, k) end
    return list
end

local function matches(name: string)
    name = name:lower()
    for _, k in ipairs(keywordList()) do
        if name:find(k, 1, true) then return true end
    end
    return false
end

local function nameMatchesChain(inst: Instance)
    local cur = inst
    local depth = 0
    while cur and cur ~= workspace and depth < 5 do
        if matches(cur.Name) then return true end
        cur = cur.Parent
        depth += 1
    end
    return false
end

local moveConn, noclipConn
local function setMovement(on: boolean)
    if moveConn then moveConn:Disconnect() moveConn = nil end
    if noclipConn then noclipConn:Disconnect() noclipConn = nil end
    if not on then return end
    noclipConn = RunService.Stepped:Connect(function()
        local c = lp.Character
        if not c then return end
        for _, p in ipairs(c:GetDescendants()) do
            if p:IsA("BasePart") then p.CanCollide = false end
        end
    end)
    moveConn = RunService.Heartbeat:Connect(function()
        local r = hrp()
        if r then r.AssemblyLinearVelocity = Vector3.zero end
    end)
end

local function tweenTo(pos: Vector3): boolean
    local root = hrp()
    if not root then return false end
    local dist = (root.Position - pos).Magnitude
    local t = TweenService:Create(root, TweenInfo.new(math.max(dist / cfg.speed, 0.05), Enum.EasingStyle.Linear), { CFrame = CFrame.new(pos) })
    t:Play()
    while t.PlaybackState == Enum.PlaybackState.Playing do
        if not cfg.running then t:Cancel() return false end
        task.wait()
    end
    return true
end

local function flyTo(pos: Vector3): boolean
    local root = hrp()
    if not root then return false end
    local up = Vector3.new(root.Position.X, cfg.height, root.Position.Z)
    local over = Vector3.new(pos.X, cfg.height, pos.Z)
    return tweenTo(up) and tweenTo(over) and tweenTo(pos)
end

-- procura ovos soltos (ProximityPrompt, ClickDetector ou TouchInterest)
local function scanEggs(near: Vector3?, radius: number?)
    local found = {}
    for _, d in ipairs(workspace:GetDescendants()) do
        local kind, part
        if d:IsA("ProximityPrompt") then kind, part = "prompt", d.Parent
        elseif d:IsA("ClickDetector") then kind, part = "click", d.Parent
        elseif d:IsA("TouchTransmitter") then kind, part = "touch", d.Parent end
        if kind and part and part:IsA("BasePart") and nameMatchesChain(part) then
            if not part:IsDescendantOf(lp.Character or workspace) or not lp.Character then
                local dist = near and (part.Position - near).Magnitude or 0
                if not near or dist <= (radius or math.huge) then
                    table.insert(found, { kind = kind, inst = d, part = part, dist = dist })
                end
            end
        end
    end
    table.sort(found, function(a, b) return a.dist < b.dist end)
    return found
end

local function holdingEgg(): boolean
    local c = lp.Character
    if not c then return false end
    for _, ch in ipairs(c:GetChildren()) do
        if (ch:IsA("Tool") or ch:IsA("Model")) and matches(ch.Name) then return true end
    end
    return false
end

local function grab(egg): boolean
    local part = egg.part
    if not tweenTo(part.Position + Vector3.new(0, 3, 0)) then return false end
    local root = hrp()
    for _ = 1, 8 do
        if not cfg.running then return false end
        if egg.kind == "prompt" then
            egg.inst.HoldDuration = 0
            pcall(fireproximityprompt, egg.inst)
        elseif egg.kind == "click" then
            pcall(fireclickdetector, egg.inst)
        elseif root then
            pcall(firetouchinterest, root, part, 0)
            task.wait()
            pcall(firetouchinterest, root, part, 1)
        end
        task.wait(0.2)
        if holdingEgg() or not part:IsDescendantOf(workspace) then return true end
    end
    return false
end

-- UI
local accent = Color3.fromRGB(88, 101, 242)
local red = Color3.fromRGB(220, 70, 70)
local grey = Color3.fromRGB(52, 52, 64)

local gui = Instance.new("ScreenGui")
gui.Name = "EggUI"
gui.ResetOnSpawn = false
gui.Parent = (gethui and gethui()) or game:GetService("CoreGui")
getgenv().EggUI = gui

local main = Instance.new("Frame")
main.Size = UDim2.fromOffset(290, 440)
main.Position = UDim2.new(0, 40, 0.5, -220)
main.BackgroundColor3 = Color3.fromRGB(22, 22, 28)
main.BorderSizePixel = 0
main.ClipsDescendants = true
main.Parent = gui
Instance.new("UICorner", main).CornerRadius = UDim.new(0, 12)
local stroke = Instance.new("UIStroke", main)
stroke.Color = Color3.fromRGB(60, 60, 78)

local header = Instance.new("Frame")
header.Size = UDim2.new(1, 0, 0, 42)
header.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
header.BorderSizePixel = 0
header.Parent = main
Instance.new("UICorner", header).CornerRadius = UDim.new(0, 12)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -90, 1, 0)
title.Position = UDim2.fromOffset(14, 0)
title.BackgroundTransparency = 1
title.Text = "🥚 Roube um Ovo"
title.TextXAlignment = Enum.TextXAlignment.Left
title.Font = Enum.Font.GothamBold
title.TextSize = 16
title.TextColor3 = Color3.fromRGB(240, 240, 248)
title.Parent = header

local content = Instance.new("Frame")
content.Size = UDim2.new(1, 0, 1, -42)
content.Position = UDim2.fromOffset(0, 42)
content.BackgroundTransparency = 1
content.Parent = main

local function headerBtn(text, xOff, cb)
    local b = Instance.new("TextButton")
    b.Size = UDim2.fromOffset(28, 28)
    b.Position = UDim2.new(1, xOff, 0, 7)
    b.BackgroundColor3 = grey
    b.Text = text
    b.Font = Enum.Font.GothamBold
    b.TextSize = 14
    b.TextColor3 = Color3.new(1, 1, 1)
    b.Parent = header
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 7)
    b.MouseButton1Click:Connect(cb)
    return b
end

local minimized = false
headerBtn("–", -70, function()
    minimized = not minimized
    content.Visible = not minimized
    main.Size = minimized and UDim2.fromOffset(290, 42) or UDim2.fromOffset(290, 440)
end)

local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, -24, 0, 36)
status.Position = UDim2.new(0, 12, 1, -42)
status.BackgroundTransparency = 1
status.Text = "Parado"
status.TextWrapped = true
status.TextXAlignment = Enum.TextXAlignment.Left
status.TextYAlignment = Enum.TextYAlignment.Top
status.Font = Enum.Font.Gotham
status.TextSize = 12
status.TextColor3 = Color3.fromRGB(150, 150, 168)
status.Parent = content

local function setStatus(t: string) status.Text = t end

-- arrastar
do
    local dragging, startPos, startInput
    header.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging, startPos, startInput = true, main.Position, i.Position
        end
    end)
    UIS.InputChanged:Connect(function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            local d = i.Position - startInput
            main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
        end
    end)
    UIS.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then dragging = false end
    end)
end

local y = 10
local function button(text, color, cb)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, -24, 0, 34)
    b.Position = UDim2.fromOffset(12, y)
    b.BackgroundColor3 = color
    b.Text = text
    b.Font = Enum.Font.GothamMedium
    b.TextSize = 14
    b.TextColor3 = Color3.new(1, 1, 1)
    b.Parent = content
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)
    b.MouseButton1Click:Connect(function() cb(b) end)
    y += 42
    return b
end

local function input(label, default, cb)
    local f = Instance.new("Frame")
    f.Size = UDim2.new(1, -24, 0, 34)
    f.Position = UDim2.fromOffset(12, y)
    f.BackgroundColor3 = Color3.fromRGB(34, 34, 44)
    f.Parent = content
    Instance.new("UICorner", f).CornerRadius = UDim.new(0, 8)
    local l = Instance.new("TextLabel")
    l.Size = UDim2.new(0.5, 0, 1, 0)
    l.Position = UDim2.fromOffset(10, 0)
    l.BackgroundTransparency = 1
    l.Text = label
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.Font = Enum.Font.Gotham
    l.TextSize = 13
    l.TextColor3 = Color3.fromRGB(190, 190, 208)
    l.Parent = f
    local tb = Instance.new("TextBox")
    tb.Size = UDim2.new(0.45, 0, 1, 0)
    tb.Position = UDim2.new(0.55, 0, 0, 0)
    tb.BackgroundTransparency = 1
    tb.Text = tostring(default)
    tb.Font = Enum.Font.GothamMedium
    tb.TextSize = 13
    tb.TextColor3 = Color3.new(1, 1, 1)
    tb.ClearTextOnFocus = false
    tb.Parent = f
    tb.FocusLost:Connect(function() cb(tb.Text) end)
    y += 42
end

input("Palavras do ovo", cfg.keywords, function(t) cfg.keywords = t end)
input("Velocidade", cfg.speed, function(t) cfg.speed = tonumber(t) or cfg.speed end)
input("Área alvo (nº)", cfg.target, function(t) cfg.target = math.max(1, math.floor(tonumber(t) or 1)) end)

button("Gravar área (posição atual)", grey, function()
    local r = hrp()
    if r then
        table.insert(cfg.areas, r.Position)
        setStatus("Áreas gravadas: " .. #cfg.areas)
    end
end)
button("Gravar base (posição atual)", grey, function()
    local r = hrp()
    if r then cfg.base = r.Position setStatus("Base gravada") end
end)
button("Limpar áreas", grey, function()
    cfg.areas = {}
    setStatus("Áreas limpas")
end)
button("Escanear ovos (console F9)", grey, function()
    local r = hrp()
    local list = scanEggs(r and r.Position, nil)
    for i, e in ipairs(list) do
        if i > 25 then break end
        print(("[Ovo %d] %s | %s | %.0f studs"):format(i, e.kind, e.part:GetFullName(), e.dist))
    end
    setStatus("Ovos encontrados: " .. #list)
end)

local toggle
toggle = button("Iniciar", accent, function(b)
    local function stop(msg: string)
        cfg.running = false
        b.Text = "Iniciar"
        b.BackgroundColor3 = accent
        setMovement(false)
        setStatus(msg)
    end
    if cfg.running then stop("Parado") return end
    if #cfg.areas == 0 or not cfg.base then setStatus("Grave áreas e base antes") return end
    if cfg.target > #cfg.areas then setStatus("Área alvo maior que as gravadas") return end
    cfg.running = true
    b.Text = "Parar"
    b.BackgroundColor3 = red
    setMovement(true)
    task.spawn(function()
        while cfg.running do
            local ok = true
            for i = 1, cfg.target do
                setStatus(("Indo para área %d/%d"):format(i, cfg.target))
                if not tweenTo(cfg.areas[i]) then ok = false break end
                task.wait(0.15)
            end
            if ok and cfg.running then
                setStatus("Procurando ovo")
                local eggs = scanEggs(cfg.areas[cfg.target], cfg.radius)
                if eggs[1] then
                    setStatus("Pegando ovo")
                    if grab(eggs[1]) then
                        setStatus("Voando para a base")
                        flyTo(cfg.base)
                        task.wait(0.6)
                    end
                else
                    setStatus("Nenhum ovo na área, tentando de novo")
                    task.wait(1)
                end
            end
            task.wait(0.3)
        end
        setMovement(false)
    end)
end)

headerBtn("×", -36, function()
    cfg.running = false
    setMovement(false)
    gui:Destroy()
end)
