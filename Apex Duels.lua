-- APEX KEY GATE - Ankro
local API_URL = "https://apex-key-server.ahmad533105.workers.dev/api/public/validate"
local DISCORD_URL = "https://discord.gg/FZQ4RgFYw"

local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local CoreGui = game:GetService("CoreGui")
local LocalPlayer = Players.LocalPlayer
local _syn = rawget((getgenv and getgenv()) or _G, "syn")
if type(isfile) ~= "function" and _syn and type(_syn.isfile) == "function" then isfile = _syn.isfile end
if type(readfile) ~= "function" and _syn and type(_syn.readfile) == "function" then readfile = _syn.readfile end
if type(writefile) ~= "function" and _syn and type(_syn.writefile) == "function" then writefile = _syn.writefile end
if type(delfile) ~= "function" and _syn and type(_syn.delfile) == "function" then delfile = _syn.delfile end

local KEY_CACHE_FILE = "APEX_Key.dat"

local function getRequest()
    return request or http_request or (syn and syn.request) or (fluxus and fluxus.request)
end

local function saveKey(key)
    if type(writefile) == "function" then
        pcall(function() writefile(KEY_CACHE_FILE, key) end)
    end
end

local function loadKey()
    if type(isfile) == "function" and type(readfile) == "function" then
        local ok, exists = pcall(function() return isfile(KEY_CACHE_FILE) end)
        if ok and exists then
            local okRead, value = pcall(function() return readfile(KEY_CACHE_FILE) end)
            if okRead and type(value) == "string" then
                value = value:gsub("^%s+", ""):gsub("%s+$", "")
                if value ~= "" then return value end
            end
        end
    end
    return nil
end

local function clearKey()
    if type(delfile) == "function" then
        pcall(function()
            if type(isfile) ~= "function" or isfile(KEY_CACHE_FILE) then
                delfile(KEY_CACHE_FILE)
            end
        end)
    end
end

local function getHWID()
    local ok, id = pcall(function()
        if type(gethwid) == "function" then return gethwid() end
        return game:GetService("RbxAnalyticsService"):GetClientId()
    end)
    if ok and type(id) == "string" and id ~= "" then return id end
    return nil
end

local function validateKey(key)
    key = tostring(key or ""):gsub("%s+", ""):upper()
    local req = getRequest()
    if not req then
        return false, "Your executor does not support HTTP requests."
    end

    local userId = tonumber(LocalPlayer.UserId)
    local ok, response = pcall(function()
        return req({
            Url = API_URL,
            Method = "POST",
            Headers = { ["Content-Type"] = "application/json" },
            Body = HttpService:JSONEncode({key = key, userId = userId, hwid = getHWID()})
        })
    end)

    if not ok or not response then
        return false, "Could not connect to the key server."
    end

    local body = response.Body or response.body
    if not body or body == "" then
        return false, "Empty server response."
    end

    -- strip BOM / surrounding whitespace that some executors leave in the body
    body = tostring(body):gsub("^\239\187\191", "")
    body = body:match("^%s*(.-)%s*$")

    local decodedOk, data = pcall(function()
        return HttpService:JSONDecode(body)
    end)

    if not decodedOk or type(data) ~= "table" then
        return false, "Invalid server response."
    end

    if data.valid == true then
        return true, "Key verified."
    end

    local reason = tostring(data.reason or "invalid_key")
    if reason == "disabled" then
        return false, "This key is disabled."
    elseif reason == "expired" then
        clearKey()
        return false, "This key has expired."
    elseif reason == "key_bound" then
        return false, "This key is already linked to another user."
    elseif reason == "missing_user" then
        return false, "Could not identify your Roblox account."
    end
    return false, "Invalid key."
end

local function tryCachedKey()
    local cached = loadKey()
    if not cached then return false, "" end
    local valid, message = validateKey(cached)
    if valid then
        return true, message
    end
    local transient = message:find("Could not connect", 1, true)
        or message:find("Empty server response", 1, true)
        or message:find("Invalid server response", 1, true)
    if not transient then
        clearKey()
    end
    return false, message
end

local cachedValid, cachedMessage = tryCachedKey()

if not cachedValid then
    local old = CoreGui:FindFirstChild("APEX_KeyGate")
    if old then old:Destroy() end

    local gui = Instance.new("ScreenGui")
    gui.Name = "APEX_KeyGate"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    pcall(function() gui.Parent = CoreGui end)
    if not gui.Parent then gui.Parent = LocalPlayer:WaitForChild("PlayerGui") end

    local overlay = Instance.new("Frame")
    overlay.Size = UDim2.fromScale(1, 1)
    overlay.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    overlay.BackgroundTransparency = 0.3
    overlay.BorderSizePixel = 0
    overlay.Parent = gui

    local frame = Instance.new("Frame")
    frame.Size = UDim2.fromOffset(390, 245)
    frame.Position = UDim2.fromScale(0.5, 0.5)
    frame.AnchorPoint = Vector2.new(0.5, 0.5)
    frame.BackgroundColor3 = Color3.fromRGB(22, 22, 27)
    frame.BorderSizePixel = 0
    frame.Parent = overlay

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 12)
    corner.Parent = frame

    local title = Instance.new("TextLabel")
    title.BackgroundTransparency = 1
    title.Size = UDim2.new(1, -30, 0, 42)
    title.Position = UDim2.fromOffset(15, 16)
    title.Font = Enum.Font.GothamBlack
    title.Text = "APEX"
    title.TextColor3 = Color3.fromRGB(255, 255, 255)
    title.TextSize = 28
    title.Parent = frame

    local input = Instance.new("TextBox")
    input.Size = UDim2.new(1, -40, 0, 45)
    input.Position = UDim2.fromOffset(20, 70)
    input.BackgroundColor3 = Color3.fromRGB(32, 32, 39)
    input.BorderSizePixel = 0
    input.ClearTextOnFocus = false
    input.PlaceholderText = "Enter your key..."
    input.Text = ""
    input.TextColor3 = Color3.fromRGB(255, 255, 255)
    input.PlaceholderColor3 = Color3.fromRGB(145, 145, 155)
    input.Font = Enum.Font.Gotham
    input.TextSize = 14
    input.Parent = frame
    local inputCorner = Instance.new("UICorner")
    inputCorner.CornerRadius = UDim.new(0, 8)
    inputCorner.Parent = input

    local discord = Instance.new("TextButton")
    discord.Size = UDim2.new(0.5, -25, 0, 42)
    discord.Position = UDim2.fromOffset(20, 130)
    discord.BackgroundColor3 = Color3.fromRGB(50, 50, 60)
    discord.BorderSizePixel = 0
    discord.Text = "Get Discord"
    discord.TextColor3 = Color3.fromRGB(255, 255, 255)
    discord.Font = Enum.Font.GothamBold
    discord.TextSize = 13
    discord.Parent = frame
    local dcCorner = Instance.new("UICorner")
    dcCorner.CornerRadius = UDim.new(0, 8)
    dcCorner.Parent = discord

    local check = Instance.new("TextButton")
    check.Size = UDim2.new(0.5, -25, 0, 42)
    check.Position = UDim2.new(0.5, 5, 0, 130)
    check.BackgroundColor3 = Color3.fromRGB(75, 75, 90)
    check.BorderSizePixel = 0
    check.Text = "Check Key"
    check.TextColor3 = Color3.fromRGB(255, 255, 255)
    check.Font = Enum.Font.GothamBold
    check.TextSize = 13
    check.Parent = frame
    local checkCorner = Instance.new("UICorner")
    checkCorner.CornerRadius = UDim.new(0, 8)
    checkCorner.Parent = check

    local status = Instance.new("TextLabel")
    status.BackgroundTransparency = 1
    status.Size = UDim2.new(1, -40, 0, 40)
    status.Position = UDim2.fromOffset(20, 182)
    status.Font = Enum.Font.Gotham
    status.Text = cachedMessage or ""
    status.TextColor3 = Color3.fromRGB(190, 190, 200)
    status.TextSize = 12
    status.Parent = frame

    local dragging, dragStart, startPos
    frame.InputBegan:Connect(function(obj)
        if obj.UserInputType == Enum.UserInputType.MouseButton1 or obj.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = obj.Position
            startPos = frame.Position
        end
    end)
    frame.InputEnded:Connect(function(obj)
        if obj.UserInputType == Enum.UserInputType.MouseButton1 or obj.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
    game:GetService("UserInputService").InputChanged:Connect(function(obj)
        if dragging and (obj.UserInputType == Enum.UserInputType.MouseMovement or obj.UserInputType == Enum.UserInputType.Touch) then
            local delta = obj.Position - dragStart
            frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end
    end)

    discord.MouseButton1Click:Connect(function()
        pcall(function()
            if setclipboard then setclipboard(DISCORD_URL)
            elseif toclipboard then toclipboard(DISCORD_URL) end
        end)
        status.Text = "Discord link copied."
    end)

    local passed = false
    local checking = false
    check.MouseButton1Click:Connect(function()
        if checking then return end
        local key = input.Text:gsub("%s+", ""):upper()
        if key == "" then
            status.Text = "Please enter a key."
            return
        end
        checking = true
        check.Text = "Checking..."
        status.Text = "Verifying key..."
        local valid, message = validateKey(key)
        if valid then
            saveKey(key)
            passed = true
            status.Text = message
            task.wait(0.15)
            gui:Destroy()
        else
            status.Text = message
        end
        checking = false
        check.Text = "Check Key"
    end)

    repeat task.wait() until passed
end

print("APEX HUB - LOADED")
Players = game:GetService("Players")
UserInputService = game:GetService("UserInputService")
TweenService = game:GetService("TweenService")
RunService = game:GetService("RunService")
HttpService = game:GetService("HttpService")
Lighting = game:GetService("Lighting")
Workspace = game:GetService("Workspace")
Stats = game:GetService("Stats")
MaterialService = game:GetService("MaterialService")
ReplicatedStorage = game:GetService("ReplicatedStorage")
SoundService = game:GetService("SoundService")
StarterGui = game:GetService("StarterGui")
CoreGui = game:GetService("CoreGui")
_syn = rawget((getgenv and getgenv()) or _G, "syn") or rawget(_G, "syn")
if type(protectgui) ~= "function" and _syn and type(_syn.protect_gui) == "function" then
    protectgui = _syn.protect_gui
end
if type(getcustomasset) ~= "function" then
    if type(getexecutorasset) == "function" then
        getcustomasset = getexecutorasset
    elseif type(getsynasset) == "function" then
        getcustomasset = getsynasset
    elseif _syn and type(_syn.getcustomasset) == "function" then
        getcustomasset = _syn.getcustomasset
    elseif _syn and type(_syn.getsynasset) == "function" then
        getcustomasset = _syn.getsynasset
    end
end
if type(isfile) ~= "function" and _syn and type(_syn.isfile) == "function" then isfile = _syn.isfile end
if type(readfile) ~= "function" and _syn and type(_syn.readfile) == "function" then readfile = _syn.readfile end
if type(writefile) ~= "function" and _syn and type(_syn.writefile) == "function" then writefile = _syn.writefile end
if type(delfile) ~= "function" and _syn and type(_syn.delfile) == "function" then delfile = _syn.delfile end

local _APEX_LARGE_B64 = [=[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]=]
local _APEX_SMALL_B64 = [=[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]=]
local function _APEX_B64Decode(data)
    local alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    data = data:gsub("[^" .. alphabet .. "=]", "")
    local out = {}
    for i = 1, #data, 4 do
        local c1 = data:sub(i, i)
        local c2 = data:sub(i + 1, i + 1)
        local c3 = data:sub(i + 2, i + 2)
        local c4 = data:sub(i + 3, i + 3)
        local a = alphabet:find(c1, 1, true) - 1
        local b = alphabet:find(c2, 1, true) - 1
        local c = c3 == "=" and 0 or (alphabet:find(c3, 1, true) - 1)
        local d = c4 == "=" and 0 or (alphabet:find(c4, 1, true) - 1)
        local triple = a * 262144 + b * 4096 + c * 64 + d
        out[#out + 1] = string.char(math.floor(triple / 65536) % 256)
        if c3 ~= "=" then
            out[#out + 1] = string.char(math.floor(triple / 256) % 256)
        end
        if c4 ~= "=" then
            out[#out + 1] = string.char(triple % 256)
        end
    end
    return table.concat(out)
end
local function _APEX_GetLocalAsset(fileName, encoded)
    if type(writefile) ~= "function" or type(getcustomasset) ~= "function" then
        return ""
    end
    local exists = false
    if type(isfile) == "function" then
        pcall(function() exists = isfile(fileName) end)
    end
    if not exists then
        pcall(function() writefile(fileName, _APEX_B64Decode(encoded)) end)
    end
    local ok, asset = pcall(function() return getcustomasset(fileName) end)
    return ok and asset or ""
end
local _APEX_LARGE_ASSET = _APEX_GetLocalAsset("APEX_Large_v7.png", _APEX_LARGE_B64)
local _APEX_SMALL_ASSET = _APEX_GetLocalAsset("APEX_Small_v7.png", _APEX_SMALL_B64)
if type(getconnections) ~= "function" then
    if type(get_signal_cons) == "function" then
        getconnections = get_signal_cons
    elseif type(getconnects) == "function" then
        getconnections = getconnects
    elseif _syn and type(_syn.get_signal_cons) == "function" then
        getconnections = _syn.get_signal_cons
    end
end
function _xluCompatGuiParent()
    if type(gethui) == "function" then
        local ok, parent = pcall(gethui)
        if ok and parent then return parent end
    end
    local okCore, core = pcall(function() return CoreGui end)
    if okCore and core then return core end
    return nil
end
LP = Players.LocalPlayer
PlayerGui = LP:WaitForChild("PlayerGui")
function getUndetectedGuiParent()
    if type(gethui) == "function" then
        local ok, parent = pcall(gethui)
        if ok and parent then return parent end
    end
    if protectgui then
        return game:GetService("CoreGui")
    end
    local cg = game:GetService("CoreGui")
    if cg then return cg end
    return PlayerGui
end
function safeParentGui(gui)
    pcall(function()
        if type(gethui) == "function" then
            local ok, parent = pcall(gethui)
            if ok and parent then
                gui.Parent = parent
                return
            end
        end
        if protectgui then
            gui.Parent = game:GetService("CoreGui")
            pcall(function() protectgui(gui) end)
            return
        end
        gui.Parent = game:GetService("CoreGui")
    end)
    if not gui.Parent then
        pcall(function() gui.Parent = PlayerGui end)
    end
end
AdaptAutoMobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
_G.AdaptIsMobile = AdaptAutoMobile
_G.AdaptDeviceMode = AdaptAutoMobile and "MOBILE" or "PC"
for _, name in ipairs({"AdaptDuelsAdaptReconstruct", "AdaptHubPolished", "CyberHub"}) do
old = PlayerGui:FindFirstChild(name)
if old then old:Destroy() end
end
NS = 59.5
CS = 28.8
LAGGER_SPEED = 29
LAGGER_CARRY_SPEED = 15
currentSpeedMode = "Normal"
speedBoosterEnabled = true
autoCarrySpeedEnabled = false
setAutoCarrySpeedVisual = nil
_G.AdaptAutoCarryWasCarrying = false
_G.AdaptAutoCarrySavedMode = nil
autoStealEnabled = false
selectedStealMode = "Auto Steal V3"
autoStealRadius = 63
_G.AdaptStealRadii = _G.AdaptStealRadii or {["Auto Steal V3"] = 63, Semi = 9}
_G.AdaptStealRadii["Auto Steal V3"] = tonumber(_G.AdaptStealRadii["Auto Steal V3"] or _G.AdaptStealRadii.Normal) or 63
autoStealRadiusBox = nil
selectedAimbotMode = "Normal"
AIMBOT_SPEED = 58
LAGGER_AIMBOT_SPEED = 40
_G.AdaptAntiBypassAimbotSpeed = _G.AdaptAntiBypassAimbotSpeed or 58
if _G.AdaptAntiBypassLaggerAimbotSpeed == nil or tonumber(_G.AdaptAntiBypassLaggerAimbotSpeed) == 58 then _G.AdaptAntiBypassLaggerAimbotSpeed = 40 end
autoSwingEnabled = false
mirrorTPDownEnabled = false
_G.AdaptNormalAimbotOn = _G.AdaptNormalAimbotOn or false
_G.AdaptAntiBypassAimbotOn = _G.AdaptAntiBypassAimbotOn or false
antiDesyncAutoSwingEnabled = false
_G.AdaptAntiDesyncAimbotOn = _G.AdaptAntiDesyncAimbotOn or false
ANTI_DESYNC_AIMBOT_SPEED = 58
batCounterEnabled = false
medCounterEnabled = false
antiKickEnabled = false
setSafeModeVisual = nil
autoResetOnMedEnabled = false
espEnabled = false
showTracerEnabled = false
ragdollCountdownEnabled = true
fpsBoostEnabled = false
antiLagVisualEnabled = false
nukeOptimiserEnabled = false
fovEnabled = false
fovValue = 70
noCamCollisionEnabled = false
_G.AdaptNoPlayerCollisionEnabled = _G.AdaptNoPlayerCollisionEnabled or false
customFontVisualEnabled = false
_G.AdaptCustomFontSelected = _G.AdaptCustomFontSelected or "None"
skyTheme = "Night"
setPlayerESPVisual = nil
setTracerESPVisual = nil
setRagdollCountdownVisual = nil
setFPSBoostVisual = nil
setAntiLagVisual = nil
setNukeOptimiserVisual = nil
setFOVVisual = nil
setNoCamCollisionVisual = nil
_G.AdaptSetNoPlayerCollisionVisual = _G.AdaptSetNoPlayerCollisionVisual or nil
setCustomFontVisual = nil
skyValueLabel = nil
autoLeftEnabled = false
autoRightEnabled = false
DEFAULT_SPEED_KEYBINDS = {
SpeedToggle = Enum.KeyCode.Q,
LaggerToggle = Enum.KeyCode.R,
DropBrainrot = Enum.KeyCode.X,
Aimbot = Enum.KeyCode.E,
AntiDesyncAimbot = Enum.KeyCode.V,
AutoLeft = Enum.KeyCode.Z,
AutoRight = Enum.KeyCode.C,
ToggleUI = Enum.KeyCode.LeftControl,
}
DEFAULT_TP_DOWN_KEYBIND = Enum.KeyCode.F
speedKeybinds = {
SpeedToggle = DEFAULT_SPEED_KEYBINDS.SpeedToggle,
LaggerToggle = DEFAULT_SPEED_KEYBINDS.LaggerToggle,
DropBrainrot = DEFAULT_SPEED_KEYBINDS.DropBrainrot,
Aimbot = DEFAULT_SPEED_KEYBINDS.Aimbot,
AntiDesyncAimbot = DEFAULT_SPEED_KEYBINDS.AntiDesyncAimbot,
AutoLeft = DEFAULT_SPEED_KEYBINDS.AutoLeft,
AutoRight = DEFAULT_SPEED_KEYBINDS.AutoRight,
ToggleUI = DEFAULT_SPEED_KEYBINDS.ToggleUI,
}
speedKeybindButtons = {}
listeningForSpeedKey = nil
autoTPEnabled = false
autoTPHeight = 20
autoTPConn = nil
autoTPLastRun = 0
autoTPClickDebounce = false
tpDownKeybind = Enum.KeyCode.F
tpDownKeybindButton = nil
listeningForTPDownKey = false
keybindListenStartedAt = 0
setAutoTPVisual = nil
function doAutoTPDown(force)
    local char = LP.Character
    if not char then return end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    local hum2 = char:FindFirstChildOfClass("Humanoid")
    if not hum2 then return end
    if not force then
        if hum2.FloorMaterial ~= Enum.Material.Air then return end
        if not (hrp.Position.Y >= (tonumber(autoTPHeight) or 20)) then return end
    end
    local yaw = select(2, hrp.CFrame:ToEulerAnglesYXZ())
    hrp.CFrame = CFrame.new(hrp.Position.X, -7.00, hrp.Position.Z) * CFrame.Angles(0, yaw, 0)
    hrp.AssemblyLinearVelocity = Vector3.zero
    hrp.AssemblyAngularVelocity = Vector3.zero
    pcall(function() hrp.Velocity = Vector3.zero end)
    pcall(function() hrp.RotVelocity = Vector3.zero end)
end
local function _clearAutoTPConnection()
if autoTPConn then
pcall(function() autoTPConn:Disconnect() end)
pcall(function() task.cancel(autoTPConn) end)
autoTPConn = nil
end
end
local function startAutoTP()
autoTPEnabled = true
_clearAutoTPConnection()
autoTPLastRun = 0
autoTPConn = RunService.Heartbeat:Connect(function()
if not autoTPEnabled then
_clearAutoTPConnection()
return
end
local now = tick()
if now - autoTPLastRun < 0.1 then return end
autoTPLastRun = now
pcall(function() doAutoTPDown(false) end)
end)
if setAutoTPVisual then setAutoTPVisual(true) end
end
local function stopAutoTP()
autoTPEnabled = false
_clearAutoTPConnection()
if setAutoTPVisual then setAutoTPVisual(false) end
end
local function runTPFloor()
pcall(function() doAutoTPDown(true) end)
end
local function toggleAutoTP(on)
if on then
startAutoTP()
else
stopAutoTP()
end
do end
end
function _G.AdaptStopAutoTPForAction()
if autoTPEnabled then
stopAutoTP()
pcall(function() if setAutoTPVisual then setAutoTPVisual(false) end end)
do end
end
end
local dropBrainrotActive = false
local _adaptDropConns = {}
_G.AdaptDropMode = (_G.AdaptDropMode == "Jump Drop") and "Jump Drop" or "Stand Drop"
local _xDropLastInvoke = 0
local _xDropConn = nil
local function stopDropBrainrot()
    dropBrainrotActive = false
    if _xDropConn then
        pcall(function() _xDropConn:Disconnect() end)
        _xDropConn = nil
    end
    for _, t in ipairs(_adaptDropConns) do
        if type(t) == "thread" then pcall(task.cancel, t)
        elseif typeof(t) == "RBXScriptConnection" then pcall(function() t:Disconnect() end) end
    end
    _adaptDropConns = {}
    local c = LP.Character
    if c then
        local root = c:FindFirstChild("HumanoidRootPart")
        if root then
            root.AssemblyLinearVelocity = Vector3.zero
            root.AssemblyAngularVelocity = Vector3.zero
        end
    end
end
local function runStandDrop()
    if dropBrainrotActive then return end
    local now = tick()
    if now - _xDropLastInvoke < 0.2 then return end
    _xDropLastInvoke = now
    if _G.AdaptStopAutoTPForAction then _G.AdaptStopAutoTPForAction() end
    local char = LP.Character
    if not char then return end
    local root = char:FindFirstChild("HumanoidRootPart")
    if not root then return end
    dropBrainrotActive = true
    local startTime = tick()
    _xDropConn = RunService.Heartbeat:Connect(function()
        local currentChar = LP.Character
        local currentRoot = currentChar and currentChar:FindFirstChild("HumanoidRootPart")
        if not currentChar or not currentRoot then
            stopDropBrainrot()
            return
        end
        if tick() - startTime >= (_G.AdaptDropAscendDuration or 0.2) then
            if _xDropConn then pcall(function() _xDropConn:Disconnect() end); _xDropConn = nil end
            local rayParams = RaycastParams.new()
            rayParams.FilterDescendantsInstances = {currentChar}
            rayParams.FilterType = Enum.RaycastFilterType.Exclude
            local rayResult = workspace:Raycast(currentRoot.Position, Vector3.new(0, -2000, 0), rayParams)
            if rayResult then
                local hum = currentChar:FindFirstChildOfClass("Humanoid")
                local offset = (hum and hum.HipHeight or 2) + (currentRoot.Size.Y / 2)
                currentRoot.CFrame = CFrame.new(currentRoot.Position.X, rayResult.Position.Y + offset, currentRoot.Position.Z)
                    * CFrame.Angles(0, select(2, currentRoot.CFrame:ToEulerAnglesYXZ()), 0)
                currentRoot.AssemblyLinearVelocity = Vector3.zero
                currentRoot.AssemblyAngularVelocity = Vector3.zero
            end
            dropBrainrotActive = false
            return
        end
        local v = currentRoot.AssemblyLinearVelocity
        local up = tonumber(_G.AdaptDropAscendSpeed) or 150
        pcall(function()
            currentRoot.AssemblyLinearVelocity = Vector3.new(v.X, up, v.Z)
        end)
    end)
    task.delay(1.0, function()
        if dropBrainrotActive then stopDropBrainrot() end
    end)
end
_G.AdaptJumpDropActive = false
_G.AdaptJumpDropAscendDuration = 0.2
_G.AdaptJumpDropAscendSpeed = 150
_G.AdaptDropAscendDuration = _G.AdaptDropAscendDuration or 0.2
_G.AdaptDropAscendSpeed    = _G.AdaptDropAscendSpeed    or 150
function _G.AdaptRunJumpDrop()
if _G.AdaptJumpDropActive then return end
if _G.AdaptStopAutoTPForAction then pcall(_G.AdaptStopAutoTPForAction) end
local char = LP.Character
local root = char and char:FindFirstChild("HumanoidRootPart")
if not char or not root then return end
_G.AdaptJumpDropActive = true
local startTime = tick()
_G.AdaptJumpDropConn = RunService.Heartbeat:Connect(function()
local currentChar = LP.Character
local currentRoot = currentChar and currentChar:FindFirstChild("HumanoidRootPart")
if not currentChar or not currentRoot then
if _G.AdaptJumpDropConn then
pcall(function() _G.AdaptJumpDropConn:Disconnect() end)
_G.AdaptJumpDropConn = nil
end
_G.AdaptJumpDropActive = false
return
end
if tick() - startTime >= _G.AdaptJumpDropAscendDuration then
if _G.AdaptJumpDropConn then
pcall(function() _G.AdaptJumpDropConn:Disconnect() end)
_G.AdaptJumpDropConn = nil
end
local rayParams = RaycastParams.new()
rayParams.FilterDescendantsInstances = {currentChar}
rayParams.FilterType = Enum.RaycastFilterType.Exclude
local rayResult = workspace:Raycast(currentRoot.Position, Vector3.new(0, -2000, 0), rayParams)
if rayResult then
local hum = currentChar:FindFirstChildOfClass("Humanoid")
local offset = (hum and hum.HipHeight or 2) + (currentRoot.Size.Y / 2)
currentRoot.CFrame = CFrame.new(currentRoot.Position.X, rayResult.Position.Y + offset, currentRoot.Position.Z)
currentRoot.AssemblyLinearVelocity = Vector3.zero
currentRoot.AssemblyAngularVelocity = Vector3.zero
end
_G.AdaptJumpDropActive = false
return
end
local _jdCur = currentRoot.AssemblyLinearVelocity
currentRoot.AssemblyLinearVelocity = Vector3.new(
_jdCur.X,
_G.AdaptJumpDropAscendSpeed,
_jdCur.Z
)
end)
end
function runDrop()
if _G.AdaptDropMode == "Jump Drop" then
_G.AdaptRunJumpDrop()
else
runStandDrop()
end
end
function runDropBrainrot()
runDrop()
end
local infJumpEnabled = false
local antiRagdollEnabled = false
local antiRagdollConn = nil
_G.AdaptAntiRagdollMode = "Zombie Hub"
_G.AdaptAntiVoidEnabled = _G.AdaptAntiVoidEnabled == true
_G.AdaptAntiVoidConnection = _G.AdaptAntiVoidConnection or nil
_G.AdaptAntiVoidSafeCFrame = _G.AdaptAntiVoidSafeCFrame or nil
function _G.AdaptAntiVoidSaveSafe()
    local char = LP.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not hum or not root or hum.Health <= 0 then return end
    if hum.FloorMaterial ~= Enum.Material.Air then
        _G.AdaptAntiVoidSafeCFrame = root.CFrame
    end
end
function _G.AdaptAntiVoidStop()
    if _G.AdaptAntiVoidConnection then
        pcall(function() _G.AdaptAntiVoidConnection:Disconnect() end)
        _G.AdaptAntiVoidConnection = nil
    end
end
function _G.AdaptAntiVoidSet(on)
    _G.AdaptAntiVoidEnabled = on == true
    _G.AdaptAntiVoidStop()
    if not _G.AdaptAntiVoidEnabled then return end
    _G.AdaptAntiVoidSaveSafe()
    _G.AdaptAntiVoidConnection = RunService.Heartbeat:Connect(function()
        local char = LP.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local root = char and char:FindFirstChild("HumanoidRootPart")
        if not _G.AdaptAntiVoidEnabled or not hum or not root or hum.Health <= 0 then return end
        local voidY = Workspace.FallenPartsDestroyHeight + 30
        if hum.FloorMaterial ~= Enum.Material.Air and root.Position.Y > voidY + 12 then
            _G.AdaptAntiVoidSafeCFrame = root.CFrame
        elseif root.Position.Y <= voidY and _G.AdaptAntiVoidSafeCFrame then
            root.AssemblyLinearVelocity = Vector3.zero
            root.AssemblyAngularVelocity = Vector3.zero
            root.CFrame = _G.AdaptAntiVoidSafeCFrame + Vector3.new(0, 4, 0)
            hum.PlatformStand = false
            hum.Sit = false
            pcall(function() hum:ChangeState(Enum.HumanoidStateType.GettingUp) end)
        end
    end)
end
local unwalkEnabled = false
local unwalkSavedAnimate = nil
local hitHarderAnimEnabled = false
local hitHarderOriginalAnims = {}
local selectedAnimationPack = "OFF"
local AnimationPacks = {
["Zombie"] = {
idle = {{"rbxassetid://616158929", 1}, {"rbxassetid://616160636", 1}},
walk = "rbxassetid://616168032",
run = "rbxassetid://616163682",
jump = "rbxassetid://616161997",
fall = "rbxassetid://616157476",
climb = "rbxassetid://616156119",
swim = "rbxassetid://616165109",
swimidle = "rbxassetid://616166655",
},
["Ninja"] = {
idle = {{"rbxassetid://656117400", 1}, {"rbxassetid://656117400", 1}},
walk = "rbxassetid://656121766",
run = "rbxassetid://656118852",
jump = "rbxassetid://656117878",
fall = "rbxassetid://656115606",
climb = "rbxassetid://656114359",
},
["Knight"] = {
idle = {{"rbxassetid://657595757", 1}, {"rbxassetid://657595757", 1}},
walk = "rbxassetid://657552124",
run = "rbxassetid://657564596",
jump = "rbxassetid://658409194",
fall = "rbxassetid://657600338",
climb = "rbxassetid://658360781",
},
["Elder"] = {
idle = {{"rbxassetid://845397899", 1}, {"rbxassetid://845397899", 1}},
walk = "rbxassetid://845403856",
run = "rbxassetid://845386501",
jump = "rbxassetid://845398858",
fall = "rbxassetid://845397673",
climb = "rbxassetid://845392038",
},
["Levitate"] = {
idle = {{"rbxassetid://616006778", 1}, {"rbxassetid://616006778", 1}},
walk = "rbxassetid://616013216",
run = "rbxassetid://616013216",
jump = "rbxassetid://616008936",
fall = "rbxassetid://616005863",
climb = "rbxassetid://616003713",
},
["Astronaut"] = {
idle = {{"rbxassetid://891621366", 1}, {"rbxassetid://891621366", 1}},
walk = "rbxassetid://891636393",
run = "rbxassetid://891636393",
jump = "rbxassetid://891627522",
fall = "rbxassetid://891617961",
climb = "rbxassetid://891609353",
},
["Pirate"] = {
idle = {{"rbxassetid://750781874", 1}, {"rbxassetid://750781874", 1}},
walk = "rbxassetid://750785693",
run = "rbxassetid://750783738",
jump = "rbxassetid://750782230",
fall = "rbxassetid://750780242",
climb = "rbxassetid://750779899",
},
["Toy"] = {
idle = {{"rbxassetid://782841498", 1}, {"rbxassetid://782841498", 1}},
walk = "rbxassetid://782843345",
run = "rbxassetid://782842708",
jump = "rbxassetid://782847020",
fall = "rbxassetid://782846423",
climb = "rbxassetid://782843869",
},
["Vampire"] = {
idle = {{"rbxassetid://1083445855", 1}, {"rbxassetid://1083445855", 1}},
walk = "rbxassetid://1083473930",
run = "rbxassetid://1083462077",
jump = "rbxassetid://1083455352",
fall = "rbxassetid://1083443587",
climb = "rbxassetid://1083439238",
},
["Werewolf"] = {
idle = {{"rbxassetid://1083195517", 1}, {"rbxassetid://1083195517", 1}},
walk = "rbxassetid://1083178339",
run = "rbxassetid://1083216690",
jump = "rbxassetid://1083218792",
fall = "rbxassetid://1083189019",
climb = "rbxassetid://1083182000",
},
["Rthro"] = {
idle = {{"rbxassetid://2510196951", 1}, {"rbxassetid://2510196951", 1}},
walk = "rbxassetid://2510202577",
run = "rbxassetid://2510198475",
jump = "rbxassetid://2510197830",
fall = "rbxassetid://2510195892",
climb = "rbxassetid://2510192778",
},
["Stylish"] = {
idle = {{"rbxassetid://616136790", 1}, {"rbxassetid://616136790", 1}},
walk = "rbxassetid://616146177",
run = "rbxassetid://616140816",
jump = "rbxassetid://616139451",
fall = "rbxassetid://616134815",
climb = "rbxassetid://616133594",
},
}
local AnimationPackList = {"OFF","Zombie","Ninja","Knight","Elder","Levitate","Astronaut","Pirate","Toy","Vampire","Werewolf","Rthro","Stylish"}
local AnimationPackIndex = 1
local OriginalAnims = {}
local animationPackValueLabel = nil
local refreshAnimationPackRow = nil
_G.AdaptAnimationSystem = _G.AdaptAnimationSystem or {
    conn = nil,
    original = nil,
    activePack = "OFF",
}
function _G.AdaptAnimGetAnimate(char)
    char = char or LP.Character
    return char and char:FindFirstChild("Animate") or nil
end
function _G.AdaptAnimReadOriginal(char)
    if _G.AdaptAnimationSystem.original then return end
    local animate = _G.AdaptAnimGetAnimate(char)
    if not animate then return end
    local function g(obj)
        return obj and obj.AnimationId or nil
    end
    _G.AdaptAnimationSystem.original = {
        idle1 = g(animate.idle and animate.idle:FindFirstChild("Animation1")),
        idle2 = g(animate.idle and animate.idle:FindFirstChild("Animation2")),
        walk = g(animate.walk and animate.walk:FindFirstChild("WalkAnim")),
        run = g(animate.run and animate.run:FindFirstChild("RunAnim")),
        jump = g(animate.jump and animate.jump:FindFirstChild("JumpAnim")),
        fall = g(animate.fall and animate.fall:FindFirstChild("FallAnim")),
        climb = g(animate.climb and animate.climb:FindFirstChild("ClimbAnim")),
        swim = g(animate.swim and animate.swim:FindFirstChild("Swim")),
        swimidle = g(animate.swimidle and animate.swimidle:FindFirstChild("SwimIdle")),
    }
end
function _G.AdaptAnimGetPack(packName)
    return AnimationPacks[packName]
end
function _G.AdaptAnimApplyPack(char, packName)
    local animate = _G.AdaptAnimGetAnimate(char)
    local pack = _G.AdaptAnimGetPack(packName)
    if not animate or not pack then return false end
    local function s(obj, id)
        if obj and id then
            obj.AnimationId = tostring(id)
        end
    end
    s(animate.idle and animate.idle:FindFirstChild("Animation1"), pack.idle and pack.idle[1] and pack.idle[1][1])
    s(animate.idle and animate.idle:FindFirstChild("Animation2"), pack.idle and pack.idle[2] and pack.idle[2][1])
    s(animate.walk and animate.walk:FindFirstChild("WalkAnim"), pack.walk)
    s(animate.run and animate.run:FindFirstChild("RunAnim"), pack.run)
    s(animate.jump and animate.jump:FindFirstChild("JumpAnim"), pack.jump)
    s(animate.fall and animate.fall:FindFirstChild("FallAnim"), pack.fall)
    s(animate.climb and animate.climb:FindFirstChild("ClimbAnim"), pack.climb)
    s(animate.swim and animate.swim:FindFirstChild("Swim"), pack.swim)
    s(animate.swimidle and animate.swimidle:FindFirstChild("SwimIdle"), pack.swimidle)
    return true
end
function _G.AdaptAnimRestore(char)
    local animate = _G.AdaptAnimGetAnimate(char)
    local o = _G.AdaptAnimationSystem.original
    if not animate or not o then return end
    local function s(obj,id)
        if obj and id then obj.AnimationId = id end
    end
    s(animate.idle and animate.idle:FindFirstChild("Animation1"), o.idle1)
    s(animate.idle and animate.idle:FindFirstChild("Animation2"), o.idle2)
    s(animate.walk and animate.walk:FindFirstChild("WalkAnim"), o.walk)
    s(animate.run and animate.run:FindFirstChild("RunAnim"), o.run)
    s(animate.jump and animate.jump:FindFirstChild("JumpAnim"), o.jump)
    s(animate.fall and animate.fall:FindFirstChild("FallAnim"), o.fall)
    s(animate.climb and animate.climb:FindFirstChild("ClimbAnim"), o.climb)
    s(animate.swim and animate.swim:FindFirstChild("Swim"), o.swim)
    s(animate.swimidle and animate.swimidle:FindFirstChild("SwimIdle"), o.swimidle)
end
function _G.AdaptAnimStop()
    if _G.AdaptAnimationSystem.conn then
        pcall(function() _G.AdaptAnimationSystem.conn:Disconnect() end)
        _G.AdaptAnimationSystem.conn = nil
    end
    _G.AdaptAnimRestore(LP.Character)
    _G.AdaptAnimationSystem.activePack = "OFF"
end
function _G.AdaptAnimStart(packName)
    if packName == "OFF" then
        _G.AdaptAnimStop()
        return
    end
    if _G.AdaptAnimationSystem.conn then
        pcall(function() _G.AdaptAnimationSystem.conn:Disconnect() end)
        _G.AdaptAnimationSystem.conn = nil
    end
    local char = LP.Character
    if not char then return end
    local pack = _G.AdaptAnimGetPack(packName)
    if not pack then return end
    _G.AdaptAnimReadOriginal(char)
    _G.AdaptAnimationSystem.activePack = packName
    task.spawn(function()
        local list = {}
        for _, v in pairs(pack) do
            if type(v) == "string" then
                table.insert(list, v)
            elseif type(v) == "table" then
                for _, a in ipairs(v) do
                    if type(a) == "table" and a[1] then
                        table.insert(list, tostring(a[1]))
                    end
                end
            end
        end
        pcall(function()
            game:GetService("ContentProvider"):PreloadAsync(list)
        end)
    end)
    _G.AdaptAnimApplyPack(char, packName)
    local hum = char:FindFirstChildOfClass("Humanoid")
    if hum then
        for _, track in ipairs(hum:GetPlayingAnimationTracks()) do
            pcall(function() track:Stop(0) end)
        end
        pcall(function()
            hum:ChangeState(Enum.HumanoidStateType.Running)
        end)
    end
    _G.AdaptAnimationSystem.conn = RunService.Heartbeat:Connect(function()
        if selectedAnimationPack == "OFF" then return end
        local c = LP.Character
        if c then
            _G.AdaptAnimApplyPack(c, selectedAnimationPack)
        end
    end)
end
function syncAnimationPackIndex()
    local found = 1
    for i, name in ipairs(AnimationPackList) do
        if name == selectedAnimationPack then
            found = i
            break
        end
    end
    AnimationPackIndex = found
end
function applyAnimationPack(packName)
    selectedAnimationPack = packName or "OFF"
    syncAnimationPackIndex()
    if selectedAnimationPack == "OFF" then
        _G.AdaptAnimStop()
    else
        _G.AdaptAnimStart(selectedAnimationPack)
    end
    if refreshAnimationPackRow then
        pcall(refreshAnimationPackRow)
    end
end
enableUnwalk = function()
    selectedAnimationPack = "OFF"
    _G.AdaptAnimStop()
end
disableUnwalk = function()
end
enableHitHarderAnim = function()
    applyAnimationPack("Zombie")
end
disableHitHarderAnim = function()
    applyAnimationPack("OFF")
end
resetAnimations = function()
    applyAnimationPack("OFF")
end
stopCurrentAnimations = function(char)
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    for _, track in ipairs(hum:GetPlayingAnimationTracks()) do
        pcall(function() track:Stop(0) end)
    end
end
getAnimate = function(char)
    return _G.AdaptAnimGetAnimate(char)
end
setAnimId = function(obj,id)
    if obj and id then obj.AnimationId = tostring(id) end
end
reloadAnimate = function(animate)
    if not animate then return end
    pcall(function()
        animate.Disabled = true
        task.wait()
        animate.Disabled = false
    end)
end
backupAnimations = function(char)
    _G.AdaptAnimReadOriginal(char)
end
LP.CharacterAdded:Connect(function(char)
    task.wait(0.5)
    _G.AdaptAnimationSystem.original = nil
    if selectedAnimationPack and selectedAnimationPack ~= "OFF" then
        _G.AdaptAnimStart(selectedAnimationPack)
    end
end)
local antiRagdollResetCooldown = 0
local function forceAntiRagdollReset()
    local char = LP.Character
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    local root = char:FindFirstChild("HumanoidRootPart")
    if not hum or not root or hum.Health <= 0 then return end
    pcall(function()
        hum:ChangeState(Enum.HumanoidStateType.GettingUp)
        root.AssemblyLinearVelocity = Vector3.zero
        root.AssemblyLinearVelocity = Vector3.zero
        root.AssemblyAngularVelocity = Vector3.zero
        for _, obj in ipairs(char:GetDescendants()) do
            if obj:IsA("Motor6D") then obj.Enabled = true end
            if obj:IsA("Constraint") then obj.Enabled = true end
        end
        if workspace.CurrentCamera then
            workspace.CurrentCamera.CameraSubject = hum
        end
        local playerScripts = LP:FindFirstChild("PlayerScripts")
        local playerModule = playerScripts and playerScripts:FindFirstChild("PlayerModule")
        if playerModule then
            local controlModuleObj = playerModule:FindFirstChild("ControlModule")
            if controlModuleObj then
                local ok, controls = pcall(require, controlModuleObj)
                if ok and controls and controls.Enable then
                    pcall(function() controls:Enable() end)
                end
            end
        end
        hum.AutoRotate = true
        hum.PlatformStand = false
        hum.Sit = false
    end)
end
local function startAntiRagdoll()
    if antiRagdollConn then return end
    antiRagdollEnabled = true
    antiRagdollConn = RunService.Heartbeat:Connect(function()
        if not antiRagdollEnabled then return end
        local char = LP.Character
        if not char then return end
        local hum = char:FindFirstChildOfClass("Humanoid")
        local root = char:FindFirstChild("HumanoidRootPart")
        if not hum or hum.Health <= 0 then return end
        local state = hum:GetState()
        local ragdolled = (state == Enum.HumanoidStateType.Physics
            or state == Enum.HumanoidStateType.Ragdoll
            or state == Enum.HumanoidStateType.FallingDown)
        if not root then return end
        local endTime = LP:GetAttribute("RagdollEndTime")
        if endTime and (endTime - workspace:GetServerTimeNow()) > 0 then
            ragdolled = true
        end
        if ragdolled then
            local now = tick()
            if now - (antiRagdollResetCooldown or 0) > 0.15 then
                antiRagdollResetCooldown = now
                pcall(function()
                    LP:SetAttribute("RagdollEndTime", workspace:GetServerTimeNow())
                end)
                for _, d in ipairs(char:GetDescendants()) do
                    if d:IsA("BallSocketConstraint") or
                       (d:IsA("Attachment") and d.Name:find("RagdollAttachment")) then
                        d:Destroy()
                    end
                end
                for _, obj in ipairs(char:GetDescendants()) do
                    if obj:IsA("Motor6D") and not obj.Enabled then
                        obj.Enabled = true
                    end
                end
                if hum.Health > 0 then
                    hum:ChangeState(Enum.HumanoidStateType.Running)
                end
                workspace.CurrentCamera.CameraSubject = hum
                root.Anchored = false
                root.AssemblyLinearVelocity = Vector3.zero
                root.AssemblyAngularVelocity = Vector3.zero
            end
        end
    end)
end
local function stopAntiRagdoll()
    antiRagdollEnabled = false
    if antiRagdollConn then
        antiRagdollConn:Disconnect()
        antiRagdollConn = nil
    end
end
local function setAntiRagdoll(on)
    if on then
        startAntiRagdoll()
    else
        stopAntiRagdoll()
    end
end
_G.AdaptInfJumpMode = (_G.AdaptInfJumpMode == "Hold") and "Hold" or "Tap"
local _xIJBoosting   = false
local _xIJLastBoost  = 0
local _xIJForce      = 25
local _xIJFrames     = 2
local _xIJCooldown   = 0.12
local _xJumpHeld     = false
local _xHoldIJConn   = nil
local _xIJNext = 0
local function _xNaturalJumpSpeed(hum)
    local v = 50
    pcall(function()
        if hum.UseJumpPower then v = hum.JumpPower
        else v = math.sqrt(2 * workspace.Gravity * hum.JumpHeight) end
    end)
    return math.clamp(v, 20, 60)
end
local function _xApplyInfJumpBoost(root, hum)
    if not root or not hum then return end
    local now = tick()
    if now < _xIJNext then return end
    _xIJNext = now + 0.25 + math.random() * 0.1
    local cur = root.AssemblyLinearVelocity
    root.AssemblyLinearVelocity = Vector3.new(cur.X, _xNaturalJumpSpeed(hum), cur.Z)
end
task.spawn(function()
    local pg = LP:WaitForChild("PlayerGui", 10)
    if not pg then return end
    local function hookBtn(btn)
        if btn:IsA("GuiButton") and btn.Name == "JumpButton" and not btn:GetAttribute("XluIJHooked") then
            btn:SetAttribute("XluIJHooked", true)
            btn.MouseButton1Down:Connect(function() if infJumpEnabled then _xJumpHeld = true end end)
            btn.MouseButton1Up:Connect(function()  _xJumpHeld = false end)
            btn.MouseLeave:Connect(function()      _xJumpHeld = false end)
        end
    end
    for _, d in ipairs(pg:GetDescendants()) do hookBtn(d) end
    pg.DescendantAdded:Connect(hookBtn)
end)
UserInputService.JumpRequest:Connect(function()
    if infJumpEnabled and _G.AdaptInfJumpMode == "Tap" then
        _xJumpHeld = true
        task.delay(0.08, function() _xJumpHeld = false end)
    end
end)
UserInputService.InputBegan:Connect(function(inp, gpe)
    if gpe then return end
    if infJumpEnabled and inp.UserInputType == Enum.UserInputType.Keyboard and inp.KeyCode == Enum.KeyCode.Space then
        _xJumpHeld = true
    end
end)
UserInputService.InputEnded:Connect(function(inp)
    if inp.UserInputType == Enum.UserInputType.Keyboard and inp.KeyCode == Enum.KeyCode.Space then
        _xJumpHeld = false
    end
end)
RunService.Heartbeat:Connect(function()
    if not infJumpEnabled or _G.AdaptInfJumpMode ~= "Tap" then return end
    if not _xJumpHeld then return end
    local char = LP.Character
    if not char then return end
    local hum  = char:FindFirstChildOfClass("Humanoid")
    local root = char:FindFirstChild("HumanoidRootPart")
    if not hum or not root or hum.Health <= 0 then return end
    _xApplyInfJumpBoost(root, hum)
end)
local function _xStartHoldIJ()
    if _xHoldIJConn then _xHoldIJConn:Disconnect() end
    _xHoldIJConn = RunService.Heartbeat:Connect(function()
        if not infJumpEnabled or _G.AdaptInfJumpMode ~= "Hold" then return end
        local char = LP.Character
        if not char then return end
        local root = char:FindFirstChild("HumanoidRootPart")
        local hum  = char:FindFirstChildOfClass("Humanoid")
        if not root or not hum then return end
        local held = UserInputService:IsKeyDown(Enum.KeyCode.Space) or _xJumpHeld
        if held then _xApplyInfJumpBoost(root, hum) end
        local vel = root.AssemblyLinearVelocity
        if vel.Y < -120 then
            root.AssemblyLinearVelocity = Vector3.new(vel.X, -120, vel.Z)
        end
    end)
end
_xStartHoldIJ()
setInfJumpInternal = function(on)
    infJumpEnabled = on and true or false
    if not infJumpEnabled then
        _xJumpHeld   = false
        _xIJBoosting = false
    end
end
_G.AdaptAntiResetEnabled = _G.AdaptAntiResetEnabled == true
function _G.AdaptApplyAntiReset()
    pcall(function()
        StarterGui:SetCore("ResetButtonCallback", false)
    end)
end
function _G.AdaptRestoreReset()
    pcall(function()
        StarterGui:SetCore("ResetButtonCallback", true)
    end)
end
function _G.AdaptSetAntiReset(on)
    _G.AdaptAntiResetEnabled = on == true
    if _G.AdaptAntiResetEnabled then
        task.spawn(function()
            for _ = 1, 12 do
                if not _G.AdaptAntiResetEnabled then return end
                _G.AdaptApplyAntiReset()
                task.wait(0.25)
            end
        end)
    else
        _G.AdaptRestoreReset()
    end
end
_G.AdaptAntiDieHealthConn = _G.AdaptAntiDieHealthConn or nil
_G.AdaptAntiDieCharConn = _G.AdaptAntiDieCharConn or nil
function _G.AdaptHookAntiDieCharacter(char)
    if _G.AdaptAntiDieHealthConn then
        pcall(function() _G.AdaptAntiDieHealthConn:Disconnect() end)
        _G.AdaptAntiDieHealthConn = nil
    end
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    _G.AdaptAntiDieHealthConn = hum:GetPropertyChangedSignal("Health"):Connect(function()
        if not _G.AdaptAntiResetEnabled then return end
        if hum.Health <= 0 then
            pcall(function()
                hum.Health = 1
                hum.PlatformStand = false
                hum.Sit = false
                hum:ChangeState(Enum.HumanoidStateType.GettingUp)
            end)
        end
    end)
end
if _G.AdaptAntiDieCharConn then
    pcall(function() _G.AdaptAntiDieCharConn:Disconnect() end)
end
_G.AdaptAntiDieCharConn = LP.CharacterAdded:Connect(function(char)
    task.wait(0.2)
    _G.AdaptHookAntiDieCharacter(char)
    if _G.AdaptRestoreAntiDieAfterReset then
        _G.AdaptRestoreAntiDieAfterReset = false
        task.wait(0.35)
        _G.AdaptSetAntiReset(true)
        if _G.AdaptAntiResetVisual then
            pcall(function() _G.AdaptAntiResetVisual(true) end)
        end
        do end
    end
end)
if LP.Character then
    task.defer(function()
        _G.AdaptHookAntiDieCharacter(LP.Character)
    end)
end
_G.AdaptHeadlessEnabled = _G.AdaptHeadlessEnabled == true
_G.AdaptKorbloxEnabled = _G.AdaptKorbloxEnabled == true
_G.AdaptHeadlessMeshId = "rbxassetid://1095708"
_G.AdaptKorbloxMeshId = "rbxassetid://101851696"
_G.AdaptKorbloxTextureId = "rbxassetid://101851254"
function _G.AdaptApplyHeadless(char, enabled)
    if not char then return end
    local head = char:FindFirstChild("Head")
    if not head then return end
    if enabled then
        head.Transparency = 1
        head.CanCollide = false
        local face = head:FindFirstChild("face")
        if face then face:Destroy() end
        local old = head:FindFirstChild("AdaptHeadlessMesh")
        if old then old:Destroy() end
        local mesh = Instance.new("SpecialMesh")
        mesh.Name = "AdaptHeadlessMesh"
        mesh.MeshType = Enum.MeshType.FileMesh
        mesh.MeshId = _G.AdaptHeadlessMeshId
        mesh.Scale = Vector3.new(0.001, 0.001, 0.001)
        mesh.Parent = head
    else
        head.Transparency = 0
        head.CanCollide = true
        local old = head:FindFirstChild("AdaptHeadlessMesh")
        if old then old:Destroy() end
    end
end
function _G.AdaptApplyKorblox(char, enabled)
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    if hum.RigType == Enum.HumanoidRigType.R6 then
        local leg = char:FindFirstChild("Right Leg")
        if not leg then return end
        local old = leg:FindFirstChild("AdaptKorbloxMesh")
        if old then old:Destroy() end
        if enabled then
            leg.Color = Color3.fromRGB(64,64,64)
            local mesh = Instance.new("SpecialMesh")
            mesh.Name = "AdaptKorbloxMesh"
            mesh.MeshType = Enum.MeshType.FileMesh
            mesh.MeshId = _G.AdaptKorbloxMeshId
            mesh.TextureId = _G.AdaptKorbloxTextureId
            mesh.Scale = Vector3.new(1,1,1)
            mesh.Parent = leg
        else
            leg.Color = Color3.fromRGB(255,255,255)
        end
    else
        local upper = char:FindFirstChild("RightUpperLeg")
        local lower = char:FindFirstChild("RightLowerLeg")
        local foot = char:FindFirstChild("RightFoot")
        if not upper then return end
        local oldLeg = char:FindFirstChild("AdaptKorbloxLeg")
        if oldLeg then oldLeg:Destroy() end
        if enabled then
            upper.Transparency = 1
            if lower then lower.Transparency = 1 end
            if foot then foot.Transparency = 1 end
            local kleg = Instance.new("Part")
            kleg.Name = "AdaptKorbloxLeg"
            kleg.Size = Vector3.new(1,2,1)
            kleg.Anchored = false
            kleg.CanCollide = false
            kleg.Massless = true
            kleg.Color = Color3.fromRGB(64,64,64)
            kleg.Parent = char
            local mesh = Instance.new("SpecialMesh")
            mesh.Name = "AdaptKorbloxMesh"
            mesh.MeshType = Enum.MeshType.FileMesh
            mesh.MeshId = _G.AdaptKorbloxMeshId
            mesh.TextureId = _G.AdaptKorbloxTextureId
            mesh.Scale = Vector3.new(1,1,1)
            mesh.Parent = kleg
            local weld = Instance.new("Weld")
            weld.Name = "AdaptKorbloxWeld"
            weld.Part0 = upper
            weld.Part1 = kleg
            weld.C0 = CFrame.new(0,-0.8,0)
            weld.Parent = kleg
        else
            upper.Transparency = 0
            if lower then lower.Transparency = 0 end
            if foot then foot.Transparency = 0 end
        end
    end
end
function _G.AdaptApplyCharacterVisuals(char)
    char = char or LP.Character
    if not char then return end
    pcall(function() _G.AdaptApplyHeadless(char, _G.AdaptHeadlessEnabled) end)
    pcall(function() _G.AdaptApplyKorblox(char, _G.AdaptKorbloxEnabled) end)
end
_G.AdaptBodyLockEnabled = _G.AdaptBodyLockEnabled == true
_G.AdaptBodyLockRadius = tonumber(_G.AdaptBodyLockRadius) or 60
_G.AdaptBodyLockConn = _G.AdaptBodyLockConn or nil
function _G.AdaptGetNearestBodyLockTarget()
local character = LP.Character
local root = character and character:FindFirstChild("HumanoidRootPart")
if not root then return nil end
local nearest = nil
local shortest = math.huge
for _, plr in ipairs(Players:GetPlayers()) do
if plr ~= LP and plr.Character then
local tr = plr.Character:FindFirstChild("HumanoidRootPart")
local hum = plr.Character:FindFirstChildOfClass("Humanoid")
if tr and hum and hum.Health > 0 then
local d = (tr.Position - root.Position).Magnitude
if d <= (_G.AdaptBodyLockRadius or 60) and d < shortest then
shortest = d
nearest = plr
end
end
end
end
return nearest
end
function _G.AdaptStartBodyLock()
if _G.AdaptBodyLockConn then return end
_G.AdaptBodyLockEnabled = true
_G.AdaptBodyLockConn = RunService.Heartbeat:Connect(function()
if not _G.AdaptBodyLockEnabled then return end
local character = LP.Character
local myRoot = character and character:FindFirstChild("HumanoidRootPart")
local humanoid = character and character:FindFirstChildOfClass("Humanoid")
if not myRoot or not humanoid or humanoid.Health <= 0 then return end
local target = _G.AdaptGetNearestBodyLockTarget()
if target and target.Character and target.Character:FindFirstChild("HumanoidRootPart") then
local targetPos = target.Character.HumanoidRootPart.Position
local myPos = myRoot.Position
local offset = Vector3.new(targetPos.X, myPos.Y, targetPos.Z) - myPos
if offset.Magnitude > 0.1 then
humanoid.AutoRotate = false
local lookDir = offset.Unit
local currentDir = myRoot.CFrame.LookVector
local cross = currentDir:Cross(lookDir)
local currentVel = myRoot.AssemblyAngularVelocity
myRoot.AssemblyAngularVelocity = Vector3.new(currentVel.X, cross.Y * 40, currentVel.Z)
end
else
humanoid.AutoRotate = true
end
end)
end
function _G.AdaptStopBodyLock()
_G.AdaptBodyLockEnabled = false
if _G.AdaptBodyLockConn then
pcall(function() _G.AdaptBodyLockConn:Disconnect() end)
_G.AdaptBodyLockConn = nil
end
local hum = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
if hum then
hum.AutoRotate = true
end
end
function _G.AdaptSetBodyLock(on)
_G.AdaptBodyLockEnabled = on == true
if _G.AdaptBodyLockEnabled then
_G.AdaptStartBodyLock()
else
_G.AdaptStopBodyLock()
end
if _G.AdaptBodyLockVisual then
pcall(function() _G.AdaptBodyLockVisual(_G.AdaptBodyLockEnabled) end)
end
end
LP.CharacterAdded:Connect(function()
if _G.AdaptBodyLockEnabled then
task.wait(0.3)
_G.AdaptStopBodyLock()
_G.AdaptStartBodyLock()
end
end)
local currentBackground = 0
local aceGuiScaleValue = AdaptAutoMobile and 0.67 or 1.00
local aceProgressBarScaleValue = AdaptAutoMobile and 0.83 or 1.00
CONFIG_FILE = "AdaptDuels_MainGUI_Config_DefaultsV2.json"
KEYBINDS_CONFIG_FILE = "AdaptDuels_Keybinds_DefaultsV2.json"
_ace_isfile = isfile or (syn and syn.isfile) or function(path)
local ok, result = pcall(function() return readfile(path) end)
return ok and result ~= nil
end
_ace_readfile = readfile or (syn and syn.readfile)
_ace_writefile = writefile or (syn and syn.writefile)
canSaveConfig = (type(_ace_readfile) == "function" and type(_ace_writefile) == "function")
selectedIntroMusic = selectedIntroMusic or 1
_introEnabled = (_introEnabled ~= false)
setIntroVisual = nil
setIntroSongVisual = nil
INTRO_MUSIC_OPTIONS = INTRO_MUSIC_OPTIONS or {
{name="Song 1", url="https://files.catbox.moe/mzvrir.mp3", file="AdaptDuelsIntroSong_1.mp3"},
{name="Song 2", url="https://files.catbox.moe/2a7jyx.mp3", file="AdaptDuelsIntroSong_2.mp3"},
{name="Song 3", url="https://files.catbox.moe/rcgr9f.mp3", file="AdaptDuelsIntroSong_3.mp3"},
{name="Song 4", url="https://files.catbox.moe/iknfuh.mp3", file="AdaptDuelsIntroSong_4.mp3"},
{name="Song 5", url="https://files.catbox.moe/6eigoh.mp3", file="AdaptDuelsIntroSong_5.mp3"},
{name="Song 6", url="https://files.catbox.moe/dvjtjk.mp3", file="AdaptDuelsIntroSong_6.mp3"},
{name="Song 7", url="https://files.catbox.moe/iyw1cb.mp3", file="AdaptDuelsIntroSong_7.mp3"},
}
function getIntroSongName()
local opt = INTRO_MUSIC_OPTIONS[selectedIntroMusic]
return opt and opt.name or "No Songs Added"
end
introPreviewSound = nil
introPlaybackSound = nil
introPreviewToken = 0
introPlaybackToken = 0
introSongCache = introSongCache or {}
introSongDownloading = introSongDownloading or {}
function stopIntroPreview()
introPreviewToken = introPreviewToken + 1
if introPreviewSound then
pcall(function() introPreviewSound:Stop() end)
pcall(function() introPreviewSound:Destroy() end)
introPreviewSound = nil
end
end
function stopIntroPlayback()
introPlaybackToken = introPlaybackToken + 1
if introPlaybackSound then
pcall(function() introPlaybackSound:Stop() end)
pcall(function() introPlaybackSound:Destroy() end)
introPlaybackSound = nil
end
end
function _safeNotify(msg)
if showActionNotification then pcall(function() showActionNotification(msg) end) end
end
function _getIntroHttp()
    if type(request) == "function" then return request end
    if type(http_request) == "function" then return http_request end
    if syn and type(syn.request) == "function" then return syn.request end
    return nil
end

local function _downloadIntroFile(url, fileName)
    if type(writefile) ~= "function" then return false end
    local body = nil
    local req = _getIntroHttp()
    if req then
        local ok, res = pcall(req, {Url=url, Method="GET"})
        if ok and res then
            body = res.Body or res.body
            if (not body or #body == 0) and res.StatusCode and tonumber(res.StatusCode) and tonumber(res.StatusCode) >= 300 then
                body = nil
            end
        end
    end
    if not body then
        local ok, data = pcall(function() return game:HttpGet(url) end)
        if ok and data and #data > 0 then body = data end
    end
    if not body or #body == 0 then return false end
    local ok = pcall(function() writefile(fileName, body) end)
    return ok
end

function cacheIntroSong(option, allowDownload)
    if not option or not option.url or option.url == "" then return nil end
    if type(getcustomasset) ~= "function" or type(writefile) ~= "function" then return nil end
    local fileName = option.file or ("ApexIntroMusic_" .. tostring(option.name or "song") .. ".mp3")

    if introSongCache[fileName] then return introSongCache[fileName] end

    local exists = false
    if type(isfile) == "function" then
        pcall(function() exists = isfile(fileName) end)
    end

    if not exists and allowDownload ~= false then
        if introSongDownloading[fileName] then
            local waitStart = tick()
            while introSongDownloading[fileName] and tick() - waitStart < 15 do
                task.wait(0.05)
            end
            pcall(function() exists = isfile and isfile(fileName) end)
        else
            introSongDownloading[fileName] = true
            _downloadIntroFile(option.url, fileName)
            introSongDownloading[fileName] = nil
            pcall(function() exists = isfile and isfile(fileName) end)
        end
    end

    if not exists then return nil end

    local ok, asset = pcall(function() return getcustomasset(fileName) end)
    if ok and asset and tostring(asset) ~= "" then
        introSongCache[fileName] = tostring(asset)
        return introSongCache[fileName]
    end
    return nil
end

function preloadIntroSongs()
    ADAPT_INTRO_MUSIC_OPTIONS = INTRO_MUSIC_OPTIONS
    if not INTRO_MUSIC_OPTIONS[selectedIntroMusic] then selectedIntroMusic = 1 end
end

function _makeIntroSound(soundId, name)
    if not soundId or tostring(soundId) == "" then return nil end
    local sound = Instance.new("Sound")
    sound.Name = name or "ApexIntroMusic"
    sound.SoundId = tostring(soundId)
    sound.Volume = 0.8
    sound.Looped = false
    sound.Parent = SoundService
    return sound
end

function previewIntroMusic(index)
    stopIntroPreview()
    stopIntroPlayback()
    index = tonumber(index) or selectedIntroMusic or 1
    local option = INTRO_MUSIC_OPTIONS[index]
    if not option then _safeNotify("INTRO SONG NOT FOUND"); return end
    local token = introPreviewToken
    task.spawn(function()
        local soundId = cacheIntroSong(option, true)
        if token ~= introPreviewToken then return end
        if not soundId then _safeNotify("SONG FAILED TO LOAD"); return end
        local sound = _makeIntroSound(soundId, "ApexIntroPreview_" .. tostring(token))
        if not sound then _safeNotify("SONG FAILED TO LOAD"); return end
        introPreviewSound = sound
        pcall(function() sound:Play() end)
        task.delay(15, function()
            if token == introPreviewToken then stopIntroPreview() end
        end)
    end)
end

function playIntroMusic()
    stopIntroPreview()
    stopIntroPlayback()
    if not _introEnabled then return end
    local index = tonumber(selectedIntroMusic) or 1
    local option = INTRO_MUSIC_OPTIONS[index] or INTRO_MUSIC_OPTIONS[1]
    if not option then return end
    local token = introPlaybackToken
    task.spawn(function()
        local soundId = cacheIntroSong(option, true)
        if token ~= introPlaybackToken or not _introEnabled then return end
        if not soundId then
            _safeNotify("INTRO SONG FAILED TO LOAD")
            return
        end
        local sound = _makeIntroSound(soundId, "ApexIntroMusic_" .. tostring(token))
        if not sound then return end
        introPlaybackSound = sound
        pcall(function() sound:Play() end)
        task.delay(15, function()
            if token == introPlaybackToken then stopIntroPlayback() end
        end)
    end)
end

preloadIntroSongs()

savedConfig = {}
_G.AdaptGuiLocked = _G.AdaptGuiLocked == true
if _G.AdaptHideMobileButtons == nil then
_G.AdaptHideMobileButtons = not AdaptAutoMobile
else
_G.AdaptHideMobileButtons = _G.AdaptHideMobileButtons == true
_G.AdaptMobileButtonScale = tonumber(_G.AdaptMobileButtonScale) or 0.75
end
_G.AdaptMobileButtonScale = tonumber(_G.AdaptMobileButtonScale) or (AdaptAutoMobile and 0.90 or 1.00)
_G.AdaptMobileButtonPositions = _G.AdaptMobileButtonPositions or {}
_G.AdaptMobileButtonImage = _G.AdaptMobileButtonImage or ""
_G.AdaptMobileButtonShape = _G.AdaptMobileButtonShape or "ROUNDED"
_G.AdaptStealUIImage = _G.AdaptStealUIImage or ""
savedMainPositionTable = nil
savedMiniPositionTable = nil
function udim2ToTable(u)
return {xs = u.X.Scale, xo = u.X.Offset, ys = u.Y.Scale, yo = u.Y.Offset}
end
function tableToUDim2(t, fallback)
if type(t) == "table" then
return UDim2.new(tonumber(t.xs) or 0, tonumber(t.xo) or 0, tonumber(t.ys) or 0, tonumber(t.yo) or 0)
end
return fallback
end
function collectAdaptMobileButtonPositions()
local out = {}
for key, entry in pairs(_G.AdaptMobileButtonRefs or {}) do
local holder = entry and entry.holder
if holder then out[key] = udim2ToTable(holder.Position) end
end
if next(out) == nil and type(_G.AdaptMobileButtonPositions) == "table" then
return _G.AdaptMobileButtonPositions
end
_G.AdaptMobileButtonPositions = out
return out
end
function keyToString(key)
if not key then return "None" end
return tostring(key):gsub("Enum.KeyCode.", "")
end
function stringToKeyCode(value)
if type(value) ~= "string" or value == "" or value == "None" then return nil end
return Enum.KeyCode[value]
end
function keybindsToTable()
local out = {}
for keyId in pairs(DEFAULT_SPEED_KEYBINDS) do
out[keyId] = keyToString(speedKeybinds[keyId])
end
for keyId, key in pairs(speedKeybinds) do
out[keyId] = keyToString(key)
end
return out
end
function collectAdaptKeybindConfig()
return {
keybinds = keybindsToTable(),
tpDownKeybind = keyToString(tpDownKeybind),
}
end
function applySavedKeybinds(t)
if type(t) ~= "table" then return end
for keyId in pairs(speedKeybinds) do
if t[keyId] ~= nil then
speedKeybinds[keyId] = stringToKeyCode(t[keyId])
end
end
end
function applyDefaultAdaptKeybinds()
for keyId, key in pairs(DEFAULT_SPEED_KEYBINDS) do
speedKeybinds[keyId] = key
end
tpDownKeybind = DEFAULT_TP_DOWN_KEYBIND
end
function collectAdaptConfig()
return {
mainPosition = savedMainPositionTable,
keybinds = keybindsToTable(),
tpDownKeybind = keyToString(tpDownKeybind),
NS = NS,
CS = CS,
LAGGER_SPEED = LAGGER_SPEED,
LAGGER_CARRY_SPEED = LAGGER_CARRY_SPEED,
currentSpeedMode = currentSpeedMode,
dropMode = _G.AdaptDropMode,
autoCarrySpeedEnabled = autoCarrySpeedEnabled == true,
autoTPEnabled = autoTPEnabled,
autoTPHeight = autoTPHeight,
infJumpEnabled = infJumpEnabled,
infJumpMode = _G.AdaptInfJumpMode,
antiRagdollEnabled = antiRagdollEnabled,
antiRagdollMode = _G.AdaptAntiRagdollMode,
antiVoidEnabled = _G.AdaptAntiVoidEnabled == true,
antiResetEnabled = _G.AdaptAntiResetEnabled == true,
selectedAnimationPack = selectedAnimationPack,
selectedMoreAnimationBundle = _G.AdaptSelectedMoreAnimationBundle,
selectedStealMode = selectedStealMode,
autoStealEnabled = autoStealEnabled,
autoStealRadius = autoStealRadius,
aceStealRadii = _G.AdaptStealRadii,
selectedAimbotMode = selectedAimbotMode,
AIMBOT_SPEED = AIMBOT_SPEED,
LAGGER_AIMBOT_SPEED = LAGGER_AIMBOT_SPEED,
ANTI_BYPASS_AIMBOT_SPEED = _G.AdaptAntiBypassAimbotSpeed,
ANTI_BYPASS_LAGGER_AIMBOT_SPEED = _G.AdaptAntiBypassLaggerAimbotSpeed,
ANTI_DESYNC_AIMBOT_SPEED = ANTI_DESYNC_AIMBOT_SPEED,
autoSwingEnabled = autoSwingEnabled,
mirrorTPDownEnabled = mirrorTPDownEnabled,
normalAimbotEnabled = _G.AdaptNormalAimbotOn == true,
antiBypassAimbotEnabled = _G.AdaptAntiBypassAimbotOn == true,
antiDesyncAutoSwingEnabled = antiDesyncAutoSwingEnabled,
antiDesyncAimbotEnabled = _G.AdaptAntiDesyncAimbotOn == true,
batCounterEnabled = batCounterEnabled,
medCounterEnabled = medCounterEnabled,
safeMode = antiKickEnabled == true,
autoResetOnMedEnabled = autoResetOnMedEnabled,
espEnabled = espEnabled,
showTracerEnabled = showTracerEnabled,
ragdollCountdownEnabled = ragdollCountdownEnabled,
fpsBoostEnabled = fpsBoostEnabled,
antiLagVisualEnabled = antiLagVisualEnabled,
nukeOptimiserEnabled = nukeOptimiserEnabled,
fovEnabled = fovEnabled,
fovValue = fovValue,
noCamCollisionEnabled = noCamCollisionEnabled,
noPlayerCollisionEnabled = _G.AdaptNoPlayerCollisionEnabled,
customFontVisualEnabled = (_G.AdaptCustomFontSelected or "None") ~= "None",
customFontSelected = _G.AdaptCustomFontSelected or "None",
skyTheme = skyTheme,
autoLeftEnabled = autoLeftEnabled,
autoRightEnabled = autoRightEnabled,
currentBackground = currentBackground,
bodyLockEnabled = _G.AdaptBodyLockEnabled == true,
bodyLockRadius = tonumber(_G.AdaptBodyLockRadius) or 60,
mobileButtonScale = tonumber(_G.AdaptMobileButtonScale) or 0.75,
guiScaleValue = tonumber(_G.AdaptGuiScaleValue) or tonumber(adaptGuiScaleValue) or tonumber(aceGuiScaleValue) or 0.52,
stealUiScaleValue = tonumber(_G.AdaptProgressBarScaleValue) or tonumber(adaptProgressBarScaleValue) or tonumber(aceProgressBarScaleValue) or 0.83,
headlessEnabled = _G.AdaptHeadlessEnabled == true,
korbloxEnabled = _G.AdaptKorbloxEnabled == true,
currentThemeName = _G.AdaptThemeName,
aceGuiScaleValue = aceGuiScaleValue,
aceProgressBarScaleValue = aceProgressBarScaleValue,
introEnabled = _introEnabled == true,
selectedIntroMusic = selectedIntroMusic,
guiLocked = _G.AdaptGuiLocked == true,
hideMobileButtons = _G.AdaptHideMobileButtons == true,
aceMobileButtonScale = _G.AdaptMobileButtonScale,
mobileButtonPositions = collectAdaptMobileButtonPositions(),
mobileButtonImage = _G.AdaptMobileButtonImage or "",
mobileButtonShape = _G.AdaptMobileButtonShape or "ROUNDED",
stealUIImage = _G.AdaptStealUIImage or "",
autoStealV3Radius = tonumber((_G.AdaptStealRadii and _G.AdaptStealRadii["Auto Steal V3"]) or autoStealRadius) or 63,
aceStealRadii = {
    ["Auto Steal V3"] = tonumber((_G.AdaptStealRadii and _G.AdaptStealRadii["Auto Steal V3"]) or autoStealRadius) or 63,
    Semi = tonumber((_G.AdaptStealRadii and _G.AdaptStealRadii.Semi) or 9) or 9,
},
duelMode = _G.AdaptDuelMode or "half",
autoMoveSpeed = tonumber(_G.AdaptAutoMoveSpeed) or 60,
autoMoveCarrySpeed = tonumber(_G.AdaptAutoMoveCarrySpeed) or 30,
stretchValue = tonumber(_G.AdaptStretchValue) or 0.7,
stretchPreset = _G.AdaptStretchPreset or "Medium",
avatarChangerUserId = (_G.AdaptAvatarChangerCleared and 0) or ((_G.AdaptAvatarChangerState and _G.AdaptAvatarChangerState.lastUserId) or 0),
avatarChangerUsername = (_G.AdaptAvatarChangerCleared and "") or ((_G.AdaptAvatarChangerState and _G.AdaptAvatarChangerState.lastUsername) or ""),
}
end
function saveAdaptConfig()
if not canSaveConfig then return end
pcall(function()
_ace_writefile(CONFIG_FILE, HttpService:JSONEncode(collectAdaptConfig()))
_ace_writefile(KEYBINDS_CONFIG_FILE, HttpService:JSONEncode(collectAdaptKeybindConfig()))
end)
end
function loadAdaptConfig()
_G.AdaptManualSaveConfig = saveAdaptConfig
if _G.AdaptGuiScaleValue then
pcall(function()
if adaptGuiScaleValue ~= nil then adaptGuiScaleValue = tonumber(_G.AdaptGuiScaleValue) or adaptGuiScaleValue end
if aceGuiScaleValue ~= nil then aceGuiScaleValue = tonumber(_G.AdaptGuiScaleValue) or aceGuiScaleValue end
end)
end
if _G.AdaptProgressBarScaleValue then
pcall(function()
if adaptProgressBarScaleValue ~= nil then adaptProgressBarScaleValue = tonumber(_G.AdaptProgressBarScaleValue) or adaptProgressBarScaleValue end
if aceProgressBarScaleValue ~= nil then aceProgressBarScaleValue = tonumber(_G.AdaptProgressBarScaleValue) or aceProgressBarScaleValue end
end)
end
if not canSaveConfig or not _ace_isfile(CONFIG_FILE) then return end
local ok, data = pcall(function()
return HttpService:JSONDecode(_ace_readfile(CONFIG_FILE))
end)
if not ok or type(data) ~= "table" then return end
savedConfig = data
local keybindData = data
pcall(function()
if _ace_isfile(KEYBINDS_CONFIG_FILE) then
local kb = HttpService:JSONDecode(_ace_readfile(KEYBINDS_CONFIG_FILE))
if type(kb) == "table" then keybindData = kb end
end
end)
savedMainPositionTable = data.mainPosition
savedMiniPositionTable = nil
_G.AdaptGuiLocked = data.guiLocked == true
if data.hideMobileButtons ~= nil then
_G.AdaptHideMobileButtons = data.hideMobileButtons == true
elseif _G.AdaptHideMobileButtons == nil then
_G.AdaptHideMobileButtons = not AdaptAutoMobile
end
_G.AdaptMobileButtonScale = tonumber(data.mobileButtonScale) or (AdaptAutoMobile and 0.90 or 1.00)
_G.AdaptMobileButtonPositions = {}
_G.AdaptMobileButtonImage = tostring(data.mobileButtonImage or "")
_G.AdaptMobileButtonShape = tostring(data.mobileButtonShape or "ROUNDED"):upper()
if _G.AdaptMobileButtonShape ~= "CIRCLE" and _G.AdaptMobileButtonShape ~= "SQUARE" and _G.AdaptMobileButtonShape ~= "ROUNDED" then
_G.AdaptMobileButtonShape = "ROUNDED"
end
_G.AdaptStealUIImage = tostring(data.stealUIImage or "")
if data.autoStealV3Radius ~= nil then
    _G.AdaptStealRadii = _G.AdaptStealRadii or {}
    _G.AdaptStealRadii["Auto Steal V3"] = tonumber(data.autoStealV3Radius) or 63
    if selectedStealMode == "Auto Steal V3" then
        autoStealRadius = _G.AdaptStealRadii["Auto Steal V3"]
        if autoStealRadiusBox then
            autoStealRadiusBox.Text = tostring(autoStealRadius)
        end
    end
end
_G.AdaptDuelMode = (tostring(data.duelMode or "half") == "full") and "full" or "half"
_G.AdaptAutoMoveSpeed = tonumber(data.autoMoveSpeed) or _G.AdaptAutoMoveSpeed or 60
_G.AdaptAutoMoveCarrySpeed = tonumber(data.autoMoveCarrySpeed) or _G.AdaptAutoMoveCarrySpeed or 30
_G.AdaptStretchValue = tonumber(data.stretchValue) or _G.AdaptStretchValue or 0.7
_G.AdaptStretchPreset = tostring(data.stretchPreset or _G.AdaptStretchPreset or "Medium")
_G.AdaptSavedAvatarChangerUserId = tonumber(data.avatarChangerUserId)
if _G.AdaptSavedAvatarChangerUserId == 0 then _G.AdaptSavedAvatarChangerUserId = nil; _G.AdaptAvatarChangerCleared = true else _G.AdaptAvatarChangerCleared = false end
_G.AdaptSavedAvatarChangerUsername = tostring(data.avatarChangerUsername or "")
applySavedKeybinds(keybindData.keybinds)
if keybindData.tpDownKeybind ~= nil then
if tostring(keybindData.tpDownKeybind) == "None" then
tpDownKeybind = nil
else
tpDownKeybind = stringToKeyCode(keybindData.tpDownKeybind) or DEFAULT_TP_DOWN_KEYBIND
end
end
for keyId, defaultKey in pairs(DEFAULT_SPEED_KEYBINDS) do
local savedKeys = keybindData and keybindData.keybinds
if (not savedKeys or savedKeys[keyId] == nil) and speedKeybinds[keyId] == nil then
speedKeybinds[keyId] = defaultKey
end
end
NS = tonumber(data.NS) or NS
CS = tonumber(data.CS) or CS
LAGGER_SPEED = tonumber(data.LAGGER_SPEED) or LAGGER_SPEED
LAGGER_CARRY_SPEED = tonumber(data.LAGGER_CARRY_SPEED) or LAGGER_CARRY_SPEED
currentSpeedMode = data.currentSpeedMode or currentSpeedMode
_G.AdaptDropMode = (data.dropMode == "Jump Drop") and "Jump Drop" or "Stand Drop"
if currentSpeedMode ~= "Normal" and currentSpeedMode ~= "Carry" and currentSpeedMode ~= "Lagger" and currentSpeedMode ~= "Lagger Carry" then currentSpeedMode = "Normal" end
autoCarrySpeedEnabled = data.autoCarrySpeedEnabled == true
autoTPEnabled = data.autoTPEnabled == true
autoTPHeight = tonumber(data.autoTPHeight) or autoTPHeight
infJumpEnabled = data.infJumpEnabled == true
_G.AdaptInfJumpMode = (data.infJumpMode == "Hold") and "Hold" or "Tap"
antiRagdollEnabled = data.antiRagdollEnabled == true
_G.AdaptAntiRagdollMode = (data.antiRagdollMode == "V2") and "V2" or "V1"
_G.AdaptAntiVoidEnabled = data.antiVoidEnabled == true
_G.AdaptAntiResetEnabled = data.antiResetEnabled == true
selectedAnimationPack = data.selectedAnimationPack or selectedAnimationPack
_G.AdaptSelectedMoreAnimationBundle = data.selectedMoreAnimationBundle
selectedStealMode = data.selectedStealMode or selectedStealMode
if selectedStealMode == "Auto Steal V3" then selectedStealMode = "Auto Steal V3" end
if selectedStealMode ~= "Semi" then selectedStealMode = "Auto Steal V3" end
autoStealEnabled = data.autoStealEnabled == true
if type(data.aceStealRadii) == "table" then
_G.AdaptStealRadii["Auto Steal V3"] = tonumber(
    data.aceStealRadii["Auto Steal V3"]
    or data.aceStealRadii.Normal
    or data.autoStealV3Radius
) or _G.AdaptStealRadii["Auto Steal V3"] or 63
_G.AdaptStealRadii.Semi = tonumber(data.aceStealRadii.Semi) or _G.AdaptStealRadii.Semi or 9
end
autoStealRadius = tonumber(data.autoStealRadius) or autoStealRadius
_G.AdaptStealRadii = _G.AdaptStealRadii or {["Auto Steal V3"] = 63, Semi = 9}
if selectedStealMode == "Auto Steal V3" then
    autoStealRadius = tonumber(
        data.autoStealV3Radius
        or _G.AdaptStealRadii["Auto Steal V3"]
        or autoStealRadius
        or 63
    ) or 63
    _G.AdaptStealRadii["Auto Steal V3"] = autoStealRadius
else
    autoStealRadius = tonumber(_G.AdaptStealRadii.Semi) or 9
end
selectedAimbotMode = data.selectedAimbotMode or selectedAimbotMode
if selectedAimbotMode ~= "Anti Bypass" then selectedAimbotMode = "Normal" end
AIMBOT_SPEED = tonumber(data.AIMBOT_SPEED) or AIMBOT_SPEED
LAGGER_AIMBOT_SPEED = tonumber(data.LAGGER_AIMBOT_SPEED) or LAGGER_AIMBOT_SPEED
_G.AdaptAntiBypassAimbotSpeed = tonumber(data.ANTI_BYPASS_AIMBOT_SPEED) or _G.AdaptAntiBypassAimbotSpeed or 58
if data.ANTI_BYPASS_LAGGER_AIMBOT_SPEED == nil or tonumber(data.ANTI_BYPASS_LAGGER_AIMBOT_SPEED) == 58 then
_G.AdaptAntiBypassLaggerAimbotSpeed = 40
else
_G.AdaptAntiBypassLaggerAimbotSpeed = tonumber(data.ANTI_BYPASS_LAGGER_AIMBOT_SPEED) or 40
end
ANTI_DESYNC_AIMBOT_SPEED = tonumber(data.ANTI_DESYNC_AIMBOT_SPEED) or ANTI_DESYNC_AIMBOT_SPEED or 58
autoSwingEnabled = data.autoSwingEnabled == true
mirrorTPDownEnabled = data.mirrorTPDownEnabled == true
_G.AdaptNormalAimbotOn = data.normalAimbotEnabled == true
_G.AdaptAntiBypassAimbotOn = data.antiBypassAimbotEnabled == true
antiDesyncAutoSwingEnabled = data.antiDesyncAutoSwingEnabled == true
_G.AdaptAntiDesyncAimbotOn = data.antiDesyncAimbotEnabled == true
batCounterEnabled = data.batCounterEnabled == true
medCounterEnabled = data.medCounterEnabled == true
antiKickEnabled = data.safeMode == true
autoResetOnMedEnabled = data.autoResetOnMedEnabled == true
espEnabled = data.espEnabled == true
showTracerEnabled = false
ragdollCountdownEnabled = true
fpsBoostEnabled = data.fpsBoostEnabled == true
antiLagVisualEnabled = data.antiLagVisualEnabled == true
nukeOptimiserEnabled = data.nukeOptimiserEnabled == true
fovEnabled = data.fovEnabled == true
fovValue = tonumber(data.fovValue) or fovValue
noCamCollisionEnabled = data.noCamCollisionEnabled == true
_G.AdaptNoPlayerCollisionEnabled = data.noPlayerCollisionEnabled == true
_G.AdaptCustomFontSelected = (type(data.customFontSelected) == "string" and data.customFontSelected) or "None"
customFontVisualEnabled = _G.AdaptCustomFontSelected ~= "None"
skyTheme = (type(data.skyTheme) == "string" and data.skyTheme) or skyTheme
autoLeftEnabled = data.autoLeftEnabled == true
autoRightEnabled = data.autoRightEnabled == true
if data.introEnabled ~= nil then _introEnabled = data.introEnabled == true end
if data.selectedIntroMusic and ADAPT_INTRO_MUSIC_OPTIONS[data.selectedIntroMusic] then
selectedIntroMusic = data.selectedIntroMusic
else
selectedIntroMusic = 1
end
if autoLeftEnabled and autoRightEnabled then autoRightEnabled = false end
end
loadAdaptConfig()
local function syncAnimationPackIndex()
for i, name in ipairs(AnimationPackList) do
if name == selectedAnimationPack then
AnimationPackIndex = i
return
end
end
selectedAnimationPack = "OFF"
AnimationPackIndex = 1
end
local function applySavedAnimationPackToCharacter(char)
syncAnimationPackIndex()
if refreshAnimationPackRow then pcall(refreshAnimationPackRow) end
if not char then char = LP.Character end
if not char then return end
local animate = char:FindFirstChild("Animate") or char:WaitForChild("Animate", 6)
if not animate then return end
task.wait(0.2)
OriginalAnims = {}
unwalkSavedAnimate = nil
if selectedAnimationPack and selectedAnimationPack ~= "OFF" then
    pcall(function() applyAnimationPack(selectedAnimationPack) end)
elseif _G.AdaptSelectedMoreAnimationBundle and applyFullAnimationBundle then
    task.wait(0.15)
    pcall(function()
        applyFullAnimationBundle(_G.AdaptSelectedMoreAnimationBundle)
    end)
else
    pcall(function() resetAnimations() end)
end
end
syncAnimationPackIndex()
task.defer(function()
applySavedAnimationPackToCharacter(LP.Character)
end)
LP.CharacterAdded:Connect(function(char)
task.wait(0.65)
task.defer(function()
task.wait(0.2)
_G.AdaptApplyCharacterVisuals(char)
end)
if _G.AdaptAntiVoidEnabled then pcall(_G.AdaptAntiVoidSaveSafe) end
applySavedAnimationPackToCharacter(char)
if _G.AdaptSelectedMoreAnimationBundle then
    task.delay(1.25, function()
        if char == LP.Character and char.Parent and applyFullAnimationBundle then
            pcall(function()
                applyFullAnimationBundle(_G.AdaptSelectedMoreAnimationBundle)
            end)
        end
    end)
end
end)
_G.AdaptAutoResetOnMed = _G.AdaptAutoResetOnMed or {}
_G.AdaptAutoResetOnMed.conns = _G.AdaptAutoResetOnMed.conns or {}
_G.AdaptAutoResetOnMed.enabled = autoResetOnMedEnabled == true
_G.AdaptAutoResetOnMed.medTriggered = false
_G.AdaptAutoResetOnMed.lastFire = _G.AdaptAutoResetOnMed.lastFire or 0
_G.AdaptAutoResetOnMed.cooldown = 2.25
_G.AdaptAutoResetOnMed.charAddedConn = _G.AdaptAutoResetOnMed.charAddedConn
function _G.AdaptAutoResetShouldFire(part)
local state = _G.AdaptAutoResetOnMed
if not state or not state.enabled then return false end
if state.medTriggered then return false end
if tick() - (state.lastFire or 0) < (state.cooldown or 2.25) then return false end
if not part or not part.Parent then return false end
if part:FindFirstAncestorOfClass("Tool") or part:FindFirstAncestorOfClass("Accessory") then
return false
end
return part.Anchored and part.Transparency == 1
end
function _G.AdaptAutoResetFireOnce(part)
if not _G.AdaptAutoResetShouldFire(part) then return end
local state = _G.AdaptAutoResetOnMed
state.medTriggered = true
state.lastFire = tick()
task.delay(2.3, function()
if state.enabled then
end
end)
end
function _G.AdaptAutoResetOnAnchorChanged(part)
return part:GetPropertyChangedSignal("Anchored"):Connect(function()
_G.AdaptAutoResetFireOnce(part)
end)
end
function _G.AdaptStopAutoResetOnMed()
local state = _G.AdaptAutoResetOnMed
if not state then return end
for _, conn in ipairs(state.conns or {}) do
pcall(function()
conn:Disconnect()
end)
end
state.conns = {}
state.medTriggered = false
end
function _G.AdaptStartAutoResetOnMed(char)
local state = _G.AdaptAutoResetOnMed
if not state then return end
_G.AdaptStopAutoResetOnMed()
state.medTriggered = false
char = char or LP.Character
if not char then return end
for _, part in ipairs(char:GetDescendants()) do
if part:IsA("BasePart") then
table.insert(state.conns, _G.AdaptAutoResetOnAnchorChanged(part))
_G.AdaptAutoResetFireOnce(part)
end
end
table.insert(state.conns, char.DescendantAdded:Connect(function(part)
if part:IsA("BasePart") then
table.insert(state.conns, _G.AdaptAutoResetOnAnchorChanged(part))
_G.AdaptAutoResetFireOnce(part)
end
end))
table.insert(state.conns, char.AncestryChanged:Connect(function(_, parent)
if not parent then
state.medTriggered = false
end
end))
end
function _G.AdaptEnableAutoResetOnMed()
autoResetOnMedEnabled = true
_G.AdaptAutoResetOnMed.enabled = true
_G.AdaptStartAutoResetOnMed(LP.Character)
end
function _G.AdaptDisableAutoResetOnMed()
autoResetOnMedEnabled = false
_G.AdaptAutoResetOnMed.enabled = false
_G.AdaptStopAutoResetOnMed()
end
function _G.AdaptSetAutoResetOnMed(state, noSave)
autoResetOnMedEnabled = state == true
if autoResetOnMedEnabled then
_G.AdaptEnableAutoResetOnMed()
else
_G.AdaptDisableAutoResetOnMed()
end
if setAutoResetOnMedVisual then
setAutoResetOnMedVisual(autoResetOnMedEnabled)
end
if not noSave and saveAdaptConfig then do end end
end
function enableAutoResetOnMed()
_G.AdaptSetAutoResetOnMed(true)
end
function disableAutoResetOnMed()
_G.AdaptSetAutoResetOnMed(false)
end
function toggleAutoResetOnMed(on)
_G.AdaptSetAutoResetOnMed(on == true)
end
if not _G.AdaptAutoResetOnMed.charAddedConn then
_G.AdaptAutoResetOnMed.charAddedConn = LP.CharacterAdded:Connect(function(char)
if _G.AdaptAutoResetOnMed and _G.AdaptAutoResetOnMed.enabled then
task.wait(0.25)
_G.AdaptStartAutoResetOnMed(char)
end
end)
end
_G.AdaptCounterState = _G.AdaptCounterState or {}
_G.AdaptCounterState.batConn = nil
_G.AdaptCounterState.batDebounce = false
_G.AdaptCounterState.medConns = _G.AdaptCounterState.medConns or {}
_G.AdaptCounterState.medDebounce = false
_G.AdaptCounterState.medLastUsed = _G.AdaptCounterState.medLastUsed or 0
_G.AdaptMedusaCooldown = 25
function _G.AdaptFindMedusa()
local c = LP.Character
if not c then return nil end
for _, t in ipairs(c:GetChildren()) do
if t:IsA("Tool") then
local n = t.Name:lower()
if n:find("medusa") or n:find("head") or n:find("stone") then return t end
end
end
local bp = LP:FindFirstChild("Backpack") or LP:FindFirstChildOfClass("Backpack")
if bp then
for _, t in ipairs(bp:GetChildren()) do
if t:IsA("Tool") then
local n = t.Name:lower()
if n:find("medusa") or n:find("head") or n:find("stone") then return t end
end
end
end
return nil
end
function _G.AdaptUseMedusaCounter()
if not medCounterEnabled then return end
if _G.AdaptCounterState.medDebounce then return end
if tick() - (_G.AdaptCounterState.medLastUsed or 0) < _G.AdaptMedusaCooldown then return end
local c = LP.Character
if not c then return end
_G.AdaptCounterState.medDebounce = true
local med = _G.AdaptFindMedusa()
if not med then
_G.AdaptCounterState.medDebounce = false
return
end
if med.Parent ~= c then
local hum = c:FindFirstChildOfClass("Humanoid")
if hum then pcall(function() hum:EquipTool(med) end) end
task.wait(0.05)
end
pcall(function() med:Activate() end)
_G.AdaptCounterState.medLastUsed = tick()
_G.AdaptCounterState.medDebounce = false
end
function _G.AdaptOnMedusaAnchorChanged(part)
return part:GetPropertyChangedSignal("Anchored"):Connect(function()
if medCounterEnabled and part.Anchored and part.Transparency == 1 then
_G.AdaptUseMedusaCounter()
end
end)
end
function _G.AdaptStartMedCounter(char)
_G.AdaptStopMedCounter()
char = char or LP.Character
if not char then return end
for _, part in ipairs(char:GetDescendants()) do
if part:IsA("BasePart") then
table.insert(_G.AdaptCounterState.medConns, _G.AdaptOnMedusaAnchorChanged(part))
end
end
table.insert(_G.AdaptCounterState.medConns, char.DescendantAdded:Connect(function(part)
if part:IsA("BasePart") then
table.insert(_G.AdaptCounterState.medConns, _G.AdaptOnMedusaAnchorChanged(part))
end
end))
end
function _G.AdaptStopMedCounter()
for _, c in pairs(_G.AdaptCounterState.medConns or {}) do
pcall(function() c:Disconnect() end)
end
_G.AdaptCounterState.medConns = {}
_G.AdaptCounterState.medDebounce = false
end
_G.AdaptBatCounterSlapList = {"Bat", "Slap", "Iron Slap", "Gold Slap", "Diamond Slap", "Emerald Slap", "Ruby Slap", "Dark Matter Slap", "Flame Slap", "Nuclear Slap", "Galaxy Slap", "Glitched Slap"}
function _G.AdaptFindBatForCounter()
local c = LP.Character
if not c then return nil end
local bp = LP:FindFirstChildOfClass("Backpack") or LP:FindFirstChild("Backpack")
for _, name in ipairs(_G.AdaptBatCounterSlapList) do
local t = c:FindFirstChild(name) or (bp and bp:FindFirstChild(name))
if t then return t end
end
for _, ch in ipairs(c:GetChildren()) do
if ch:IsA("Tool") and ch.Name:lower():find("bat") then return ch end
end
if bp then
for _, ch in ipairs(bp:GetChildren()) do
if ch:IsA("Tool") and ch.Name:lower():find("bat") then return ch end
end
end
return nil
end
function _G.AdaptSwingBatForCounter(bat, char)
if not bat or not char then return end
local hum = char:FindFirstChildOfClass("Humanoid")
if bat.Parent ~= char then
if hum then pcall(function() hum:EquipTool(bat) end) end
task.wait(0.05)
end
local remote = bat:FindFirstChildOfClass("RemoteEvent") or bat:FindFirstChildOfClass("RemoteFunction")
if remote and remote:IsA("RemoteEvent") then
pcall(function() remote:FireServer() end)
task.wait(0.15)
pcall(function() remote:FireServer() end)
else
pcall(function() bat:Activate() end)
task.wait(0.15)
pcall(function() bat:Activate() end)
end
end
function _G.AdaptCounterIsRagdoll(hum)
if not hum then return false end
local st = hum:GetState()
return st == Enum.HumanoidStateType.Physics
or st == Enum.HumanoidStateType.Ragdoll
or st == Enum.HumanoidStateType.FallingDown
or hum.PlatformStand == true
end
function _G.AdaptStartBatCounter()
if _G.AdaptCounterState.batConn then return end
_G.AdaptCounterState.batDebounce = false
_G.AdaptCounterState.batConn = RunService.Heartbeat:Connect(function()
if not batCounterEnabled then return end
if _G.AdaptCounterState.batDebounce then return end
local char = LP.Character
if not char then return end
local hum = char:FindFirstChildOfClass("Humanoid")
if not hum then return end
if _G.AdaptCounterIsRagdoll(hum) then
_G.AdaptCounterState.batDebounce = true
task.spawn(function()
local bat = _G.AdaptFindBatForCounter()
if bat then _G.AdaptSwingBatForCounter(bat, char) end
task.wait(0.5)
_G.AdaptCounterState.batDebounce = false
end)
end
end)
end
function _G.AdaptStopBatCounter()
if _G.AdaptCounterState.batConn then
_G.AdaptCounterState.batConn:Disconnect()
_G.AdaptCounterState.batConn = nil
end
_G.AdaptCounterState.batDebounce = false
end
startBatCounter = _G.AdaptStartBatCounter
stopBatCounter = _G.AdaptStopBatCounter
setupMedusaCounter = _G.AdaptStartMedCounter
stopMedusaCounter = _G.AdaptStopMedCounter
_G.AdaptNoPlayerCollisionState = _G.AdaptNoPlayerCollisionState or {connections = {}}
function _G.AdaptSetOtherPlayerCollision(state)
for _, plr in ipairs(Players:GetPlayers()) do
if plr ~= LP and plr.Character then
for _, part in ipairs(plr.Character:GetDescendants()) do
if part:IsA("BasePart") then
pcall(function() part.CanCollide = state end)
end
end
end
end
end
function enableNoPlayerCollision()
if _G.AdaptNoPlayerCollisionState.running then return end
_G.AdaptNoPlayerCollisionEnabled = true
_G.AdaptNoPlayerCollisionState.running = true
for _, conn in ipairs(_G.AdaptNoPlayerCollisionState.connections or {}) do
pcall(function() conn:Disconnect() end)
end
_G.AdaptNoPlayerCollisionState.connections = {}
_G.AdaptSetOtherPlayerCollision(false)
table.insert(_G.AdaptNoPlayerCollisionState.connections, LP.CharacterAdded:Connect(function()
task.wait(0.5)
if _G.AdaptNoPlayerCollisionEnabled then _G.AdaptSetOtherPlayerCollision(false) end
end))
table.insert(_G.AdaptNoPlayerCollisionState.connections, Players.PlayerAdded:Connect(function(plr)
local c = plr.CharacterAdded:Connect(function()
task.wait(0.5)
if _G.AdaptNoPlayerCollisionEnabled then _G.AdaptSetOtherPlayerCollision(false) end
end)
table.insert(_G.AdaptNoPlayerCollisionState.connections, c)
end))
local collisionScanElapsed = 0
table.insert(_G.AdaptNoPlayerCollisionState.connections, RunService.Heartbeat:Connect(function(dt)
if not _G.AdaptNoPlayerCollisionEnabled then return end
collisionScanElapsed = collisionScanElapsed + (dt or 0)
if collisionScanElapsed < 0.25 then return end
collisionScanElapsed = 0
for _, plr in ipairs(Players:GetPlayers()) do
if plr ~= LP and plr.Character then
for _, part in ipairs(plr.Character:GetDescendants()) do
if part:IsA("BasePart") and part.CanCollide == true then
pcall(function() part.CanCollide = false end)
end
end
end
end
end))
end
function disableNoPlayerCollision()
if not _G.AdaptNoPlayerCollisionState.running then
_G.AdaptNoPlayerCollisionEnabled = false
return
end
_G.AdaptNoPlayerCollisionEnabled = false
_G.AdaptNoPlayerCollisionState.running = false
for _, conn in ipairs(_G.AdaptNoPlayerCollisionState.connections or {}) do
pcall(function() conn:Disconnect() end)
end
_G.AdaptNoPlayerCollisionState.connections = {}
_G.AdaptSetOtherPlayerCollision(true)
end
function _G.AdaptSafeModeGetCountdownLabel()
local ok, label = pcall(function()
return LP.PlayerGui
and LP.PlayerGui:FindFirstChild("DuelsMachineTopFrame")
and LP.PlayerGui.DuelsMachineTopFrame:FindFirstChild("DuelsMachineTopFrame")
and LP.PlayerGui.DuelsMachineTopFrame.DuelsMachineTopFrame:FindFirstChild("Timer")
and LP.PlayerGui.DuelsMachineTopFrame.DuelsMachineTopFrame.Timer:FindFirstChild("Label")
end)
return (ok and label) or nil
end
function _G.AdaptSafeModeCountdownNumber(text)
local t = tostring(text or ""):upper():gsub("^%s+", ""):gsub("%s+$", "")
if t == "GO" or t == "START" or t == "READY" then return true end
local n = tonumber(t)
return n ~= nil and n >= 0 and n <= 10
end
function _G.AdaptSafeModeInDuelCountdown()
local label = _G.AdaptSafeModeGetCountdownLabel()
return label and _G.AdaptSafeModeCountdownNumber(label.Text) or false
end
_G.AdaptSafeModeBlockedTools = {
bat=true, slap=true, sword=true, gun=true, pistol=true, rifle=true,
medusa=true, hammer=true, axe=true, knife=true, katana=true, blade=true, fist=true,
}
function _G.AdaptSafeModeIsCarryableTool(tool)
if not tool or not tool:IsA("Tool") then return false end
local name = tool.Name:lower()
for word in pairs(_G.AdaptSafeModeBlockedTools) do
if name:find(word, 1, true) then return false end
end
return true
end
function _G.AdaptSafeModeHoldingBrainrot()
local ok, val = pcall(function() return LP:GetAttribute("Stealing") end)
if ok and val == true then return true end
local ok2, val2 = pcall(function() return LP:GetAttribute("AntiKick") end)
if ok2 and val2 == true then return true end
local char = LP.Character
if not char then return false end
local ok3, val3 = pcall(function() return char:GetAttribute("Stealing") end)
if ok3 and val3 == true then return true end
if _G.AutoCarrySpeed and type(_G.AutoCarrySpeed.IsCarryingBrainrot) == "function" then
local okCarry, carrying = pcall(function() return _G.AutoCarrySpeed.IsCarryingBrainrot(char) end)
if okCarry and carrying then return true end
end
for _, name in ipairs({"Carrying", "IsCarrying", "Grabbed", "Holding", "StealHold", "HasGrab"}) do
local v = char:FindFirstChild(name, true)
if v then
if v:IsA("BoolValue") and v.Value then return true end
if v:IsA("ObjectValue") and v.Value then return true end
if v:IsA("StringValue") and v.Value ~= "" then return true end
end
end
for _, child in ipairs(char:GetChildren()) do
if child:IsA("Model") and child:FindFirstChildWhichIsA("BasePart", true) then
local n = child.Name:lower()
if n:find("brainrot") or n:find("animal") or n:find("carry") or n:find("grab") or n:find("steal") or n:find("hold") then
return true
end
end
end
return false
end
function _G.AdaptSafeModeIsLocked()
if not antiKickEnabled then return false end
return _G.AdaptSafeModeInDuelCountdown() or _G.AdaptSafeModeHoldingBrainrot()
end
function _G.AdaptSafeModeForceStop(reason)
local stopped = false
if _G.AdaptNormalAimbotOn and _G.AdaptStopNormalAimbot then _G.AdaptStopNormalAimbot(); stopped = true end
if _G.AdaptAntiBypassAimbotOn and _G.AdaptStopAntiBypassAimbot then _G.AdaptStopAntiBypassAimbot(false); stopped = true end
if _G.AdaptAntiDesyncAimbotOn and _G.AdaptStopAntiDesyncAimbot then _G.AdaptStopAntiDesyncAimbot(); stopped = true end
if autoLeftEnabled then
autoLeftEnabled = false
if _G.AdaptSetAutoLeftVisual then _G.AdaptSetAutoLeftVisual(false) end
if _G.AdaptStopAutoLeft then _G.AdaptStopAutoLeft() end
stopped = true
end
if autoRightEnabled then
autoRightEnabled = false
if _G.AdaptSetAutoRightVisual then _G.AdaptSetAutoRightVisual(false) end
if _G.AdaptStopAutoRight then _G.AdaptStopAutoRight() end
stopped = true
end
if stopped and showActionNotification then pcall(function() showActionNotification(reason or "SAFE MODE LOCK") end) end
end
function _G.AdaptSafeModeTryStart()
if _G.AdaptSafeModeIsLocked and _G.AdaptSafeModeIsLocked() then
_G.AdaptSafeModeForceStop("SAFE MODE LOCK")
return false
end
return true
end
_G.AdaptSafeModeMonitorStarted = _G.AdaptSafeModeMonitorStarted or false
if not _G.AdaptSafeModeMonitorStarted then
_G.AdaptSafeModeMonitorStarted = true
RunService.Heartbeat:Connect(function()
if antiKickEnabled and _G.AdaptSafeModeIsLocked and _G.AdaptSafeModeIsLocked() then
_G.AdaptSafeModeForceStop("SAFE MODE LOCK")
end
end)
end
LP.CharacterAdded:Connect(function(char)
task.wait(0.5)
if medCounterEnabled then _G.AdaptStartMedCounter(char) end
if batCounterEnabled then _G.AdaptStartBatCounter() end
end)
_G.AdaptNormalAimbot = _G.AdaptNormalAimbot or {conn = nil, target = nil, swingCooldown = false}
function _G.AdaptFindAimbotBat()
local char = LP.Character
if not char then return nil end
for _, tool in ipairs(char:GetChildren()) do
if tool:IsA("Tool") and (tool.Name:lower():find("bat") or tool.Name:lower():find("slap")) then
return tool
end
end
local bp = LP:FindFirstChild("Backpack")
if bp then
for _, tool in ipairs(bp:GetChildren()) do
if tool:IsA("Tool") and (tool.Name:lower():find("bat") or tool.Name:lower():find("slap")) then
return tool
end
end
end
return nil
end
function _G.AdaptGetClosestAimbotTarget()
local root = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
if not root then return nil end
local closest, minDist = nil, math.huge
for _, plr in ipairs(Players:GetPlayers()) do
if plr ~= LP and plr.Character then
local tRoot = plr.Character:FindFirstChild("HumanoidRootPart")
local hum = plr.Character:FindFirstChildOfClass("Humanoid")
if tRoot and hum and hum.Health > 0 then
local dist = (tRoot.Position - root.Position).Magnitude
if dist < minDist then
minDist = dist
closest = tRoot
end
end
end
end
return closest
end
function _G.AdaptGetNormalAimbotSpeed()
if currentSpeedMode == "Lagger" or currentSpeedMode == "Lagger Carry" then
return tonumber(LAGGER_AIMBOT_SPEED) or 40
end
return tonumber(AIMBOT_SPEED) or 58
end
function _G.AdaptGetAntiBypassAimbotSpeed()
if currentSpeedMode == "Lagger" or currentSpeedMode == "Lagger Carry" then
return tonumber(_G.AdaptAntiBypassLaggerAimbotSpeed) or 40
end
return tonumber(_G.AdaptAntiBypassAimbotSpeed) or 58
end
function _G.AdaptGetSelectedAimbotSpeedValues()
if selectedAimbotMode == "Anti Bypass" then
return tonumber(_G.AdaptAntiBypassAimbotSpeed) or 58, tonumber(_G.AdaptAntiBypassLaggerAimbotSpeed) or 40
end
return tonumber(AIMBOT_SPEED) or 58, tonumber(LAGGER_AIMBOT_SPEED) or 40
end
function _G.AdaptSetSelectedAimbotSpeedValues(normalValue, laggerValue)
if selectedAimbotMode == "Anti Bypass" then
if normalValue then _G.AdaptAntiBypassAimbotSpeed = normalValue end
if laggerValue then _G.AdaptAntiBypassLaggerAimbotSpeed = laggerValue end
else
if normalValue then AIMBOT_SPEED = normalValue end
if laggerValue then LAGGER_AIMBOT_SPEED = laggerValue end
end
end
function _G.AdaptRefreshAimbotSpeedBoxes()
local n, l = _G.AdaptGetSelectedAimbotSpeedValues()
if _G.AdaptAimbotSpeedBox then _G.AdaptAimbotSpeedBox.Text = tostring(n) end
if _G.AdaptLaggerAimbotSpeedBox then _G.AdaptLaggerAimbotSpeedBox.Text = tostring(l) end
end
_G.AdaptNormalAimbot = _G.AdaptNormalAimbot or {
    conn = nil,
    target = nil,
    lastScan = 0,
    attachment = nil,
    linearVelocity = nil,
}
local function _AdaptAimbotEnsureLinearVelocity(root)
    local S = _G.AdaptNormalAimbot
    if S.linearVelocity
        and S.linearVelocity.Parent
        and S.attachment
        and S.attachment.Parent == root then
        S.linearVelocity.Enabled = true
        return S.linearVelocity
    end
    if S.linearVelocity then
        pcall(function() S.linearVelocity:Destroy() end)
    end
    if S.attachment then
        pcall(function() S.attachment:Destroy() end)
    end
    local att = Instance.new("Attachment")
    att.Name = "AdaptAimbotAttachment"
    att.Parent = root
    local lv = Instance.new("LinearVelocity")
    lv.Name = "AdaptAimbotLinearVelocity"
    lv.Attachment0 = att
    lv.RelativeTo = Enum.ActuatorRelativeTo.World
    lv.ForceLimitMode = Enum.ForceLimitMode.Magnitude
    lv.MaxForce = math.huge
    lv.VectorVelocity = Vector3.zero
    lv.Enabled = true
    lv.Parent = att
    S.attachment = att
    S.linearVelocity = lv
    return lv
end
local function _AdaptAimbotReleaseLinearVelocity()
    local S = _G.AdaptNormalAimbot
    if S.linearVelocity and S.linearVelocity.Parent then
        S.linearVelocity.VectorVelocity = Vector3.zero
        S.linearVelocity.Enabled = false
    end
end
function _G.AdaptStartNormalAimbot()
    if _G.AdaptSafeModeTryStart and not _G.AdaptSafeModeTryStart() then
        return false
    end
    if _G.AdaptStopAntiBypassAimbot then
        _G.AdaptStopAntiBypassAimbot(false)
    end
    _G.AdaptAntiBypassAimbotOn = false
    if _G.AdaptNormalAimbot.conn then
        pcall(function() _G.AdaptNormalAimbot.conn:Disconnect() end)
        _G.AdaptNormalAimbot.conn = nil
    end
    _G.AdaptNormalAimbotAutoTPWasEnabled = false
    if autoTPEnabled then
        _G.AdaptNormalAimbotAutoTPWasEnabled = true
        stopAutoTP()
        if setAutoTPVisual then setAutoTPVisual(false) end
    end
    _G.AdaptNormalAimbotOn = true
    _G.AdaptNormalAimbot.target = nil
    _G.AdaptNormalAimbot.lastScan = 0
    local hum0 = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
    if hum0 then hum0.AutoRotate = false end
    _G.AdaptNormalAimbot.conn = RunService.Heartbeat:Connect(function()
        if not _G.AdaptNormalAimbotOn or selectedAimbotMode ~= "Normal" then
            return
        end
        local char = LP.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local root = char and char:FindFirstChild("HumanoidRootPart")
        if not char or not hum or not root or hum.Health <= 0 then
            return
        end
        if not char:FindFirstChildOfClass("Tool") then
            local bat = _G.AdaptFindAimbotBat()
            if bat then
                pcall(function() hum:EquipTool(bat) end)
            end
        end
        local now = tick()
        local target = _G.AdaptNormalAimbot.target
        if now - (_G.AdaptNormalAimbot.lastScan or 0) > 0.1
            or not target
            or not target.Parent then
            _G.AdaptNormalAimbot.lastScan = now
            local closest, minDist = nil, math.huge
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LP and plr.Character then
                    local tRoot = plr.Character:FindFirstChild("HumanoidRootPart")
                    local th = plr.Character:FindFirstChildOfClass("Humanoid")
                    if tRoot and th and th.Health > 0 then
                        local dist = (tRoot.Position - root.Position).Magnitude
                        if dist < minDist then
                            minDist = dist
                            closest = tRoot
                        end
                    end
                end
            end
            target = closest
            _G.AdaptNormalAimbot.target = target
        end
        if not target then
            hum.AutoRotate = true
            root.AssemblyAngularVelocity = Vector3.zero
            _AdaptAimbotReleaseLinearVelocity()
            return
        end
        local targetHum = target.Parent and target.Parent:FindFirstChildOfClass("Humanoid")
        if not targetHum or targetHum.Health <= 0 then
            _G.AdaptNormalAimbot.target = nil
            _AdaptAimbotReleaseLinearVelocity()
            return
        end
        hum.AutoRotate = false
        local targetVel = target.AssemblyLinearVelocity
        local aimTargetPos =
            target.Position
            + (targetVel * math.clamp(targetVel.Magnitude / 130, 0.05, 0.15))
            + Vector3.new(0, 1, 0)
        local look = aimTargetPos - root.Position
        local flatLook = Vector3.new(look.X, 0, look.Z)
        if look.Magnitude > 0.01 and flatLook.Magnitude > 0.01 then
            local targetYaw = math.deg(math.atan2(-flatLook.X, -flatLook.Z))
            local yawDelta = (targetYaw - root.Orientation.Y + 180) % 360 - 180
            local targetPitch = math.deg(math.atan2(look.Y, flatLook.Magnitude))
            local pitchDelta = (targetPitch - root.Orientation.X + 180) % 360 - 180
            local yawRate = math.clamp(
                math.rad(yawDelta) * 285,
                -28,
                28
            )
            local pitchRate = math.clamp(
                math.rad(pitchDelta) * 285,
                -28,
                28
            )
            local yawRad = math.rad(root.Orientation.Y)
            local rightAxis = Vector3.new(
                math.cos(yawRad),
                0,
                -math.sin(yawRad)
            )
            root.AssemblyAngularVelocity =
                Vector3.new(0, yawRate, 0)
                + (rightAxis * pitchRate)
        else
            root.AssemblyAngularVelocity = Vector3.zero
        end
        local dir = look.Magnitude > 0.01 and look.Unit or Vector3.zero
        local standPos =
            aimTargetPos
            - (dir * -2.8)
            + Vector3.new(0, 4.75, 0)
        local moveDir = standPos - root.Position
        local hDir = Vector3.new(moveDir.X, 0, moveDir.Z)
        local selectedSpeed =
            (currentSpeedMode == "Lagger" or currentSpeedMode == "Lagger Carry")
            and (tonumber(LAGGER_AIMBOT_SPEED) or 40)
            or (tonumber(AIMBOT_SPEED) or 58)
        local hVel =
            hDir.Magnitude > 0.1
            and (hDir.Unit * selectedSpeed)
            or Vector3.zero
        local verticalSpeed = 52
        local vVel =
            math.abs(moveDir.Y) > 0.1
            and Vector3.new(
                0,
                math.sign(moveDir.Y) * verticalSpeed,
                0
            )
            or Vector3.new(0, -2, 0)
        local lv = _AdaptAimbotEnsureLinearVelocity(root)
        lv.VectorVelocity = hVel + vVel
        if hDir.Magnitude > 0.5 then
            hum:Move(hDir.Unit, false)
        end
        if autoSwingEnabled then
            local bat = char:FindFirstChild("Bat") or _G.AdaptFindAimbotBat()
            if bat and bat:IsA("Tool") then
                pcall(function() bat:Activate() end)
            end
        end
    end)
    if _G.AdaptRefreshAimbotVisual then
        _G.AdaptRefreshAimbotVisual()
    end
    return true
end
function _G.AdaptStopNormalAimbot()
    _G.AdaptNormalAimbotOn = false
    if _G.AdaptNormalAimbot and _G.AdaptNormalAimbot.conn then
        pcall(function() _G.AdaptNormalAimbot.conn:Disconnect() end)
        _G.AdaptNormalAimbot.conn = nil
    end
    if _G.AdaptNormalAimbot then
        _G.AdaptNormalAimbot.target = nil
        _G.AdaptNormalAimbot.lastScan = 0
    end
    _AdaptAimbotReleaseLinearVelocity()
    local char = LP.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if root then
        root.AssemblyAngularVelocity = Vector3.zero
    end
    if hum then
        hum.AutoRotate = true
    end
    if _G.AdaptNormalAimbotAutoTPWasEnabled then
        _G.AdaptNormalAimbotAutoTPWasEnabled = false
        autoTPEnabled = true
        if setAutoTPVisual then setAutoTPVisual(true) end
        startAutoTP()
    end
    if _G.AdaptRefreshAimbotVisual then
        _G.AdaptRefreshAimbotVisual()
    end
end
_G.AdaptAntiBypassAimbot = _G.AdaptAntiBypassAimbot or {conn = nil, swingCooldown = false, prevAutoRotate = nil}
_G.AdaptAntiBypassSettings = {
SPEED = 63,
VERT_SPEED = 52,
DISTANCE = -2.8,
HEIGHT = 4.75,
V_OFFSET = 1,
TURN_SPEED = 285,
MAX_TURN_RATE = 28,
AUTO_SWING = true,
}
_G.AdaptAntiBypassSlapList = _G.AdaptAntiBypassSlapList or {"Bat","Slap","Iron Slap","Gold Slap","Diamond Slap","Emerald Slap","Ruby Slap","Dark Matter Slap","Flame Slap","Nuclear Slap","Galaxy Slap","Glitched Slap"}
function _G.AdaptAntiBypassFindBat()
local char = LP.Character
if not char then return nil end
for _, tool in ipairs(char:GetChildren()) do
if tool:IsA("Tool") then
local name = tool.Name:lower()
if name:find("bat") or name:find("slap") then return tool end
end
end
local bp = LP:FindFirstChildOfClass("Backpack")
if bp then
for _, tool in ipairs(bp:GetChildren()) do
if tool:IsA("Tool") then
local name = tool.Name:lower()
if name:find("bat") or name:find("slap") then return tool end
end
end
end
return nil
end
function _G.AdaptAntiBypassEnsureBat()
local char = LP.Character
local hum = char and char:FindFirstChildOfClass("Humanoid")
if not char or not hum then return nil end
local equipped = char:FindFirstChildOfClass("Tool")
if equipped then return equipped end
local bat = _G.AdaptAntiBypassFindBat()
if bat then pcall(function() hum:EquipTool(bat) end) end
return bat
end
function _G.AdaptAntiBypassTrySwing()
if _G.AdaptAntiBypassAimbot.swingCooldown then return end
_G.AdaptAntiBypassAimbot.swingCooldown = true
pcall(function()
local bat = _G.AdaptAntiBypassEnsureBat()
if bat and bat:IsA("Tool") then bat:Activate() end
end)
task.delay(0.3, function()
if _G.AdaptAntiBypassAimbot then _G.AdaptAntiBypassAimbot.swingCooldown = false end
end)
end
function _G.AdaptAntiBypassGetClosest()
local root = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
if not root then return nil, math.huge end
local closest, minDist = nil, math.huge
for _, plr in ipairs(Players:GetPlayers()) do
if plr ~= LP and plr.Character then
local tRoot = plr.Character:FindFirstChild("HumanoidRootPart")
local hum = plr.Character:FindFirstChildOfClass("Humanoid")
if tRoot and hum and hum.Health > 0 then
local dist = (tRoot.Position - root.Position).Magnitude
if dist < minDist then minDist, closest = dist, tRoot end
end
end
end
return closest, minDist
end
function _G.AdaptStartAntiBypassAimbot()
if _G.AdaptSafeModeTryStart and not _G.AdaptSafeModeTryStart() then return false end
if _G.AdaptStopAutoTPForAction then _G.AdaptStopAutoTPForAction() end
if _G.AdaptStopNormalAimbot then _G.AdaptStopNormalAimbot() end
_G.AdaptAntiBypassAimbotOn = true
selectedAimbotMode = "Anti Bypass"
if _G.AdaptAntiBypassAimbot.conn then _G.AdaptAntiBypassAimbot.conn:Disconnect() end
local hum0 = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
if hum0 then
_G.AdaptAntiBypassAimbot.prevAutoRotate = hum0.AutoRotate
hum0.AutoRotate = false
end
_G.AdaptAntiBypassAimbot.conn = RunService.Heartbeat:Connect(function()
if not _G.AdaptAntiBypassAimbotOn or selectedAimbotMode ~= "Anti Bypass" then return end
local char = LP.Character
local hum = char and char:FindFirstChildOfClass("Humanoid")
local root = char and char:FindFirstChild("HumanoidRootPart")
if not char or not hum or not root or hum.Health <= 0 then return end
local S = _G.AdaptAntiBypassSettings
hum.AutoRotate = false
_G.AdaptAntiBypassEnsureBat()
local target, targetDist = _G.AdaptAntiBypassGetClosest()
if not target then
root.AssemblyAngularVelocity = Vector3.zero
return
end
local aimTargetPos = target.Position + Vector3.new(0, S.V_OFFSET, 0)
local look = aimTargetPos - root.Position
local flatLook = Vector3.new(look.X, 0, look.Z)
if flatLook.Magnitude > 0.01 then
local targetYaw = math.deg(math.atan2(-flatLook.X, -flatLook.Z))
local yawDelta = (targetYaw - root.Orientation.Y + 180) % 360 - 180
local yawRate = math.clamp(yawDelta * 8, -S.MAX_TURN_RATE, S.MAX_TURN_RATE)
root.AssemblyAngularVelocity = Vector3.new(0, yawRate, 0)
else
root.AssemblyAngularVelocity = Vector3.zero
end
if look.Magnitude > 0.01 then
local dir = look.Unit
local standPos = aimTargetPos - (dir * S.DISTANCE) + Vector3.new(0, S.HEIGHT, 0)
local moveDir = standPos - root.Position
local hDir = Vector3.new(moveDir.X, 0, moveDir.Z)
local hVel = hDir.Magnitude > 0.1 and hDir.Unit * S.SPEED or Vector3.zero
local vVel = Vector3.new(0, math.clamp(moveDir.Y * 3, -S.VERT_SPEED, S.VERT_SPEED), 0)
root.AssemblyLinearVelocity = hVel + vVel
if hDir.Magnitude > 0.5 then hum:Move(hDir.Unit, false) end
end
if S.AUTO_SWING and autoSwingEnabled and targetDist < 5 then _G.AdaptAntiBypassTrySwing() end
end)
if _G.AdaptRefreshAimbotVisual then _G.AdaptRefreshAimbotVisual() end
return true
end
function _G.AdaptStopAntiBypassAimbot(keepVisual)
_G.AdaptAntiBypassAimbotOn = false
if _G.AdaptAntiBypassAimbot and _G.AdaptAntiBypassAimbot.conn then
_G.AdaptAntiBypassAimbot.conn:Disconnect()
_G.AdaptAntiBypassAimbot.conn = nil
end
if _G.AdaptAntiBypassAimbot then _G.AdaptAntiBypassAimbot.swingCooldown = false end
local char = LP.Character
local root = char and char:FindFirstChild("HumanoidRootPart")
local hum = char and char:FindFirstChildOfClass("Humanoid")
if root then
root.AssemblyLinearVelocity = Vector3.zero
root.AssemblyAngularVelocity = Vector3.zero
end
if hum then
hum.AutoRotate = (_G.AdaptAntiBypassAimbot.prevAutoRotate == nil) and true or _G.AdaptAntiBypassAimbot.prevAutoRotate
end
_G.AdaptAntiBypassAimbot.prevAutoRotate = nil
if keepVisual ~= false and _G.AdaptRefreshAimbotVisual then _G.AdaptRefreshAimbotVisual() end
end
function _G.AdaptToggleSelectedAimbot()
if selectedAimbotMode == "Anti Bypass" then
if _G.AdaptAntiBypassAimbotOn then
if _G.AdaptStopAntiBypassAimbot then _G.AdaptStopAntiBypassAimbot() else _G.AdaptAntiBypassAimbotOn = false end
else
if _G.AdaptStopNormalAimbot then _G.AdaptStopNormalAimbot() end
if _G.AdaptStartAntiBypassAimbot then _G.AdaptStartAntiBypassAimbot() else _G.AdaptAntiBypassAimbotOn = true end
end
else
if _G.AdaptNormalAimbotOn then
_G.AdaptStopNormalAimbot()
else
if _G.AdaptStopAntiBypassAimbot then _G.AdaptStopAntiBypassAimbot(false) else _G.AdaptAntiBypassAimbotOn = false end
_G.AdaptStartNormalAimbot()
end
end
if _G.AdaptRefreshAimbotVisual then _G.AdaptRefreshAimbotVisual() end
do end
end
function _G.AdaptRefreshAimbotVisual()
if _G.AdaptAimbotSetVisual then
if selectedAimbotMode == "Anti Bypass" then
_G.AdaptAimbotSetVisual(_G.AdaptAntiBypassAimbotOn == true)
else
_G.AdaptAimbotSetVisual(_G.AdaptNormalAimbotOn == true)
end
end
end
_G.AdaptNormalAimbotStart = _G.AdaptStartNormalAimbot
_G.AdaptNormalAimbotStop = _G.AdaptStopNormalAimbot
_G.AdaptAntiBypassStart = _G.AdaptStartAntiBypassAimbot
_G.AdaptAntiBypassStop = _G.AdaptStopAntiBypassAimbot
local MIRROR_TP_DROP_THRESHOLD = 3
local MIRROR_TP_DOWN_Y = -7.00
local mirrorTPPreviousY = {}
local mirrorTPLastTeleport = 0
local function mirrorTPAimbotActive()
return (_G.AdaptNormalAimbotOn == true) or (_G.AdaptAntiBypassAimbotOn == true)
end
local function mirrorTPTeleportDown()
local character = LP.Character
local root = character and character:FindFirstChild("HumanoidRootPart")
local humanoid = character and character:FindFirstChildOfClass("Humanoid")
if not root or not humanoid or humanoid.Health <= 0 then return end
local now = tick()
if now - (mirrorTPLastTeleport or 0) < 0.08 then return end
mirrorTPLastTeleport = now
local _, yaw = root.CFrame:ToEulerAnglesYXZ()
local y = (MIRROR_TP_DOWN_Y or -7) + (math.random() * 0.6 - 0.3)
root.CFrame = CFrame.new(root.Position.X, y, root.Position.Z) * CFrame.Angles(0, yaw, 0)
root.AssemblyLinearVelocity = Vector3.new((math.random() - 0.5) * 0.4, 0, (math.random() - 0.5) * 0.4)
end
RunService.Heartbeat:Connect(function()
if not mirrorTPDownEnabled or not mirrorTPAimbotActive() then
if next(mirrorTPPreviousY) then
table.clear(mirrorTPPreviousY)
end
return
end
for _, plr in ipairs(Players:GetPlayers()) do
if plr ~= LP and plr.Character then
local root = plr.Character:FindFirstChild("HumanoidRootPart")
if root then
local currentY = root.Position.Y
local previousY = mirrorTPPreviousY[plr.UserId]
if previousY and previousY - currentY >= (MIRROR_TP_DROP_THRESHOLD or 3) then
pcall(mirrorTPTeleportDown)
table.clear(mirrorTPPreviousY)
return
end
mirrorTPPreviousY[plr.UserId] = currentY
end
end
end
end)
function _G.AdaptSetMirrorTPDown(enabled)
mirrorTPDownEnabled = enabled == true
if not mirrorTPDownEnabled then
table.clear(mirrorTPPreviousY)
end
if _G.AdaptMirrorTPDownSetVisual then
_G.AdaptMirrorTPDownSetVisual(mirrorTPDownEnabled)
end
end
_G.AdaptAntiDesync = _G.AdaptAntiDesync or {
    conn = nil,
    hittingCooldown = false,
    h = nil,
    hrp = nil
}
local XLU0_TP_BAT_NAMES = {
    "Bat","Slap","Iron Slap","Gold Slap","Diamond Slap",
    "Emerald Slap","Ruby Slap","Dark Matter Slap","Flame Slap",
    "Nuclear Slap","Galaxy Slap","Glitched Slap"
}
function _G.AdaptAntiDesyncGetBat()
    local char = LP.Character
    if not char then return nil end
    for _, name in ipairs(XLU0_TP_BAT_NAMES) do
        local tool = char:FindFirstChild(name)
        if tool and tool:IsA("Tool") then
            return tool
        end
    end
    local bp = LP:FindFirstChildOfClass("Backpack")
    if bp then
        for _, name in ipairs(XLU0_TP_BAT_NAMES) do
            local tool = bp:FindFirstChild(name)
            if tool and tool:IsA("Tool") then
                tool.Parent = char
                return tool
            end
        end
    end
    return nil
end
function _G.AdaptAntiDesyncTrySwing()
    if _G.AdaptAntiDesync.hittingCooldown then return end
    _G.AdaptAntiDesync.hittingCooldown = true
    pcall(function()
        local bat = _G.AdaptAntiDesyncGetBat()
        if not bat then return end
        bat:Activate()
        local ev = bat:FindFirstChildWhichIsA("RemoteEvent")
        if ev then ev:FireServer() end
    end)
    task.delay(0.08, function()
        if _G.AdaptAntiDesync then
            _G.AdaptAntiDesync.hittingCooldown = false
        end
    end)
end
function _G.AdaptAntiDesyncGetClosestPlayer()
    local hrp = _G.AdaptAntiDesync and _G.AdaptAntiDesync.hrp
    if not hrp then return nil end
    local closest, bestDist = nil, math.huge
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LP and player.Character then
            local root = player.Character:FindFirstChild("HumanoidRootPart")
            local hum = player.Character:FindFirstChildOfClass("Humanoid")
            if root and hum and hum.Health > 0 then
                local dist = (hrp.Position - root.Position).Magnitude
                if dist < bestDist then
                    bestDist = dist
                    closest = player
                end
            end
        end
    end
    return closest, bestDist
end
function _G.AdaptAntiDesyncSetupChar(char)
    task.wait(0.2)
    if not _G.AdaptAntiDesync then return end
    _G.AdaptAntiDesync.h = char and char:FindFirstChildOfClass("Humanoid") or nil
    _G.AdaptAntiDesync.hrp = char and char:FindFirstChild("HumanoidRootPart") or nil
    if _G.AdaptAntiDesyncAimbotOn and not _G.AdaptAntiDesync.conn then
        _G.AdaptStartAntiDesyncAimbot()
    end
end
LP.CharacterAdded:Connect(function(char)
    pcall(function() _G.AdaptAntiDesyncSetupChar(char) end)
end)
if LP.Character then
    task.spawn(function()
        pcall(function() _G.AdaptAntiDesyncSetupChar(LP.Character) end)
    end)
end
function _G.AdaptStartAntiDesyncAimbot()
    if _G.AdaptSafeModeTryStart and not _G.AdaptSafeModeTryStart() then
        return false
    end
    if _G.AdaptAntiDesync.conn then
        _G.AdaptAntiDesync.conn:Disconnect()
        _G.AdaptAntiDesync.conn = nil
    end
    _G.AdaptAntiDesyncAimbotOn = true
    local char = LP.Character
    if char then
        _G.AdaptAntiDesync.h = char:FindFirstChildOfClass("Humanoid")
        _G.AdaptAntiDesync.hrp = char:FindFirstChild("HumanoidRootPart")
    end
    _G.AdaptAntiDesync.conn = RunService.Heartbeat:Connect(function()
        if not _G.AdaptAntiDesyncAimbotOn then return end
        if not _G.AdaptAntiDesync.h or not _G.AdaptAntiDesync.hrp then
            local currentChar = LP.Character
            if not currentChar then return end
            _G.AdaptAntiDesync.h = currentChar:FindFirstChildOfClass("Humanoid")
            _G.AdaptAntiDesync.hrp = currentChar:FindFirstChild("HumanoidRootPart")
            if not _G.AdaptAntiDesync.h or not _G.AdaptAntiDesync.hrp then return end
        end
        local target = _G.AdaptAntiDesyncGetClosestPlayer()
        _aimbotTargetPlr = target
        _G.AdaptCurrentAimbotTarget = target
        _G.AdaptAntiDesyncBatTarget = target
        if not target or not target.Character then return end
        local targetRoot = target.Character:FindFirstChild("HumanoidRootPart")
        if not targetRoot then return end
        if sethiddenproperty then
            pcall(sethiddenproperty, _G.AdaptAntiDesync.hrp, "PhysicsRepRootPart", targetRoot)
        end
        local targetPos = targetRoot.Position + Vector3.new(0, 0.9, 0)
        if (_G.AdaptAntiDesync.hrp.Position - targetPos).Magnitude > 8 then
            _G.AdaptAntiDesync.hrp.CFrame = CFrame.new(targetPos)
        end
        local cam = workspace.CurrentCamera
        if cam then
            cam.CFrame = CFrame.new(cam.CFrame.Position, targetRoot.Position)
        end
        _G.AdaptAntiDesyncTrySwing()
    end)
    if _G.AdaptAntiDesyncSetVisual then
        _G.AdaptAntiDesyncSetVisual(true)
    end
    return true
end
function _G.AdaptStopAntiDesyncAimbot()
    _G.AdaptAntiDesyncAimbotOn = false
    if _G.AdaptAntiDesync and _G.AdaptAntiDesync.conn then
        _G.AdaptAntiDesync.conn:Disconnect()
        _G.AdaptAntiDesync.conn = nil
    end
    if _G.AdaptAntiDesync then
        _G.AdaptAntiDesync.hittingCooldown = false
    end
    _G.AdaptAntiDesyncBatTarget = nil
    if _G.AdaptCurrentAimbotTarget == _aimbotTargetPlr then
        _G.AdaptCurrentAimbotTarget = nil
    end
    _aimbotTargetPlr = nil
    if _G.AdaptAntiDesyncSetVisual then
        _G.AdaptAntiDesyncSetVisual(false)
    end
end
function _G.AdaptToggleAntiDesyncAimbot()
    if _G.AdaptAntiDesyncAimbotOn then
        _G.AdaptStopAntiDesyncAimbot()
    else
        _G.AdaptStartAntiDesyncAimbot()
    end
end
_G.__AdaptSetupNormalAutoSteal = function()
local getconnections_v3 = getconnections or get_signal_cons or getconnects or (syn and syn.get_signal_cons)
_G.AdaptGalaxyV3 = _G.AdaptGalaxyV3 or {
conn=nil, active=false, progress=0, paused=false, pauseTime=nil,
startTime=nil, progressConn=nil, dataCache={}, enabled=false,
StealRadius=63, StealDuration=1.3, TriggerRadius=10
}
local GS = _G.AdaptGalaxyV3
local function getHRP()
local c=LP.Character
return c and c:FindFirstChild("HumanoidRootPart")
end
local function isMyPlot(plotName)
local plots=workspace:FindFirstChild("Plots")
if not plots then return false end
local plot=plots:FindFirstChild(plotName)
if not plot then return false end
local sign=plot:FindFirstChild("PlotSign")
if sign then
local yb=sign:FindFirstChild("YourBase")
if yb and yb:IsA("BillboardGui") then return yb.Enabled==true end
end
return false
end
local function findPrompt()
local hrp=getHRP()
if not hrp then return nil,nil end
local plots=workspace:FindFirstChild("Plots")
if not plots then return nil,nil end
local bestPrompt,bestDist,bestSpawn=nil,math.huge,nil
for _,plot in ipairs(plots:GetChildren()) do
if not plot:IsA("Model") then continue end
if isMyPlot(plot.Name) then continue end
local pods=plot:FindFirstChild("AnimalPodiums")
if not pods then continue end
for _,pod in ipairs(pods:GetChildren()) do
pcall(function()
local base=pod:FindFirstChild("Base")
local spawn=base and base:FindFirstChild("Spawn")
if not spawn then return end
local dist=(spawn.Position-hrp.Position).Magnitude
if dist>=bestDist or dist>GS.StealRadius then return end
local function tryPrompt(container)
for _,ch in ipairs(container:GetChildren()) do
if ch:IsA("ProximityPrompt") and ch.Enabled then
bestPrompt=ch
bestDist=dist
bestSpawn=spawn
return true
end
end
end
local att=spawn:FindFirstChild("PromptAttachment")
if not (att and tryPrompt(att)) then
for _,ch in ipairs(spawn:GetDescendants()) do
if ch:IsA("ProximityPrompt") and ch.Enabled then
bestPrompt=ch
bestDist=dist
bestSpawn=spawn
break
end
end
end
end)
end
end
return bestPrompt,bestSpawn
end
local function distToSpawn(spawnPart)
local hrp=getHRP()
if not hrp then return math.huge end
if not spawnPart or not spawnPart.Parent then
local _,ns=findPrompt()
return ns and (hrp.Position-ns.Position).Magnitude or math.huge
end
return (hrp.Position-spawnPart.Position).Magnitude
end
local function updateBar(p,state)
if _G.StealBar then
pcall(function()
_G.StealBar.SetProgress(p or 0)
if state then _G.StealBar.SetState(state) end
end)
end
end
local function execute(prompt,spawnPart)
if GS.active then return end
if not GS.dataCache[prompt] then
local data={hold={},trigger={},ready=true}
if getconnections_v3 then
pcall(function()
for _,c in ipairs(getconnections_v3(prompt.PromptButtonHoldBegan)) do
if c.Function then table.insert(data.hold,c.Function) end
end
for _,c in ipairs(getconnections_v3(prompt.Triggered)) do
if c.Function then table.insert(data.trigger,c.Function) end
end
end)
end
GS.dataCache[prompt]=data
end
local data=GS.dataCache[prompt]
if not data.ready then return end
data.ready=false
GS.active=true
GS.paused=false
GS.startTime=tick()-(GS.progress*GS.StealDuration)
local pauseArmed=true
if GS.progressConn then GS.progressConn:Disconnect() end
updateBar(GS.progress,"STEALING")
GS.progressConn=RunService.Heartbeat:Connect(function()
if not GS.active then
if GS.progressConn then GS.progressConn:Disconnect();GS.progressConn=nil end
return
end
if not GS.enabled or not autoStealEnabled or selectedStealMode~="Auto Steal V3" then
GS.active=false
GS.progress=0
GS.paused=false
data.ready=true
updateBar(0,autoStealEnabled and "READY" or "IDLE")
return
end
if GS.paused then
local dist=distToSpawn(spawnPart)
if dist<=GS.TriggerRadius then
GS.paused=false
GS.pauseTime=nil
GS.startTime=tick()-(0.8*GS.StealDuration)
else
if not GS.pauseTime then
GS.pauseTime=tick()
elseif tick()-GS.pauseTime>=1.3 then
GS.pauseTime=nil
GS.paused=false
GS.active=false
GS.progress=0
data.ready=true
pauseArmed=true
if GS.progressConn then GS.progressConn:Disconnect();GS.progressConn=nil end
updateBar(0,autoStealEnabled and "READY" or "IDLE")
return
end
GS.progress=0.8
updateBar(0.8,"STEALING")
return
end
end
local elapsed=tick()-GS.startTime
local prog=math.clamp(elapsed/GS.StealDuration,0,1)
GS.progress=prog
if pauseArmed and prog>=0.8 then
GS.paused=true
pauseArmed=false
GS.progress=0.8
updateBar(0.8,"STEALING")
return
end
updateBar(prog,"STEALING")
if prog>=1 then
GS.active=false
GS.progress=0
GS.paused=false
pauseArmed=true
if GS.progressConn then GS.progressConn:Disconnect();GS.progressConn=nil end
for _,fn in ipairs(data.trigger) do
task.spawn(function() pcall(fn) end)
end
data.ready=true
updateBar(0,autoStealEnabled and "READY" or "IDLE")
end
end)
for _,fn in ipairs(data.hold) do
task.spawn(function() pcall(fn) end)
end
end
_G.AdaptNormalAutoStealSetRadius=function(v)
GS.StealRadius=tonumber(v) or GS.StealRadius or 63
end
_G.AdaptNormalAutoStealStart=function()
if GS.conn then GS.conn:Disconnect();GS.conn=nil end
GS.enabled=true
GS.StealRadius=tonumber(autoStealRadius) or 63
GS.StealDuration=1.3
GS.TriggerRadius=10
GS.conn=RunService.Heartbeat:Connect(function()
if not GS.enabled or GS.active then return end
if not autoStealEnabled or selectedStealMode~="Auto Steal V3" then return end
local prompt,spawnPart=findPrompt()
if prompt then execute(prompt,spawnPart) end
end)
updateBar(0,"READY")
end
_G.AdaptNormalAutoStealStop=function()
GS.enabled=false
if GS.conn then GS.conn:Disconnect();GS.conn=nil end
if GS.progressConn then GS.progressConn:Disconnect();GS.progressConn=nil end
GS.active=false
GS.progress=0
GS.paused=false
GS.pauseTime=nil
GS.dataCache={}
updateBar(0,autoStealEnabled and "READY" or "IDLE")
end
_G.AdaptNormalAutoStealSync=function()
if autoStealEnabled and selectedStealMode=="Auto Steal V3" then
_G.AdaptNormalAutoStealStart()
else
_G.AdaptNormalAutoStealStop()
end
end
end
_G.__AdaptSetupNormalAutoSteal()
_G.__AdaptSetupSemiAutoSteal = function()
local A = _G.AdaptSemiSteal
if not A then
A = {
enabled = false,
conn = nil,
scanThread = nil,
syncReady = false,
plots = nil,
animalsData = {},
syncRemotes = nil,
plotSync = {caches = {}, connections = {}},
animals = {},
promptCache = {},
internalCache = {},
radius = 9,
primeRange = 80,
holdMin = 1.3,
holdMax = 2.6,
entryDelay = 0.3,
cooldown = 0.05,
state = {
active = false,
startTime = 0,
phase = "idle",
label = "",
lastResult = "",
lastResultTime = 0,
totalSteals = 0,
failedSteals = 0,
},
}
_G.AdaptSemiSteal = A
end
local function rootPart()
local char = LP.Character
return char and (char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("UpperTorso"))
end
local function barSet(pct, status)
pct = math.clamp(pct or 0, 0, 1)
if _G.StealBar then
    _G.StealBar.SetProgress(pct)
    _G.StealBar.SetState(status or "STEALING")
end
end
local function barReset()
if _G.StealBar then
    _G.StealBar.SetProgress(0)
    _G.StealBar.SetState(autoStealEnabled and "READY" or "IDLE")
end
end
local function splitSyncPath(path)
if typeof(path) == "table" then return path end
local out = {}
for part in string.gmatch(tostring(path), "[^%.]+") do table.insert(out, tonumber(part) or part) end
return out
end
local function resolveSyncPath(path, root)
local current, parent, key = root, nil, nil
for _, part in ipairs(splitSyncPath(path)) do
parent, key = current, part
current = current and current[part] or nil
end
return current, parent, key
end
local function applyPlotSyncDiff(channelName, packet)
local cache = A.plotSync.caches[channelName]
if typeof(cache) ~= "table" then return end
local path, action, a, b = packet[1], packet[2], packet[3], packet[4]
local current, parent, key = resolveSyncPath(path, cache)
if action == "Changed" then
if parent ~= nil then parent[key] = a end
elseif action == "ArrayInsert" then
if current ~= nil then table.insert(current, b, a) end
elseif action == "ArrayRemoved" then
if current ~= nil then table.remove(current, b) end
elseif action == "DictionaryInsert" then
if current ~= nil then current[b] = a end
elseif action == "DictionaryRemoved" then
if current ~= nil then current[b] = nil end
end
end
local function attachPlotChannel(remote)
if not A.syncRemotes or A.plotSync.connections[remote] then return end
local channelName = tostring(remote.Name)
if not A.plots:FindFirstChild(channelName) then return end
if A.syncRemotes.requestData and A.plotSync.caches[channelName] == nil then
local ok, data = pcall(function() return A.syncRemotes.requestData:InvokeServer(channelName) end)
A.plotSync.caches[channelName] = (ok and typeof(data) == "table") and data or {}
elseif A.plotSync.caches[channelName] == nil then
A.plotSync.caches[channelName] = {}
end
A.plotSync.connections[remote] = remote.OnClientEvent:Connect(function(queue)
for _, packet in ipairs(queue) do applyPlotSyncDiff(channelName, packet) end
end)
end
local function ensureSync()
if A.syncReady then return true end
local ok = pcall(function()
local ReplicatedStorage = game:GetService("ReplicatedStorage")
A.plots = workspace:WaitForChild("Plots")
local Packages = ReplicatedStorage:WaitForChild("Packages", 10)
local Datas = ReplicatedStorage:WaitForChild("Datas", 10)
if not Packages or not Datas then return end
A.animalsData = require(Datas:WaitForChild("Animals"))
local folder = Packages:WaitForChild("Synchronizer")
A.syncRemotes = {
channelFolder = folder:WaitForChild("Channel"),
routeRemote = folder:WaitForChild("CommunicationRoute"),
requestData = folder:FindFirstChild("RequestData"),
}
for _, child in ipairs(A.syncRemotes.channelFolder:GetChildren()) do
if child:IsA("RemoteEvent") then attachPlotChannel(child) end
end
A.syncRemotes.channelFolder.ChildAdded:Connect(function(child)
if child:IsA("RemoteEvent") then attachPlotChannel(child) end
end)
A.syncRemotes.routeRemote.OnClientEvent:Connect(function(actions)
for _, actionData in ipairs(actions) do
local kind, channelName = actionData[1], tostring(actionData[2])
if A.plots:FindFirstChild(channelName) then
if kind == "ListenerAdded" then
local remote = A.syncRemotes.channelFolder:FindFirstChild(channelName)
if remote and remote:IsA("RemoteEvent") then attachPlotChannel(remote) end
elseif kind == "ListenerRemoved" then
for remote, conn in pairs(A.plotSync.connections) do
if tostring(remote.Name) == channelName then
conn:Disconnect()
A.plotSync.connections[remote] = nil
A.plotSync.caches[channelName] = nil
break
end
end
end
end
end
end)
A.syncReady = true
end)
return ok and A.syncReady == true
end
local function getPlotOwner(plot)
local sign = plot and plot:FindFirstChild("PlotSign")
local frame = sign and sign:FindFirstChild("SurfaceGui") and sign.SurfaceGui:FindFirstChild("Frame")
local label = frame and frame:FindFirstChild("TextLabel")
if not label or label.Text == "Empty Base" then return nil end
return label.Text:gsub("'s [Bb]ase$", ""):gsub("%s+$", "")
end
local function isMyBaseAnimal(animalData)
if not animalData or not animalData.plot or not A.plots then return false end
local plot = A.plots:FindFirstChild(animalData.plot)
if not plot then return false end
local owner = getPlotOwner(plot)
return owner == LP.DisplayName or owner == LP.Name
end
local function podiumFor(animalData)
local plot = A.plots and A.plots:FindFirstChild(animalData.plot)
local podiums = plot and plot:FindFirstChild("AnimalPodiums")
return podiums and podiums:FindFirstChild(animalData.slot) or nil
end
local function animalPos(animalData)
local podium = podiumFor(animalData)
return podium and podium:GetPivot().Position or nil
end
local function distToAnimal(animalData)
local root = rootPart()
local pos = animalPos(animalData)
return root and pos and (root.Position - pos).Magnitude or math.huge
end
local function findPromptForAnimal(animalData)
if not animalData then return nil end
local cached = A.promptCache[animalData.uid]
if cached and cached.Parent then return cached end
local podium = podiumFor(animalData)
local base = podium and podium:FindFirstChild("Base")
local spawn = base and base:FindFirstChild("Spawn")
local attach = spawn and spawn:FindFirstChild("PromptAttachment")
if not attach then return nil end
for _, prompt in ipairs(attach:GetChildren()) do
if prompt:IsA("ProximityPrompt") then
A.promptCache[animalData.uid] = prompt
return prompt
end
end
return nil
end
local function scanAllPlots()
if not ensureSync() then return 0 end
local newCache = {}
for _, plot in ipairs(A.plots:GetChildren()) do
local cache = A.plotSync.caches[plot.Name]
local animalList = cache and cache.AnimalList
if typeof(animalList) == "table" then
for slot, animalData in pairs(animalList) do
if type(animalData) == "table" then
local animalName = animalData.Index
local info = A.animalsData and A.animalsData[animalName]
if info then
table.insert(newCache, {
name = info.DisplayName or animalName,
plot = plot.Name,
slot = tostring(slot),
uid = plot.Name .. "_" .. tostring(slot),
})
end
end
end
end
end
A.animals = newCache
return #newCache
end
local function pickClosest()
local root = rootPart()
if not root then return nil end
local best, bestDist = nil, math.huge
for _, animalData in ipairs(A.animals) do
if not isMyBaseAnimal(animalData) then
local pos = animalPos(animalData)
local dist = pos and (root.Position - pos).Magnitude or math.huge
if dist <= (A.primeRange or 80) and dist < bestDist then
best, bestDist = animalData, dist
end
end
end
return best
end
local function buildStealCallbacks(prompt)
if A.internalCache[prompt] then return end
local data = {holdCallbacks = {}, triggerCallbacks = {}, ready = true}
local ok1, conns1 = false, nil
if getconnections then ok1, conns1 = pcall(getconnections, prompt.PromptButtonHoldBegan) end
if ok1 and type(conns1) == "table" then
for _, conn in ipairs(conns1) do
if type(conn.Function) == "function" then table.insert(data.holdCallbacks, conn.Function) end
end
end
local ok2, conns2 = false, nil
if getconnections then ok2, conns2 = pcall(getconnections, prompt.Triggered) end
if ok2 and type(conns2) == "table" then
for _, conn in ipairs(conns2) do
if type(conn.Function) == "function" then table.insert(data.triggerCallbacks, conn.Function) end
end
end
if #data.holdCallbacks > 0 or #data.triggerCallbacks > 0 then A.internalCache[prompt] = data end
end
local function executeCandySemi(prompt, animalData)
if not prompt or not prompt.Parent or not animalData then return false end
buildStealCallbacks(prompt)
local data = A.internalCache[prompt]
if not data or not data.ready then return false end
data.ready = false
local label = animalData.name or "Animal"
A.state.active = true
A.state.startTime = tick()
A.state.phase = "holding"
A.state.label = label
task.spawn(function()
for _, fn in ipairs(data.holdCallbacks) do task.spawn(function() pcall(fn) end) end
local holdStart = A.state.startTime
while A.enabled and selectedStealMode == "Semi" and tick() - holdStart < (A.holdMin or 1.3) do
barSet((tick() - holdStart) / (A.holdMax or 2.6), "STEALING")
task.wait()
end
A.state.phase = "waitingRange"
local alreadyInRange = distToAnimal(animalData) <= (tonumber(A.radius) or 9)
local fired = false
while A.enabled and selectedStealMode == "Semi" do
local elapsed = tick() - A.state.startTime
if elapsed > (A.holdMax or 2.6) or not prompt.Parent then break end
barSet(elapsed / (A.holdMax or 2.6), "WAITING RANGE")
if distToAnimal(animalData) <= (tonumber(A.radius) or 9) then
if not alreadyInRange then task.wait(A.entryDelay or 0.3) end
if A.enabled and selectedStealMode == "Semi" then
for _, fn in ipairs(data.triggerCallbacks) do task.spawn(function() pcall(fn) end) end
pcall(function() if _G.AutoCarrySpeed and _G.AutoCarrySpeed.WatchPickup then _G.AutoCarrySpeed.WatchPickup(1.25) end end)
fired = true
end
break
end
task.wait()
end
if fired then
A.state.totalSteals = (A.state.totalSteals or 0) + 1
A.state.lastResult = "Stole " .. label
A.state.phase = "success"
barSet(1, "SUCCESS")
else
A.state.failedSteals = (A.state.failedSteals or 0) + 1
A.state.lastResult = "Missed window: " .. label
A.state.phase = "failed"
barSet(1, "FAILED")
end
A.state.active = false
A.state.lastResultTime = tick()
task.wait(A.cooldown or 0.05)
data.ready = true
task.delay(0.8, function()
if not A.state.active then barReset() end
end)
end)
return true
end
local function ensureScanThread()
if A.scanThread then return end
A.scanThread = task.spawn(function()
while _G.AdaptSemiSteal do
if A.enabled or selectedStealMode == "Semi" then pcall(scanAllPlots) end
task.wait(5)
end
end)
end
_G.AdaptSemiAutoStealSetRadius = function(v)
local n = tonumber(v)
if n then A.radius = n end
end
_G.AdaptSemiAutoStealStop = function()
A.enabled = false
if A.conn then A.conn:Disconnect(); A.conn = nil end
A.state.active = false
A.state.phase = "idle"
barReset()
end
_G.AdaptSemiAutoStealStart = function()
A.radius = tonumber(autoStealRadius) or A.radius or 9
A.enabled = true
if not ensureSync() then return end
ensureScanThread()
pcall(scanAllPlots)
if A.conn then A.conn:Disconnect(); A.conn = nil end
A.conn = RunService.Heartbeat:Connect(function()
if not A.enabled then return end
if selectedStealMode ~= "Semi" then _G.AdaptSemiAutoStealStop(); return end
if A.state.active then return end
local target = pickClosest()
if not target then return end
local prompt = A.promptCache[target.uid]
if not prompt or not prompt.Parent then prompt = findPromptForAnimal(target) end
if prompt then executeCandySemi(prompt, target) end
end)
end
_G.AdaptSemiAutoStealSync = function()
if selectedStealMode == "Semi" and autoStealEnabled then
_G.AdaptSemiAutoStealStart()
else
_G.AdaptSemiAutoStealStop()
end
end
end
_G.__AdaptSetupSemiAutoSteal()
_G.AdaptAutoStealSync = function()
if not autoStealEnabled then
if _G.AdaptNormalAutoStealStop then _G.AdaptNormalAutoStealStop() end
if _G.AdaptSemiAutoStealStop then _G.AdaptSemiAutoStealStop() end
return
end
if selectedStealMode == "Auto Steal V3" then
if _G.AdaptSemiAutoStealStop then _G.AdaptSemiAutoStealStop() end
if _G.AdaptNormalAutoStealSync then _G.AdaptNormalAutoStealSync() end
elseif selectedStealMode == "Semi" then
if _G.AdaptNormalAutoStealStop then _G.AdaptNormalAutoStealStop() end
if _G.AdaptSemiAutoStealSync then _G.AdaptSemiAutoStealSync() end
end
end
task.spawn(function()
while task.wait(30) do
do end
end
end)
local lastMoveDir = Vector3.new(0, 0, 0)
local function getCurrentSpeedValue()
if currentSpeedMode == "Carry" then
return CS
elseif currentSpeedMode == "Lagger" then
return LAGGER_SPEED
elseif currentSpeedMode == "Lagger Carry" then
return LAGGER_CARRY_SPEED
end
return NS
end
local refreshSpeedModeRows = nil
local function setSpeedMode(mode)
if mode ~= "Normal" and mode ~= "Carry" and mode ~= "Lagger" and mode ~= "Lagger Carry" then
mode = "Normal"
end
currentSpeedMode = mode
if refreshSpeedModeRows then
refreshSpeedModeRows()
end
do end
end
local function toggleCarryMode()
if currentSpeedMode == "Lagger" or currentSpeedMode == "Lagger Carry" then
setSpeedMode("Carry")
elseif currentSpeedMode == "Carry" then
setSpeedMode("Normal")
else
setSpeedMode("Carry")
end
end
local function toggleLaggerMode()
if currentSpeedMode ~= "Lagger" and currentSpeedMode ~= "Lagger Carry" then
setSpeedMode("Lagger Carry")
elseif currentSpeedMode == "Lagger Carry" then
setSpeedMode("Lagger")
else
setSpeedMode("Lagger Carry")
end
end
State = State or {}
State.normalSpeed = NS
State.carrySpeed = CS
State.laggerSpeed = LAGGER_SPEED
State.speedToggled = (currentSpeedMode == "Carry" or currentSpeedMode == "Lagger Carry")
State.laggerEnabled = (currentSpeedMode == "Lagger" or currentSpeedMode == "Lagger Carry")
toggleRefs = toggleRefs or {}
function setCarry(on)
if on then
setSpeedMode("Carry")
else
if currentSpeedMode == "Carry" or currentSpeedMode == "Lagger Carry" then
setSpeedMode("Normal")
end
end
State.speedToggled = on == true
end
function setLagger(on)
if on then
setSpeedMode("Lagger")
else
if currentSpeedMode == "Lagger" or currentSpeedMode == "Lagger Carry" then
setSpeedMode("Normal")
end
end
State.laggerEnabled = on == true
end
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local LP = Players.LocalPlayer
State = State or {}
State.normalSpeed = State.normalSpeed or 59
State.carrySpeed = State.carrySpeed or 30
State.laggerSpeed = State.laggerSpeed or 60
State.speedToggled = State.speedToggled or false
State.laggerEnabled = State.laggerEnabled or false
State._autoCarryFromSteal = State._autoCarryFromSteal or false
State._autoCarryGraceUntil = State._autoCarryGraceUntil or 0
State._waitingForCarryPickup = State._waitingForCarryPickup or false
State._carryPickupWatchUntil = State._carryPickupWatchUntil or 0
State._autoCarryReturnMode = State._autoCarryReturnMode or nil
toggleRefs = toggleRefs or {}
local function safeSaveConfig()
if type(saveConfig) == "function" then
task.spawn(saveConfig)
end
end
local function isCarryName(name)
local n = tostring(name or ""):lower()
return n:find("brainrot")
or n:find("animal")
or n:find("carry")
or n:find("grab")
or n:find("steal")
or n:find("hold")
end
local function isIgnoredCarryTool(name)
local n = tostring(name or ""):lower()
return n:find("bat")
or n:find("slap")
or n:find("medusa")
or n:find("head")
or n:find("stone")
end
local function isCarryingBrainrot(char)
if not char then return false end
for _, name in ipairs({"Carrying", "IsCarrying", "Grabbed", "Holding", "StealHold", "HasGrab"}) do
local v = char:FindFirstChild(name, true)
if v then
if v:IsA("BoolValue") and v.Value then
return true
end
if v:IsA("ObjectValue") and v.Value then
return true
end
if v:IsA("StringValue") and v.Value ~= "" then
return true
end
end
end
for _, child in ipairs(char:GetChildren()) do
if child:IsA("Model") and child:FindFirstChildWhichIsA("BasePart", true) then
if child:FindFirstChildOfClass("Humanoid") and child:FindFirstChild("HumanoidRootPart") then
return true
end
if isCarryName(child.Name) then
return true
end
elseif child:IsA("Tool") and not isIgnoredCarryTool(child.Name) then
return true
end
end
return false
end
local function setCarrySpeedMode(on)
State.speedToggled = on
if toggleRefs.carryMode then
toggleRefs.carryMode(on)
end
if type(setCarry) == "function" then
setCarry(on)
end
end
local function setLaggerMode(on)
State.laggerEnabled = on
if toggleRefs.laggerMode then
toggleRefs.laggerMode(on)
end
if type(setLagger) == "function" then
setLagger(on)
end
end
local function enableCarrySpeedForSteal()
State._waitingForCarryPickup = false
State._carryPickupWatchUntil = 0
if not State._autoCarryFromSteal then
State._autoCarryReturnMode = currentSpeedMode
end
State._autoCarryFromSteal = true
State._autoCarryGraceUntil = tick() + 0.75
local wasLagger = (State._autoCarryReturnMode == "Lagger" or State._autoCarryReturnMode == "Lagger Carry"
or currentSpeedMode == "Lagger" or currentSpeedMode == "Lagger Carry")
if wasLagger then
State.laggerEnabled = true
State.speedToggled = true
if toggleRefs.laggerMode then toggleRefs.laggerMode(true) end
if toggleRefs.carryMode then toggleRefs.carryMode(true) end
setSpeedMode("Lagger Carry")
else
setLaggerMode(false)
setCarrySpeedMode(true)
end
safeSaveConfig()
end
local function disableAutoCarrySpeed()
if not State._autoCarryFromSteal and not State._waitingForCarryPickup then return end
local wasAutoApplied = State._autoCarryFromSteal == true
local returnMode = State._autoCarryReturnMode
State._autoCarryFromSteal = false
State._waitingForCarryPickup = false
State._autoCarryGraceUntil = 0
State._carryPickupWatchUntil = 0
State._autoCarryReturnMode = nil
if not wasAutoApplied then
return
end
if returnMode == "Lagger" or returnMode == "Lagger Carry" then
State.laggerEnabled = true
State.speedToggled = false
if toggleRefs.laggerMode then toggleRefs.laggerMode(true) end
if toggleRefs.carryMode then toggleRefs.carryMode(false) end
setSpeedMode("Lagger")
elseif returnMode == "Carry" then
State.laggerEnabled = false
State.speedToggled = true
if toggleRefs.laggerMode then toggleRefs.laggerMode(false) end
if toggleRefs.carryMode then toggleRefs.carryMode(true) end
setSpeedMode("Carry")
else
setLaggerMode(false)
setCarrySpeedMode(false)
end
safeSaveConfig()
end
local function startAutoCarryPickupWatch(seconds)
if autoCarrySpeedEnabled ~= true then return end
State._waitingForCarryPickup = true
State._carryPickupWatchUntil = tick() + (seconds or 1.25)
end
local _stealAttrWasActive = false
RunService.RenderStepped:Connect(function()
if autoCarrySpeedEnabled ~= true then
disableAutoCarrySpeed()
return
end
local char = LP.Character
local hum = char and char:FindFirstChildOfClass("Humanoid")
local root = char and char:FindFirstChild("HumanoidRootPart")
if not char or not hum or not root then
disableAutoCarrySpeed()
_stealAttrWasActive = false
return
end
local st = hum:GetState()
local gotHit = st == Enum.HumanoidStateType.Physics
or st == Enum.HumanoidStateType.Ragdoll
or st == Enum.HumanoidStateType.FallingDown
local stealingAttr = LP:GetAttribute("Stealing") == true
local carryingBrainrot = isCarryingBrainrot(char)
if stealingAttr and not _stealAttrWasActive then
_stealAttrWasActive = true
enableCarrySpeedForSteal()
elseif not stealingAttr then
_stealAttrWasActive = false
end
if State._waitingForCarryPickup then
if gotHit or tick() > (State._carryPickupWatchUntil or 0) then
State._waitingForCarryPickup = false
State._carryPickupWatchUntil = 0
elseif carryingBrainrot then
enableCarrySpeedForSteal()
end
end
if carryingBrainrot and not State._autoCarryFromSteal then
enableCarrySpeedForSteal()
end
if State._autoCarryFromSteal then
local graceDone = tick() > (State._autoCarryGraceUntil or 0)
if gotHit or (graceDone and not carryingBrainrot and not stealingAttr) then
disableAutoCarrySpeed()
end
end
end)
_G.AutoCarrySpeed = {
IsCarryingBrainrot = isCarryingBrainrot,
Enable = enableCarrySpeedForSteal,
Disable = disableAutoCarrySpeed,
WatchPickup = startAutoCarryPickupWatch,
}
_G.AdaptAutoPathState = _G.AdaptAutoPathState or {leftConn=nil,rightConn=nil,leftPhase=1,rightPhase=1}
_G.AdaptAutoPathPoints = _G.AdaptAutoPathPoints or {
L1=Vector3.new(-476.48,-6.28,92.73), L2=Vector3.new(-483.12,-4.95,94.80), LFace=Vector3.new(-482.25,-4.96,92.09),
R1=Vector3.new(-476.16,-6.52,25.62), R2=Vector3.new(-483.06,-5.03,25.48), RFace=Vector3.new(-482.06,-6.93,35.47),
}
function _G.AdaptAutoPathSpeed()
if currentSpeedMode == "Lagger" or currentSpeedMode == "Lagger Carry" then
return LAGGER_SPEED
end
return NS
end
function _G.AdaptStopAutoLeft()
local S=_G.AdaptAutoPathState
if S.leftConn then S.leftConn:Disconnect(); S.leftConn=nil end
S.leftPhase=1
local char=LP.Character
local hum=char and char:FindFirstChildOfClass("Humanoid")
local hrp=char and char:FindFirstChild("HumanoidRootPart")
if hum then hum:Move(Vector3.zero,false) end
if hrp then hrp.AssemblyLinearVelocity=Vector3.new(0,hrp.AssemblyLinearVelocity.Y,0) end
end
function _G.AdaptStopAutoRight()
local S=_G.AdaptAutoPathState
if S.rightConn then S.rightConn:Disconnect(); S.rightConn=nil end
S.rightPhase=1
local char=LP.Character
local hum=char and char:FindFirstChildOfClass("Humanoid")
local hrp=char and char:FindFirstChild("HumanoidRootPart")
if hum then hum:Move(Vector3.zero,false) end
if hrp then hrp.AssemblyLinearVelocity=Vector3.new(0,hrp.AssemblyLinearVelocity.Y,0) end
end
function _G.AdaptSetAutoLeft(on, skipSave)
if on and _G.AdaptSafeModeTryStart and not _G.AdaptSafeModeTryStart() then
autoLeftEnabled = false
if _G.AdaptSetAutoLeftVisual then _G.AdaptSetAutoLeftVisual(false) end
if not skipSave then do end end
return false
end
autoLeftEnabled = on and true or false
if _G.AdaptSetAutoLeftVisual then _G.AdaptSetAutoLeftVisual(autoLeftEnabled) end
if autoLeftEnabled then
autoRightEnabled=false
if _G.AdaptSetAutoRightVisual then _G.AdaptSetAutoRightVisual(false) end
if _G.AdaptStopAutoRight then _G.AdaptStopAutoRight() end
if _G.AdaptStartAutoLeft then _G.AdaptStartAutoLeft() end
else
if _G.AdaptStopAutoLeft then _G.AdaptStopAutoLeft() end
end
if not skipSave then do end end
end
function _G.AdaptSetAutoRight(on, skipSave)
if on and _G.AdaptSafeModeTryStart and not _G.AdaptSafeModeTryStart() then
autoRightEnabled = false
if _G.AdaptSetAutoRightVisual then _G.AdaptSetAutoRightVisual(false) end
if not skipSave then do end end
return false
end
autoRightEnabled = on and true or false
if _G.AdaptSetAutoRightVisual then _G.AdaptSetAutoRightVisual(autoRightEnabled) end
if autoRightEnabled then
autoLeftEnabled=false
if _G.AdaptSetAutoLeftVisual then _G.AdaptSetAutoLeftVisual(false) end
if _G.AdaptStopAutoLeft then _G.AdaptStopAutoLeft() end
if _G.AdaptStartAutoRight then _G.AdaptStartAutoRight() end
else
if _G.AdaptStopAutoRight then _G.AdaptStopAutoRight() end
end
if not skipSave then do end end
end
_G.AdaptZombieMove = _G.AdaptZombieMove or {
    leftConn = nil,
    rightConn = nil,
    leftPhase = 1,
    rightPhase = 1,
    attachment = nil,
    linearVelocity = nil,
}
_G.AdaptAutoMoveSpeed = tonumber(_G.AdaptAutoMoveSpeed) or 60
_G.AdaptAutoMoveCarrySpeed = tonumber(_G.AdaptAutoMoveCarrySpeed) or 30
_G.AdaptDuelMode = (_G.AdaptDuelMode == "full") and "full" or "half"
_G.AdaptZombieMovePoints = _G.AdaptZombieMovePoints or {
    L1 = Vector3.new(-476.48, -6.28, 92.73),
    L2 = Vector3.new(-483.12, -4.95, 94.80),
    LFace = Vector3.new(-482.25, -4.96, 92.09),
    R1 = Vector3.new(-476.16, -6.52, 25.62),
    R2 = Vector3.new(-483.06, -5.03, 25.48),
    RFace = Vector3.new(-482.06, -6.93, 35.47),
    FullLeft = {
        Vector3.new(-474.0, -7.3, 90.2),
        Vector3.new(-484.9, -5.1, 97.2),
        Vector3.new(-473.6, -7.3, 93.5),
        Vector3.new(-473.0, -7.3, 27.6),
        Vector3.new(-487.2, -5.3, 20.9),
    },
    FullRight = {
        Vector3.new(-472.5, -7.3, 30.9),
        Vector3.new(-483.8, -5.4, 25.5),
        Vector3.new(-472.4, -7.3, 30.5),
        Vector3.new(-472.0, -7.3, 93.6),
        Vector3.new(-482.8, -5.4, 97.8),
    }
}
function _G.AdaptZombieEnsureLinearVelocity(hrp)
    local S = _G.AdaptZombieMove
    if S.linearVelocity and S.linearVelocity.Parent and S.attachment and S.attachment.Parent == hrp then
        return S.linearVelocity
    end
    if S.linearVelocity then
        pcall(function() S.linearVelocity:Destroy() end)
    end
    if S.attachment then
        pcall(function() S.attachment:Destroy() end)
    end
    local att = Instance.new("Attachment")
    att.Name = "AdaptZombieMoveAttachment"
    att.Parent = hrp
    local lv = Instance.new("LinearVelocity")
    lv.Name = "AdaptZombieMoveVelocity"
    lv.Attachment0 = att
    lv.RelativeTo = Enum.ActuatorRelativeTo.World
    lv.ForceLimitMode = Enum.ForceLimitMode.PerAxis
    lv.MaxAxesForce = Vector3.new(math.huge, 0, math.huge)
    lv.VectorVelocity = Vector3.zero
    lv.Parent = att
    S.attachment = att
    S.linearVelocity = lv
    return lv
end
function _G.AdaptZombieStopVelocity()
    local S = _G.AdaptZombieMove
    if S.linearVelocity and S.linearVelocity.Parent then
        S.linearVelocity.VectorVelocity = Vector3.zero
        S.linearVelocity.MaxAxesForce = Vector3.zero
        S.linearVelocity.Enabled = false
    end
end
function _G.AdaptStopAutoLeft()
    local S = _G.AdaptZombieMove
    if S.leftConn then
        S.leftConn:Disconnect()
        S.leftConn = nil
    end
    S.leftPhase = 1
    local char = LP.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if hum then hum:Move(Vector3.zero, false) end
    _G.AdaptZombieStopVelocity()
    if _G.AdaptSetAutoLeftVisual then
        pcall(function() _G.AdaptSetAutoLeftVisual(false) end)
    end
end
function _G.AdaptStopAutoRight()
    local S = _G.AdaptZombieMove
    if S.rightConn then
        S.rightConn:Disconnect()
        S.rightConn = nil
    end
    S.rightPhase = 1
    local char = LP.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if hum then hum:Move(Vector3.zero, false) end
    _G.AdaptZombieStopVelocity()
    if _G.AdaptSetAutoRightVisual then
        pcall(function() _G.AdaptSetAutoRightVisual(false) end)
    end
end
function _G.AdaptZombieMoveIsFull()
    return (_G.AdaptDuelMode == "full")
        or (_G.AdaptDuelMode == "Full")
        or (typeof(State) == "table" and State.duelMode == "full")
end
function _G.AdaptStartAutoLeft()
    if autoRightEnabled then
        autoRightEnabled = false
        _G.AdaptStopAutoRight()
    end
    local S = _G.AdaptZombieMove
    if S.leftConn then S.leftConn:Disconnect() end
    S.leftPhase = 1
    S.leftConn = RunService.Heartbeat:Connect(function()
        if not autoLeftEnabled then return end
        if dropBrainrotActive then return end
        local char = LP.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not hrp or not hum or hum.Health <= 0 then return end
        local st = hum:GetState()
        if hum.PlatformStand
            or st == Enum.HumanoidStateType.Physics
            or st == Enum.HumanoidStateType.Ragdoll
            or st == Enum.HumanoidStateType.FallingDown then
            hum:Move(Vector3.zero, false)
            _G.AdaptZombieStopVelocity()
            return
        end
        local lv = _G.AdaptZombieEnsureLinearVelocity(hrp)
        lv.Enabled = true
        lv.MaxAxesForce = Vector3.new(math.huge, 0, math.huge)
        local P = _G.AdaptZombieMovePoints
        local spd = tonumber(_G.AdaptAutoMoveSpeed) or NS or 60
        if _G.AdaptZombieMoveIsFull() then
            local points = P.FullLeft
            if S.leftPhase > #points then
                _G.AdaptZombieStopVelocity()
                local prev = points[#points - 1] or points[#points]
                hrp.CFrame = CFrame.new(hrp.Position, Vector3.new(prev.X, hrp.Position.Y, prev.Z))
                hrp.AssemblyLinearVelocity = Vector3.new(0, hrp.AssemblyLinearVelocity.Y, 0)
                hum:Move(Vector3.zero, false)
                pcall(function() hum:ChangeState(Enum.HumanoidStateType.Running) end)
                autoLeftEnabled = false
                if S.leftConn then S.leftConn:Disconnect(); S.leftConn = nil end
                S.leftPhase = 1
                if _G.AdaptSetAutoLeftVisual then _G.AdaptSetAutoLeftVisual(false) end
                return
            end
            local tgt = points[S.leftPhase]
            local flat = Vector3.new(tgt.X, hrp.Position.Y, tgt.Z)
            if (flat - hrp.Position).Magnitude < 1 then
                S.leftPhase += 1
                return
            end
            local dir = (flat - hrp.Position).Unit
            local fspd = (S.leftPhase <= 2)
                and (tonumber(_G.AdaptAutoMoveSpeed) or 60)
                or (tonumber(_G.AdaptAutoMoveCarrySpeed) or 30)
            lv.VectorVelocity = Vector3.new(dir.X * fspd, 0, dir.Z * fspd)
        else
            if S.leftPhase == 1 then
                local tgt = Vector3.new(P.L1.X, hrp.Position.Y, P.L1.Z)
                if (tgt - hrp.Position).Magnitude < 1 then
                    S.leftPhase = 2
                    return
                end
                local d = P.L1 - hrp.Position
                local mv = Vector3.new(d.X, 0, d.Z).Unit
                lv.VectorVelocity = Vector3.new(mv.X * spd, 0, mv.Z * spd)
            else
                local tgt = Vector3.new(P.L2.X, hrp.Position.Y, P.L2.Z)
                if (tgt - hrp.Position).Magnitude < 1 then
                    hum:Move(Vector3.zero, false)
                    _G.AdaptZombieStopVelocity()
                    hrp.AssemblyLinearVelocity = Vector3.new(0, hrp.AssemblyLinearVelocity.Y, 0)
                    hum:Move(Vector3.zero, false)
                    pcall(function() hum:ChangeState(Enum.HumanoidStateType.Running) end)
                    autoLeftEnabled = false
                    if S.leftConn then S.leftConn:Disconnect(); S.leftConn = nil end
                    S.leftPhase = 1
                    if _G.AdaptSetAutoLeftVisual then _G.AdaptSetAutoLeftVisual(false) end
                    if P.LFace and (P.LFace - hrp.Position).Magnitude > 0.01 then
                        hrp.CFrame = CFrame.new(hrp.Position, Vector3.new(P.LFace.X, hrp.Position.Y, P.LFace.Z))
                    end
                    return
                end
                local d = P.L2 - hrp.Position
                local mv = Vector3.new(d.X, 0, d.Z).Unit
                lv.VectorVelocity = Vector3.new(mv.X * spd, 0, mv.Z * spd)
            end
        end
    end)
end
function _G.AdaptStartAutoRight()
    if autoLeftEnabled then
        autoLeftEnabled = false
        _G.AdaptStopAutoLeft()
    end
    local S = _G.AdaptZombieMove
    if S.rightConn then S.rightConn:Disconnect() end
    S.rightPhase = 1
    S.rightConn = RunService.Heartbeat:Connect(function()
        if not autoRightEnabled then return end
        if dropBrainrotActive then return end
        local char = LP.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not hrp or not hum or hum.Health <= 0 then return end
        local st = hum:GetState()
        if hum.PlatformStand
            or st == Enum.HumanoidStateType.Physics
            or st == Enum.HumanoidStateType.Ragdoll
            or st == Enum.HumanoidStateType.FallingDown then
            hum:Move(Vector3.zero, false)
            _G.AdaptZombieStopVelocity()
            return
        end
        local lv = _G.AdaptZombieEnsureLinearVelocity(hrp)
        lv.Enabled = true
        lv.MaxAxesForce = Vector3.new(math.huge, 0, math.huge)
        local P = _G.AdaptZombieMovePoints
        local spd = tonumber(_G.AdaptAutoMoveSpeed) or NS or 60
        if _G.AdaptZombieMoveIsFull() then
            local points = P.FullRight
            if S.rightPhase > #points then
                _G.AdaptZombieStopVelocity()
                local prev = points[#points - 1] or points[#points]
                hrp.CFrame = CFrame.new(hrp.Position, Vector3.new(prev.X, hrp.Position.Y, prev.Z))
                hrp.AssemblyLinearVelocity = Vector3.new(0, hrp.AssemblyLinearVelocity.Y, 0)
                hum:Move(Vector3.zero, false)
                pcall(function() hum:ChangeState(Enum.HumanoidStateType.Running) end)
                autoRightEnabled = false
                if S.rightConn then S.rightConn:Disconnect(); S.rightConn = nil end
                S.rightPhase = 1
                if _G.AdaptSetAutoRightVisual then _G.AdaptSetAutoRightVisual(false) end
                return
            end
            local tgt = points[S.rightPhase]
            local flat = Vector3.new(tgt.X, hrp.Position.Y, tgt.Z)
            if (flat - hrp.Position).Magnitude < 1 then
                S.rightPhase += 1
                return
            end
            local dir = (flat - hrp.Position).Unit
            local fspd = (S.rightPhase <= 2)
                and (tonumber(_G.AdaptAutoMoveSpeed) or 60)
                or (tonumber(_G.AdaptAutoMoveCarrySpeed) or 30)
            lv.VectorVelocity = Vector3.new(dir.X * fspd, 0, dir.Z * fspd)
        else
            if S.rightPhase == 1 then
                local tgt = Vector3.new(P.R1.X, hrp.Position.Y, P.R1.Z)
                if (tgt - hrp.Position).Magnitude < 1 then
                    S.rightPhase = 2
                    return
                end
                local d = P.R1 - hrp.Position
                local mv = Vector3.new(d.X, 0, d.Z).Unit
                lv.VectorVelocity = Vector3.new(mv.X * spd, 0, mv.Z * spd)
            else
                local tgt = Vector3.new(P.R2.X, hrp.Position.Y, P.R2.Z)
                if (tgt - hrp.Position).Magnitude < 1 then
                    hum:Move(Vector3.zero, false)
                    _G.AdaptZombieStopVelocity()
                    hrp.AssemblyLinearVelocity = Vector3.new(0, hrp.AssemblyLinearVelocity.Y, 0)
                    hum:Move(Vector3.zero, false)
                    pcall(function() hum:ChangeState(Enum.HumanoidStateType.Running) end)
                    autoRightEnabled = false
                    if S.rightConn then S.rightConn:Disconnect(); S.rightConn = nil end
                    S.rightPhase = 1
                    if _G.AdaptSetAutoRightVisual then _G.AdaptSetAutoRightVisual(false) end
                    if P.RFace and (P.RFace - hrp.Position).Magnitude > 0.01 then
                        hrp.CFrame = CFrame.new(hrp.Position, Vector3.new(P.RFace.X, hrp.Position.Y, P.RFace.Z))
                    end
                    return
                end
                local d = P.R2 - hrp.Position
                local mv = Vector3.new(d.X, 0, d.Z).Unit
                lv.VectorVelocity = Vector3.new(mv.X * spd, 0, mv.Z * spd)
            end
        end
    end)
end
function _G.AdaptSetAutoLeft(on, skipSave)
    autoLeftEnabled = on == true
    if autoLeftEnabled then
        autoRightEnabled = false
        _G.AdaptStopAutoRight()
        _G.AdaptStartAutoLeft()
    else
        _G.AdaptStopAutoLeft()
    end
    if _G.AdaptSetAutoLeftVisual then _G.AdaptSetAutoLeftVisual(autoLeftEnabled) end
end
function _G.AdaptSetAutoRight(on, skipSave)
    autoRightEnabled = on == true
    if autoRightEnabled then
        autoLeftEnabled = false
        _G.AdaptStopAutoLeft()
        _G.AdaptStartAutoRight()
    else
        _G.AdaptStopAutoRight()
    end
    if _G.AdaptSetAutoRightVisual then _G.AdaptSetAutoRightVisual(autoRightEnabled) end
end
LP.CharacterAdded:Connect(function()
task.wait(0.5)
if autoLeftEnabled and _G.AdaptStartAutoLeft then _G.AdaptStartAutoLeft() end
if autoRightEnabled and _G.AdaptStartAutoRight then _G.AdaptStartAutoRight() end
end)
local overheadGui = nil
local overheadSpeedLabel = nil
local function setupOverheadInfo(char)
if overheadGui then
pcall(function() overheadGui:Destroy() end)
overheadGui = nil
overheadSpeedLabel = nil
end
if not char then return end
local head = char:FindFirstChild("Head") or char:WaitForChild("Head", 5)
if not head then return end
overheadGui = Instance.new("BillboardGui")
overheadGui.Name = "ApexOverheadInfo"
overheadGui.Size = UDim2.new(0,190,0,54)
overheadGui.StudsOffset = Vector3.new(0, 2.35, 0)
overheadGui.AlwaysOnTop = true
overheadGui.LightInfluence = 0
overheadGui.Parent = head
ragdollCountdownLabel = Instance.new("TextLabel")
ragdollCountdownLabel.Name = "RagdollCountdown"
ragdollCountdownLabel.Size = UDim2.new(1, 0, 0, 16)
ragdollCountdownLabel.Position = UDim2.new(0,0,0,32)
ragdollCountdownLabel.BackgroundTransparency = 1
ragdollCountdownLabel.Text = ""
ragdollCountdownLabel.Visible = false
ragdollCountdownLabel.TextColor3 = Color3.fromRGB(255,255,255)
ragdollCountdownLabel.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
ragdollCountdownLabel.TextStrokeTransparency = 0.08
ragdollCountdownLabel.Font = Enum.Font.GothamBlack
ragdollCountdownLabel.TextSize = 13
ragdollCountdownLabel.TextXAlignment = Enum.TextXAlignment.Center
ragdollCountdownLabel.ZIndex = 10
ragdollCountdownLabel.Visible = false
ragdollCountdownLabel.Parent = overheadGui
local discordLbl = Instance.new("TextLabel")
discordLbl.Name = "Discord"
discordLbl.Size = UDim2.new(1, 0, 0, 18)
discordLbl.Position = UDim2.new(0,0,0,0)
discordLbl.BackgroundTransparency = 1
discordLbl.Text = "discord.gg/FZQ4RgFYw"
discordLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
discordLbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
discordLbl.TextStrokeTransparency = 0.08
discordLbl.Font = Enum.Font.GothamBlack
discordLbl.TextSize = 13
discordLbl.TextXAlignment = Enum.TextXAlignment.Center
discordLbl.ZIndex = 10
discordLbl.Parent = overheadGui
overheadSpeedLabel = Instance.new("TextLabel")
overheadSpeedLabel.Name = "Speed"
overheadSpeedLabel.Size = UDim2.new(1, 0, 0, 18)
overheadSpeedLabel.Position = UDim2.new(0,0,0,16)
overheadSpeedLabel.BackgroundTransparency = 1
overheadSpeedLabel.Text = "0 speed"
overheadSpeedLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
overheadSpeedLabel.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
overheadSpeedLabel.TextStrokeTransparency = 0.08
overheadSpeedLabel.Font = Enum.Font.GothamBlack
overheadSpeedLabel.TextSize = 13
overheadSpeedLabel.TextXAlignment = Enum.TextXAlignment.Center
overheadSpeedLabel.ZIndex = 10
overheadSpeedLabel.Parent = overheadGui
end
local ragdollCountdownConn = nil
local ragdollCountdownCharConn = nil
local ragdollCountdownEndTime = 0
local RAGDOLL_COUNTDOWN_SECONDS = 2.6
function stopRagdollCountdown()
if ragdollCountdownConn then ragdollCountdownConn:Disconnect(); ragdollCountdownConn = nil end
if ragdollCountdownCharConn then ragdollCountdownCharConn:Disconnect(); ragdollCountdownCharConn = nil end
if ragdollCountdownLabel then
ragdollCountdownLabel.Visible = false
ragdollCountdownLabel.Text = ""
end
end
function hookRagdollCountdown(char)
stopRagdollCountdown()
if not ragdollCountdownEnabled then return end
char = char or LP.Character
if not char then return end
local hum = char:FindFirstChildOfClass("Humanoid") or char:WaitForChild("Humanoid", 4)
if not hum then return end
local function beginCountdown()
ragdollCountdownEndTime = tick() + RAGDOLL_COUNTDOWN_SECONDS
if ragdollCountdownLabel then
ragdollCountdownLabel.Visible = true
ragdollCountdownLabel.Text = string.format("GET UP: %.1fs", RAGDOLL_COUNTDOWN_SECONDS)
end
end
local function isRagdollStateForCountdown()
local st = hum:GetState()
return hum.PlatformStand
or st == Enum.HumanoidStateType.Physics
or st == Enum.HumanoidStateType.Ragdoll
or st == Enum.HumanoidStateType.FallingDown
end
ragdollCountdownCharConn = hum.StateChanged:Connect(function(_, newState)
if newState == Enum.HumanoidStateType.Physics
or newState == Enum.HumanoidStateType.Ragdoll
or newState == Enum.HumanoidStateType.FallingDown then
beginCountdown()
end
end)
ragdollCountdownConn = RunService.RenderStepped:Connect(function()
if not ragdollCountdownEnabled then stopRagdollCountdown(); return end
if not ragdollCountdownLabel or not ragdollCountdownLabel.Parent then return end
if isRagdollStateForCountdown() and ragdollCountdownEndTime < tick() then
beginCountdown()
end
local left = math.max(0, ragdollCountdownEndTime - tick())
if left > 0 and isRagdollStateForCountdown() then
ragdollCountdownLabel.Visible = true
ragdollCountdownLabel.Text = string.format("GET UP: %.1fs", left)
ragdollCountdownLabel.TextColor3 = Color3.fromRGB(255,255,255)
else
ragdollCountdownLabel.Visible = false
ragdollCountdownLabel.Text = ""
end
end)
end
if LP.Character then
task.spawn(function()
setupOverheadInfo(LP.Character)
task.wait(0.05)
if ragdollCountdownEnabled then hookRagdollCountdown(LP.Character) end
end)
end
LP.CharacterAdded:Connect(function(char)
task.wait(0.5)
setupOverheadInfo(char)
if ragdollCountdownEnabled then hookRagdollCountdown(char) end
end)
local function getHorizontalSpeedLinearVelocity(hrp)
local attachment = hrp:FindFirstChild("AdaptSpeedAttachment")
if not attachment then
attachment = Instance.new("Attachment")
attachment.Name = "AdaptSpeedAttachment"
attachment.Parent = hrp
end
local linearVelocity = hrp:FindFirstChild("AdaptHorizontalSpeed")
if not linearVelocity then
linearVelocity = Instance.new("LinearVelocity")
linearVelocity.Name = "AdaptHorizontalSpeed"
linearVelocity.Attachment0 = attachment
linearVelocity.RelativeTo = Enum.ActuatorRelativeTo.World
linearVelocity.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
linearVelocity.PrimaryTangentAxis = Vector3.new(1, 0, 0)
linearVelocity.SecondaryTangentAxis = Vector3.new(0, 0, 1)
linearVelocity.ForceLimitsEnabled = true
linearVelocity.MaxForce = 18000
linearVelocity.PlaneVelocity = Vector2.zero
linearVelocity.Parent = hrp
end
return linearVelocity
end
RunService.RenderStepped:Connect(function()
local char = LP.Character
if not char then return end
local hum = char:FindFirstChildOfClass("Humanoid")
local hrp = char:FindFirstChild("HumanoidRootPart")
if not hum or not hrp then return end
local state = hum:GetState()
local spd = getCurrentSpeedValue()
if not speedBoosterEnabled or spd <= 16 then return end
local speedVelocity = getHorizontalSpeedLinearVelocity(hrp)
if hum.PlatformStand
or state == Enum.HumanoidStateType.Physics
or state == Enum.HumanoidStateType.Ragdoll
or state == Enum.HumanoidStateType.FallingDown then
lastMoveDir = Vector3.new(0, 0, 0)
speedVelocity.PlaneVelocity = Vector2.zero
speedVelocity.Enabled = false
return
end
local aimbotActive = _G.AdaptNormalAimbotOn == true
or _G.AdaptAntiBypassAimbotOn == true
or _G.AdaptAntiDesyncAimbotOn == true
if autoLeftEnabled or autoRightEnabled then
speedVelocity.PlaneVelocity = Vector2.zero
speedVelocity.Enabled = false
elseif aimbotActive then
local aimVelocity = hrp.AssemblyLinearVelocity
speedVelocity.Enabled = true
speedVelocity.PlaneVelocity = Vector2.new(aimVelocity.X, aimVelocity.Z)
else
local md = hum.MoveDirection
if md.Magnitude > 0 then
lastMoveDir = md
speedVelocity.Enabled = true
speedVelocity.PlaneVelocity = Vector2.new(md.X * spd, md.Z * spd)
else
lastMoveDir = Vector3.new(0, 0, 0)
speedVelocity.PlaneVelocity = Vector2.zero
speedVelocity.Enabled = false
end
end
if overheadSpeedLabel then
local v = hrp.AssemblyLinearVelocity
local speedMag = Vector3.new(v.X, 0, v.Z).Magnitude
local rounded = math.floor(speedMag * 10 + 0.5) / 10
if math.abs(rounded - math.floor(rounded)) < 0.05 then
overheadSpeedLabel.Text = string.format("%d speed", math.floor(rounded + 0.5))
else
overheadSpeedLabel.Text = string.format("%.1f speed", rounded)
end
end
end)
local COLORS = {
bg = Color3.fromRGB(8, 7, 16),
row = Color3.fromRGB(18, 15, 32),
row2 = Color3.fromRGB(14, 12, 26),
stroke = Color3.fromRGB(78, 64, 140),
strokeSoft = Color3.fromRGB(62, 52, 112),
white = Color3.fromRGB(255, 255, 255),
textDim = Color3.fromRGB(176, 170, 205),
toggleBg = Color3.fromRGB(10, 9, 20),
knob = Color3.fromRGB(255, 255, 255),
accent = Color3.fromRGB(138, 104, 255),
accentDark = Color3.fromRGB(86, 62, 200),
accentOff = Color3.fromRGB(44, 38, 78),
}
_G.AdaptTechFont = (pcall(function() return Enum.Font.Michroma end)) and Enum.Font.Michroma or Enum.Font.GothamBlack
function corner(parent, radius)
local c = Instance.new("UICorner")
c.CornerRadius = UDim.new(0, radius or 8)
c.Parent = parent
return c
end
function stroke(parent, color, thickness, transparency)
local s = Instance.new("UIStroke")
s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
s.Color = color or COLORS.stroke
s.Thickness = thickness or 1
s.Transparency = transparency ~= nil and transparency or 0.45
s.Parent = parent
return s
end
function tween(obj, props, time)
TweenService:Create(obj, TweenInfo.new(time or 0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play()
end
function _G.AdaptSetRowAccent(row, on)
local bar = row and row:FindFirstChild("AccentBar")
if bar then tween(bar, {BackgroundColor3 = on and COLORS.accent or COLORS.accentOff}, 0.18) end
end
function _G.AdaptAddMovingEdgeLight(btn)
if not btn or not btn:IsA("GuiButton") then return end
if btn.Name ~= "ArrowButton" then return end
if btn:FindFirstChild("AdaptMovingEdge") then return end
local edge = Instance.new("UIStroke")
edge.Name = "AdaptMovingEdge"
edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
edge.Color = Color3.fromRGB(255,255,255)
edge.Thickness = 1.35
edge.Transparency = 0.24
edge.LineJoinMode = Enum.LineJoinMode.Round
edge.Parent = btn
local grad = Instance.new("UIGradient")
grad.Name = "MovingLight"
grad.Rotation = 0
grad.Color = ColorSequence.new({
ColorSequenceKeypoint.new(0.00, Color3.fromRGB(95,95,95)),
ColorSequenceKeypoint.new(0.38, Color3.fromRGB(125,125,125)),
ColorSequenceKeypoint.new(0.46, Color3.fromRGB(235,235,235)),
ColorSequenceKeypoint.new(0.50, Color3.fromRGB(255,255,255)),
ColorSequenceKeypoint.new(0.54, Color3.fromRGB(235,235,235)),
ColorSequenceKeypoint.new(0.62, Color3.fromRGB(125,125,125)),
ColorSequenceKeypoint.new(1.00, Color3.fromRGB(95,95,95))
})
grad.Transparency = NumberSequence.new({
NumberSequenceKeypoint.new(0.00, 0.90),
NumberSequenceKeypoint.new(0.37, 0.82),
NumberSequenceKeypoint.new(0.45, 0.28),
NumberSequenceKeypoint.new(0.50, 0.00),
NumberSequenceKeypoint.new(0.55, 0.28),
NumberSequenceKeypoint.new(0.63, 0.82),
NumberSequenceKeypoint.new(1.00, 0.90)
})
grad.Parent = edge
local info = TweenInfo.new(1.15, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1, false, 0)
pcall(function()
TweenService:Create(grad, info, {Rotation = 360}):Play()
end)
end
function _G.AdaptApplyMovingEdgeLights(root)
root = root or PlayerGui
if not root then return end
for _, obj in ipairs(root:GetDescendants()) do
if (obj:IsA("TextButton") or obj:IsA("ImageButton")) and obj.Name == "ArrowButton" then
pcall(function() _G.AdaptAddMovingEdgeLight(obj) end)
end
end
root.DescendantAdded:Connect(function(obj)
if (obj:IsA("TextButton") or obj:IsA("ImageButton")) and obj.Name == "ArrowButton" then
task.defer(function()
task.wait()
pcall(function() _G.AdaptAddMovingEdgeLight(obj) end)
end)
end
end)
end
function makeDraggable(frame)
local dragging = false
local dragStart
local startPos
local dragInput
frame.InputBegan:Connect(function(input)
if _G.AdaptGuiLocked == true then return end
if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
dragging = true
dragStart = input.Position
startPos = frame.Position
input.Changed:Connect(function()
if input.UserInputState == Enum.UserInputState.End then
dragging = false
end
end)
end
end)
frame.InputChanged:Connect(function(input)
if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
dragInput = input
end
end)
UserInputService.InputChanged:Connect(function(input)
if _G.AdaptGuiLocked == true then return end
if input == dragInput and dragging then
local delta = input.Position - dragStart
frame.Position = UDim2.new(
startPos.X.Scale,
startPos.X.Offset + delta.X,
startPos.Y.Scale,
startPos.Y.Offset + delta.Y
)
end
end)
end
local Gui = Instance.new("ScreenGui")
Gui.Name = "ApexHub"
Gui.ResetOnSpawn = false
Gui.IgnoreGuiInset = true
Gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
Gui.DisplayOrder = 999
safeParentGui(Gui)
local FULL_MAIN_SIZE = UDim2.new(0, 424, 0, 536)
local Main = Instance.new("Frame")
Main.Name = "Main"
Main.AnchorPoint = Vector2.new(0, 0.5)
Main.Size = FULL_MAIN_SIZE
Main.Position = tableToUDim2(savedMainPositionTable, UDim2.new(0, 20, 0.5, 0))
savedMainPositionTable = udim2ToTable(Main.Position)
Main.BackgroundColor3 = COLORS.bg
Main.BorderSizePixel = 0
Main.Active = true
Main.ClipsDescendants = false
Main.Parent = Gui
corner(Main, 18)
stroke(Main, COLORS.stroke, 1.1, 0.35)
makeDraggable(Main)
Main:GetPropertyChangedSignal("Position"):Connect(function()
savedMainPositionTable = udim2ToTable(Main.Position)
end)
local MiniFrame = Instance.new("Frame")
MiniFrame.Name = "MiniFrame"
MiniFrame.AnchorPoint = Vector2.new(0, 0)
MiniFrame.Size = UDim2.new(0, 110, 0, 32)
local MINI_DEFAULT_POSITION = UDim2.new(0, 0, 0.48, -16)
MiniFrame.Position = MINI_DEFAULT_POSITION
savedMiniPositionTable = nil
MiniFrame.BackgroundColor3 = Color3.fromRGB(14, 14, 18)
MiniFrame.BackgroundTransparency = 0.08
MiniFrame.BorderSizePixel = 0
MiniFrame.Visible = false
MiniFrame.Active = true
MiniFrame.ZIndex = 20
MiniFrame.Parent = Gui
corner(MiniFrame, 16)
local MiniButton = Instance.new("TextButton")
MiniButton.Name = "MiniButton"
MiniButton.Size = UDim2.new(1, -4, 1, -4)
MiniButton.Position = UDim2.new(0, 2, 0, 2)
MiniButton.BackgroundTransparency = 1
MiniButton.Text = ""
MiniButton.TextColor3 = Color3.fromRGB(255, 255, 255)
MiniButton.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
MiniButton.TextStrokeTransparency = 1
MiniButton.TextSize = 11
MiniButton.Font = Enum.Font.GothamMedium
MiniButton.TextXAlignment = Enum.TextXAlignment.Center
MiniButton.AutoButtonColor = false
MiniButton.ZIndex = 24
MiniButton.Parent = MiniFrame
local AdaptMiniLogo = Instance.new("ImageLabel")
AdaptMiniLogo.Name = "AdaptMiniLogo"
AdaptMiniLogo.BackgroundTransparency = 1
AdaptMiniLogo.Size = UDim2.new(1, -12, 1, -8)
AdaptMiniLogo.Position = UDim2.new(0, 6, 0, 4)
AdaptMiniLogo.Image = _APEX_SMALL_ASSET
AdaptMiniLogo.ScaleType = Enum.ScaleType.Fit
AdaptMiniLogo.ZIndex = 23
AdaptMiniLogo.Active = false
AdaptMiniLogo.Parent = MiniButton
local MiniShimmerText = Instance.new("TextLabel")
MiniShimmerText.Name = "MiniShimmerText"
MiniShimmerText.Size = UDim2.new(1, 0, 1, 0)
MiniShimmerText.Position = UDim2.new(0, 0, 0, 0)
MiniShimmerText.BackgroundTransparency = 1
MiniShimmerText.Text = ""
MiniShimmerText.TextColor3 = Color3.fromRGB(255,255,255)
MiniShimmerText.TextTransparency = 0
MiniShimmerText.TextStrokeTransparency = 1
MiniShimmerText.TextSize = 11
MiniShimmerText.Font = Enum.Font.GothamMedium
MiniShimmerText.TextXAlignment = Enum.TextXAlignment.Center
MiniShimmerText.Active = false
MiniShimmerText.Selectable = false
MiniShimmerText.ZIndex = 22
MiniShimmerText.Visible = false
MiniShimmerText.Parent = MiniFrame
local MiniShimmerGradient = Instance.new("UIGradient")
MiniShimmerGradient.Rotation = 8
MiniShimmerGradient.Offset = Vector2.new(-1.45, 0)
MiniShimmerGradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0.00, Color3.fromRGB(255,255,255)),
    ColorSequenceKeypoint.new(0.35, Color3.fromRGB(255,255,255)),
    ColorSequenceKeypoint.new(0.44, Color3.fromRGB(235,235,235)),
    ColorSequenceKeypoint.new(0.50, Color3.fromRGB(255,255,255)),
    ColorSequenceKeypoint.new(0.56, Color3.fromRGB(235,235,235)),
    ColorSequenceKeypoint.new(0.65, Color3.fromRGB(255,255,255)),
    ColorSequenceKeypoint.new(1.00, Color3.fromRGB(255,255,255))
})
MiniShimmerGradient.Transparency = NumberSequence.new({
    NumberSequenceKeypoint.new(0.00, 1.00),
    NumberSequenceKeypoint.new(0.34, 1.00),
    NumberSequenceKeypoint.new(0.40, 0.88),
    NumberSequenceKeypoint.new(0.44, 0.55),
    NumberSequenceKeypoint.new(0.48, 0.16),
    NumberSequenceKeypoint.new(0.50, 0.00),
    NumberSequenceKeypoint.new(0.52, 0.16),
    NumberSequenceKeypoint.new(0.56, 0.55),
    NumberSequenceKeypoint.new(0.60, 0.88),
    NumberSequenceKeypoint.new(0.66, 1.00),
    NumberSequenceKeypoint.new(1.00, 1.00)
})
MiniShimmerGradient.Parent = MiniShimmerText
local MiniGlowText = MiniShimmerText:Clone()
MiniGlowText.Name = "MiniGlowText"
MiniGlowText.TextTransparency = 0.42
MiniGlowText.TextStrokeTransparency = 1
MiniGlowText.ZIndex = 21
MiniGlowText.Visible = false
MiniGlowText.Parent = MiniFrame
local MiniGlowGradient = MiniShimmerGradient:Clone()
MiniGlowGradient.Parent = MiniGlowText
task.spawn(function()
    while false do
        MiniShimmerGradient.Offset = Vector2.new(-1.45, 0)
        MiniGlowGradient.Offset = Vector2.new(-1.45, 0)
        local t1 = TweenService:Create(
            MiniShimmerGradient,
            TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut),
            {Offset = Vector2.new(1.45, 0)}
        )
        local t2 = TweenService:Create(
            MiniGlowGradient,
            TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut),
            {Offset = Vector2.new(1.45, 0)}
        )
        t1:Play()
        t2:Play()
        t1.Completed:Wait()
        task.wait(1.1)
    end
end)
local MiniShade = Instance.new("Frame")
MiniShade.Name = "MiniShade"
MiniShade.Size = UDim2.new(1, -4, 1, -4)
MiniShade.Position = UDim2.new(0, 2, 0, 2)
MiniShade.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
MiniShade.BackgroundTransparency = 0.12
MiniShade.BorderSizePixel = 0
MiniShade.ZIndex = 20
MiniShade.Parent = MiniFrame
MiniButton.MouseEnter:Connect(function()
TweenService:Create(MiniFrame, TweenInfo.new(0.15), {BackgroundColor3 = Color3.fromRGB(20, 20, 24)}):Play()
end)
MiniButton.MouseLeave:Connect(function()
TweenService:Create(MiniFrame, TweenInfo.new(0.15), {BackgroundColor3 = Color3.fromRGB(14, 14, 18)}):Play()
end)
corner(MiniShade, 14)
local MiniAdaptStroke = Instance.new("UIStroke")
MiniAdaptStroke.Color = Color3.fromRGB(255,255,255)
MiniAdaptStroke.Thickness = 1
MiniAdaptStroke.Transparency = 0.45
MiniAdaptStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
MiniAdaptStroke.Parent = MiniFrame
do
local miniDragging = false
local miniDragStart = nil
local miniStartPos = nil
local miniMoved = false
local miniHeldInput = nil
local DRAG_DEADZONE = 6
MiniButton.InputBegan:Connect(function(input)
if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
miniDragging = true
miniMoved = false
miniHeldInput = input
miniDragStart = input.Position
miniStartPos = MiniFrame.Position
end
end)
UserInputService.InputChanged:Connect(function(input)
if not miniDragging then return end
if input.UserInputType == Enum.UserInputType.Touch and input ~= miniHeldInput then return end
if input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch then return end
if not miniDragStart or not miniStartPos then return end
local delta = input.Position - miniDragStart
if math.abs(delta.X) > DRAG_DEADZONE or math.abs(delta.Y) > DRAG_DEADZONE then
miniMoved = true
end
MiniFrame.Position = UDim2.new(
miniStartPos.X.Scale,
miniStartPos.X.Offset + delta.X,
miniStartPos.Y.Scale,
miniStartPos.Y.Offset + delta.Y
)
end)
UserInputService.InputEnded:Connect(function(input)
if input ~= miniHeldInput then return end
local wasDrag = miniMoved
miniDragging = false
miniHeldInput = nil
miniDragStart = nil
miniStartPos = nil
if wasDrag then
return
end
Main.Visible = true
MiniFrame.Visible = false
Main.Size = FULL_MAIN_SIZE
savedMainPositionTable = udim2ToTable(Main.Position)
end)
end
local BackgroundIDs = {
"90631990302263",
"109619268613730",
"88369503310562",
"80708025126373",
"102253425322931",
"90453834580322",
"135181794444219",
}
local ButtonImageIDs = {
"90631990302263",
"111941119745474",
"88369503310562",
"80708025126373",
"102253425322931",
"138739435956313",
"135181794444219",
}
_G.AdaptThemeColors = _G.AdaptThemeColors or {
PURPLE = Color3.fromRGB(207, 159, 255),
BLUE   = Color3.fromRGB(58, 128, 245),
RED    = Color3.fromRGB(232, 52, 68),
PINK   = Color3.fromRGB(255, 105, 180),
YELLOW = Color3.fromRGB(255, 214, 0),
GREY   = Color3.fromRGB(90, 90, 90),
WHITE  = Color3.fromRGB(255, 255, 255),
FOREST = Color3.fromRGB(46, 139, 87),
}
_G.AdaptThemeName = tostring(savedConfig.currentThemeName or _G.AdaptThemeName or "WHITE")
if _G.AdaptBorderGradient and _G.AdaptBorderSequence then _G.AdaptBorderGradient.Color = _G.AdaptBorderSequence(_G.AdaptThemeColors[_G.AdaptThemeName] or _G.AdaptThemeColors.WHITE) end
currentBackground = tonumber(savedConfig.currentBackground) or currentBackground
_G.AdaptBodyLockEnabled = savedConfig.bodyLockEnabled == true
_G.AdaptBodyLockRadius = tonumber(savedConfig.bodyLockRadius) or _G.AdaptBodyLockRadius or 60
if savedConfig.mobileButtonScale ~= nil then _G.AdaptMobileButtonScale = tonumber(savedConfig.mobileButtonScale) or _G.AdaptMobileButtonScale or 0.75 end
if savedConfig.guiScaleValue ~= nil then _G.AdaptGuiScaleValue = tonumber(savedConfig.guiScaleValue) or _G.AdaptGuiScaleValue end
if savedConfig.stealUiScaleValue ~= nil then _G.AdaptProgressBarScaleValue = tonumber(savedConfig.stealUiScaleValue) or _G.AdaptProgressBarScaleValue end
_G.AdaptHeadlessEnabled = savedConfig.headlessEnabled == true
_G.AdaptKorbloxEnabled = savedConfig.korbloxEnabled == true
local BgImage = Instance.new("ImageLabel")
BgImage.Name = "CustomBackground"
BgImage.BackgroundTransparency = 1
BgImage.ImageTransparency = 0
BgImage.ScaleType = Enum.ScaleType.Crop
BgImage.Size = UDim2.new(1, 0, 1, 0)
BgImage.Position = UDim2.new(0, 0, 0, 0)
BgImage.Visible = false
BgImage.ZIndex = 1
BgImage.Parent = Main
corner(BgImage, 18)
function applyBackground(index)
currentBackground = index or 0
if currentBackground == 0 then
Main.BackgroundColor3 = COLORS.bg
BgImage.Visible = false
do end
return "None"
end
local id = BackgroundIDs[currentBackground]
if id then
BgImage.Image = "rbxassetid://" .. id
local selectedTint = _G.AdaptThemeColors[_G.AdaptThemeName] or _G.AdaptThemeColors.WHITE
BgImage.ImageColor3 = selectedTint
if AdaptLogoAsset then AdaptLogoAsset.ImageColor3 = selectedTint end
BgImage.Visible = true
do end
return "Image " .. tostring(currentBackground)
end
currentBackground = 0
BgImage.Visible = false
do end
return "None"
end
applyBackground(currentBackground)
local Title = Instance.new("TextLabel")
Title.Name = "Title"
Title.BackgroundTransparency = 1
Title.Size = UDim2.new(1, -110, 0, 44)
Title.Position = UDim2.new(0, 55, 0, 24)
Title.Text = ""
Title.TextColor3 = COLORS.white
Title.TextStrokeTransparency = 1
Title.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
Title.Font = Enum.Font.GothamMedium
Title.TextSize = 38
Title.TextXAlignment = Enum.TextXAlignment.Center
Title.ZIndex = 6
Title.Parent = Main
Title.Visible = false
local AdaptLogoAsset = Instance.new("ImageLabel")
AdaptLogoAsset.Name = "LogoAsset"
AdaptLogoAsset.ZIndex = 6
AdaptLogoAsset.Position = UDim2.new(0.5, -150, 0, -18)
AdaptLogoAsset.Size = UDim2.new(0, 300, 0, 150)
AdaptLogoAsset.BackgroundTransparency = 1
AdaptLogoAsset.Image = _APEX_LARGE_ASSET
AdaptLogoAsset.ScaleType = Enum.ScaleType.Fit
AdaptLogoAsset.Parent = Main
AdaptLogoAsset.ImageColor3 = _G.AdaptThemeColors[_G.AdaptThemeName] or _G.AdaptThemeColors.WHITE
local TitleSweepText = Title:Clone()
TitleSweepText.Name = "TitleSweepText"
TitleSweepText.TextColor3 = Color3.fromRGB(0, 0, 0)
TitleSweepText.TextTransparency = 0
TitleSweepText.TextStrokeTransparency = 1
TitleSweepText.BackgroundTransparency = 1
TitleSweepText.ZIndex = Title.ZIndex + 1
TitleSweepText.Visible = false
TitleSweepText.Parent = Main
local SweepGradient = Instance.new("UIGradient")
SweepGradient.Rotation = 12
SweepGradient.Offset = Vector2.new(-1.25, 0)
SweepGradient.Transparency = NumberSequence.new({
    NumberSequenceKeypoint.new(0.00, 1),
    NumberSequenceKeypoint.new(0.43, 1),
    NumberSequenceKeypoint.new(0.49, 0.55),
    NumberSequenceKeypoint.new(0.50, 0.00),
    NumberSequenceKeypoint.new(0.51, 0.55),
    NumberSequenceKeypoint.new(0.57, 1),
    NumberSequenceKeypoint.new(1.00, 1)
})
SweepGradient.Parent = TitleSweepText
task.spawn(function()
    while false do
        SweepGradient.Offset = Vector2.new(-1.25, 0)
        local sweepTween = TweenService:Create(
            SweepGradient,
            TweenInfo.new(0.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
            {Offset = Vector2.new(1.25, 0)}
        )
        sweepTween:Play()
        sweepTween.Completed:Wait()
        task.wait(1.2)
    end
end)
local HeaderDivider = Instance.new("Frame")
HeaderDivider.Name = "HeaderDivider"
HeaderDivider.BackgroundColor3 = Color3.fromRGB(70, 70, 82)
HeaderDivider.BackgroundTransparency = 1
HeaderDivider.BorderSizePixel = 0
HeaderDivider.Size = UDim2.new(1, -34, 0, 1)
HeaderDivider.Position = UDim2.new(0, 17, 0, 96)
HeaderDivider.ZIndex = 6
HeaderDivider.Visible = false
HeaderDivider.Parent = Main
local Close = Instance.new("TextButton")
Close.Name = "Close"
Close.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
Close.BackgroundTransparency = 0.28
Close.Text = "-"
Close.TextColor3 = COLORS.white
Close.TextSize = 22
Close.Font = Enum.Font.GothamMedium
Close.Size = UDim2.new(0, 32, 0, 28)
Close.Position = UDim2.new(1, -42, 0, 14)
Close.AutoButtonColor = false
Close.ZIndex = 5
Close.Parent = Main
corner(Close, 8)
stroke(Close, COLORS.stroke, 1, 0.35)
local Content = Instance.new("Frame")
Content.Name = "Content"
Content.BackgroundTransparency = 1
Content.Position = UDim2.new(0, 84, 0, 103)
Content.Size = UDim2.new(1, -97, 1, -113)
Content.ZIndex = 3
Content.Parent = Main
local Tabs = Instance.new("Frame")
Tabs.Name = "Tabs"
Tabs.BackgroundTransparency = 1
Tabs.Position = UDim2.new(0, 12, 0, 108)
Tabs.Size = UDim2.new(0, 58, 1, -120)
Tabs.ZIndex = 3
Tabs.Parent = Main
local RailLine = Instance.new("Frame")
RailLine.Name = "RailLine"
RailLine.BorderSizePixel = 0
RailLine.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
RailLine.Position = UDim2.new(0, 75, 0, 108)
RailLine.Size = UDim2.new(0, 1, 1, -120)
RailLine.ZIndex = 3
local railGrad = Instance.new("UIGradient")
railGrad.Rotation = 90
railGrad.Color = ColorSequence.new(COLORS.accent, Color3.fromRGB(255, 90, 200))
railGrad.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1)})
railGrad.Parent = RailLine
RailLine.Parent = Main
do
local IDLE_DELAY = 5
local FADE_TIME = 0.45
local idleToken = 0
local idleCollapsed = false
local savedTransparency = setmetatable({}, {__mode = "k"})
local activeTweens = setmetatable({}, {__mode = "k"})
local function rememberObject(obj)
    if savedTransparency[obj] then return end
    local data = {}
    if obj:IsA("GuiObject") then
        data.BackgroundTransparency = obj.BackgroundTransparency
    end
    if obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox") then
        data.TextTransparency = obj.TextTransparency
        data.TextStrokeTransparency = obj.TextStrokeTransparency
    end
    if obj:IsA("ImageLabel") or obj:IsA("ImageButton") then
        data.ImageTransparency = obj.ImageTransparency
    end
    if obj:IsA("UIStroke") then
        data.Transparency = obj.Transparency
    end
    savedTransparency[obj] = data
end
local function tweenObject(obj, collapsed)
    rememberObject(obj)
    local base = savedTransparency[obj]
    if not base then return end
    if activeTweens[obj] then
        pcall(function() activeTweens[obj]:Cancel() end)
        activeTweens[obj] = nil
    end
    local goal = {}
    if base.BackgroundTransparency ~= nil then
        goal.BackgroundTransparency = collapsed and math.max(base.BackgroundTransparency, 0.78) or base.BackgroundTransparency
    end
    if base.TextTransparency ~= nil then
        goal.TextTransparency = collapsed and math.max(base.TextTransparency, 0.58) or base.TextTransparency
    end
    if base.TextStrokeTransparency ~= nil then
        goal.TextStrokeTransparency = collapsed and math.max(base.TextStrokeTransparency, 0.82) or base.TextStrokeTransparency
    end
    if base.ImageTransparency ~= nil then
        goal.ImageTransparency = collapsed and math.max(base.ImageTransparency, 0.68) or base.ImageTransparency
    end
    if base.Transparency ~= nil then
        goal.Transparency = collapsed and math.max(base.Transparency, 0.72) or base.Transparency
    end
    if next(goal) then
        local tw = TweenService:Create(
            obj,
            TweenInfo.new(FADE_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
            goal
        )
        activeTweens[obj] = tw
        tw:Play()
    end
end
local restoreToken = 0
local function forceOriginalTransparency()
    for obj, base in pairs(savedTransparency) do
        if obj and obj.Parent and base then
            if activeTweens[obj] then
                pcall(function() activeTweens[obj]:Cancel() end)
                activeTweens[obj] = nil
            end
            pcall(function()
                if base.BackgroundTransparency ~= nil then obj.BackgroundTransparency = base.BackgroundTransparency end
                if base.TextTransparency ~= nil then obj.TextTransparency = base.TextTransparency end
                if base.TextStrokeTransparency ~= nil then obj.TextStrokeTransparency = base.TextStrokeTransparency end
                if base.ImageTransparency ~= nil then obj.ImageTransparency = base.ImageTransparency end
                if base.Transparency ~= nil then obj.Transparency = base.Transparency end
            end)
        end
    end
end
local function setMenuIdleCollapsed(state)
    local newState = state == true
    restoreToken += 1
    local myRestoreToken = restoreToken
    if newState and not idleCollapsed then
        savedTransparency = setmetatable({}, {__mode = "k"})
        for _, root in ipairs({Content, Tabs, Close, HeaderDivider}) do
            rememberObject(root)
            for _, obj in ipairs(root:GetDescendants()) do
                rememberObject(obj)
            end
        end
    end
    idleCollapsed = newState
    Content.Visible = true
    Tabs.Visible = true
    Close.Visible = true
    HeaderDivider.Visible = false
    for _, root in ipairs({Content, Tabs, Close, HeaderDivider}) do
        tweenObject(root, idleCollapsed)
        for _, obj in ipairs(root:GetDescendants()) do
            tweenObject(obj, idleCollapsed)
        end
    end
    if not newState then
        task.delay(FADE_TIME + 0.08, function()
            if myRestoreToken ~= restoreToken or idleCollapsed then return end
            local untilTime = tick() + 1.5
            repeat
                if myRestoreToken ~= restoreToken or idleCollapsed then return end
                forceOriginalTransparency()
                RunService.RenderStepped:Wait()
            until tick() >= untilTime
            forceOriginalTransparency()
        end)
    end
end
local function cancelIdleAndRestore()
    idleToken += 1
    if idleCollapsed then
        setMenuIdleCollapsed(false)
    elseif next(savedTransparency) then
        forceOriginalTransparency()
    end
end
local function scheduleIdleCollapse()
    if UserInputService.TouchEnabled and not UserInputService.MouseEnabled then return end
    idleToken += 1
    local myToken = idleToken
    task.delay(IDLE_DELAY, function()
        if myToken ~= idleToken then return end
        if not Main or not Main.Parent or not Main.Visible then return end
        setMenuIdleCollapsed(true)
    end)
end
Main.MouseEnter:Connect(cancelIdleAndRestore)
Main.MouseLeave:Connect(scheduleIdleCollapse)
RunService.RenderStepped:Connect(function()
    if not Main or not Main.Parent or not Main.Visible then return end
    if UserInputService.TouchEnabled and not UserInputService.MouseEnabled then return end
    local mousePos = UserInputService:GetMouseLocation()
    local pos = Main.AbsolutePosition
    local size = Main.AbsoluteSize
    local inside = mousePos.X >= pos.X and mousePos.X <= pos.X + size.X
        and mousePos.Y >= pos.Y and mousePos.Y <= pos.Y + size.Y
    if inside then
        if idleCollapsed then
            cancelIdleAndRestore()
        else
            for _, root in ipairs({Content, Tabs, Close, HeaderDivider}) do
                if root:IsA("TextLabel") or root:IsA("TextButton") or root:IsA("TextBox") then
                    root.TextTransparency = 0
                end
                for _, obj in ipairs(root:GetDescendants()) do
                    if obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox") then
                        if obj.Visible then
                            obj.TextTransparency = 0
                        end
                    end
                end
            end
        end
    end
end)
Main.DescendantAdded:Connect(function(obj)
    if idleCollapsed then
        task.defer(function()
            if obj and obj.Parent then
                savedTransparency[obj] = nil
                tweenObject(obj, true)
            end
        end)
    end
end)
task.defer(scheduleIdleCollapse)
end
local TabLayout = Instance.new("UIListLayout")
TabLayout.FillDirection = Enum.FillDirection.Vertical
TabLayout.Padding = UDim.new(0, 8)
TabLayout.SortOrder = Enum.SortOrder.LayoutOrder
TabLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
TabLayout.Parent = Tabs
local pages = {}
local tabButtons = {}
local tabNames = {"MOVEMENT", "COMBAT", "KEYBINDS", "VISUALS", "MENU", "SETTINGS"}
local activeTab = "MOVEMENT"
function addPage(name)
local page = Instance.new("ScrollingFrame")
page.Name = name
page.BackgroundTransparency = 1
page.BorderSizePixel = 0
page.ScrollBarThickness = 0
page.ScrollBarImageTransparency = 1
page.CanvasSize = UDim2.new(0, 0, 0, 0)
page.AutomaticCanvasSize = Enum.AutomaticSize.Y
page.Size = UDim2.new(1, 0, 1, 0)
page.ZIndex = 3
page.Visible = false
page.Parent = Content
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 7)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = page
pages[name] = page
return page
end
function setTab(name)
activeTab = name
for pageName, page in pairs(pages) do
page.Visible = pageName == name
end
for tabName, btn in pairs(tabButtons) do
local on = tabName == name
btn.TextColor3 = on and COLORS.white or COLORS.textDim
btn.BackgroundColor3 = COLORS.accent
btn.BackgroundTransparency = on and 0.1 or 1
local st = btn:FindFirstChildOfClass("UIStroke")
if st then
st.Color = on and COLORS.accent or COLORS.stroke
st.Thickness = 1
st.Transparency = 0.45
end
end
end
for _, name in ipairs(tabNames) do
addPage(name)
local btn = Instance.new("TextButton")
btn.Name = name
btn.Size = UDim2.new(1, 0, 0, 46)
btn.BackgroundColor3 = Color3.fromRGB(255,255,255)
btn.BackgroundTransparency = 1
btn.BorderSizePixel = 0
btn.Text = ({MOVEMENT="MOVE", KEYBINDS="KBM", MENU="CTRL", VISUALS="VISUAL", SETTINGS="SET"})[name] or name
btn.LayoutOrder = ({MOVEMENT=1, COMBAT=2, KEYBINDS=3, MENU=4, VISUALS=5, SETTINGS=6})[name] or 99
btn.TextColor3 = COLORS.textDim
btn.TextStrokeColor3 = Color3.fromRGB(0,0,0)
btn.TextStrokeTransparency = 1
btn.TextSize = 11
btn.TextScaled = true
btn.TextWrapped = true
btn.Font = _G.AdaptTechFont
btn.AutoButtonColor = false
btn.ZIndex = 4
btn.Parent = Tabs
local tabTextConstraint = Instance.new("UITextSizeConstraint")
tabTextConstraint.MinTextSize = 6
tabTextConstraint.MaxTextSize = 12
tabTextConstraint.Parent = btn
corner(btn, 14)
stroke(btn, COLORS.stroke, 1.2, 0.45)
tabButtons[name] = btn
local targetTabName = name
btn.MouseButton1Click:Connect(function()
setTab(targetTabName)
end)
end
function section(parent, text, order)
local label = Instance.new("TextLabel")
label.Name = text
label.BackgroundTransparency = 1
label.Text = text
label.TextColor3 = Color3.fromRGB(184, 164, 255)
label.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
label.TextStrokeTransparency = 1
label.TextSize = 10
label.Font = _G.AdaptTechFont
label.TextXAlignment = Enum.TextXAlignment.Left
label.Size = UDim2.new(1, -6, 0, 15)
label.LayoutOrder = order
label.ZIndex = 8
label.Parent = parent
local ul = Instance.new("Frame")
ul.Name = "Underline"
ul.BorderSizePixel = 0
ul.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
ul.Size = UDim2.new(1, 0, 0, 1)
ul.Position = UDim2.new(0, 0, 1, -1)
ul.ZIndex = 8
local ug = Instance.new("UIGradient")
ug.Color = ColorSequence.new(COLORS.accent, Color3.fromRGB(255, 90, 200))
ug.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1)})
ug.Parent = ul
ul.Parent = label
return label
end
function baseRow(parent, labelText, order)
local row = Instance.new("Frame")
row.Name = labelText
row.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
row.BackgroundTransparency = 0.45
row.Size = UDim2.new(1, -4, 0, 36)
row.BorderSizePixel = 0
row.LayoutOrder = order
row.ZIndex = 4
row.Parent = parent
corner(row, 12)
stroke(row, COLORS.strokeSoft, 1.15, 0.38)
local rowGrad = Instance.new("UIGradient")
rowGrad.Rotation = 0
rowGrad.Color = ColorSequence.new(Color3.fromRGB(52, 36, 112), Color3.fromRGB(14, 12, 30))
rowGrad.Parent = row
local accentBar = Instance.new("Frame")
accentBar.Name = "AccentBar"
accentBar.BackgroundColor3 = COLORS.accentOff
accentBar.BorderSizePixel = 0
accentBar.Size = UDim2.new(0, 4, 1, -14)
accentBar.Position = UDim2.new(0, 5, 0, 7)
accentBar.ZIndex = 5
accentBar.Parent = row
corner(accentBar, 2)
local label = Instance.new("TextLabel")
label.Name = "Label"
label.BackgroundTransparency = 1
label.Text = labelText
label.TextColor3 = Color3.fromRGB(245, 245, 255)
label.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
label.TextStrokeTransparency = 1
label.TextSize = 12
label.Font = Enum.Font.GothamMedium
label.TextXAlignment = Enum.TextXAlignment.Left
label.Position = UDim2.new(0, 16, 0, 0)
label.Size = UDim2.new(1, -136, 1, 0)
label.ZIndex = 5
label.Parent = row
return row
end
function textboxRow(parent, labelText, value, order)
local row = baseRow(parent, labelText, order)
local box = Instance.new("TextBox")
box.Name = "ValueBox"
box.BackgroundColor3 = Color3.fromRGB(8, 8, 12)
box.BackgroundTransparency = 0.5
box.Text = tostring(value or "")
box.TextColor3 = COLORS.white
box.TextSize = 12
box.Font = Enum.Font.GothamMedium
box.ClearTextOnFocus = false
box.Size = UDim2.new(0, 58, 0, 24)
box.Position = UDim2.new(1, -68, 0.5, -12)
box.BorderSizePixel = 0
box.ZIndex = 6
box.Parent = row
corner(box, 7)
stroke(box, COLORS.strokeSoft, 1, 0.45)
return row, box
end
function toggleRow(parent, labelText, default, order)
local row = baseRow(parent, labelText, order)
local button = Instance.new("TextButton")
button.Name = "ToggleButton"
button.BackgroundTransparency = 1
button.Text = ""
button.Size = UDim2.new(1, 0, 1, 0)
button.Position = UDim2.new(0, 0, 0, 0)
button.AutoButtonColor = false
button.ZIndex = 7
button.Parent = row
local track = Instance.new("Frame")
track.Name = "Track"
track.BackgroundColor3 = Color3.fromRGB(6,6,9)
track.BackgroundTransparency = 0
track.Size = UDim2.new(0, 36, 0, 20)
track.Position = UDim2.new(1, -50, 0.5, -10)
track.BorderSizePixel = 0
track.ZIndex = 5
track.Parent = button
corner(track, 9)
stroke(track, COLORS.strokeSoft, 1, 0.45)
local knob = Instance.new("Frame")
knob.Name = "Knob"
knob.BackgroundColor3 = Color3.fromRGB(255,255,255)
knob.Size = UDim2.new(0, 14, 0, 14)
knob.Position = default and UDim2.new(1, -17, 0.5, -7) or UDim2.new(0, 3, 0.5, -7)
knob.BorderSizePixel = 0
knob.ZIndex = 6
knob.Parent = track
corner(knob, 999)
local shine = Instance.new("Frame")
shine.Name = "Shine"
shine.BackgroundColor3 = COLORS.white
shine.BackgroundTransparency = 0.72
shine.Size = UDim2.new(1, -4, 0, 4)
shine.Position = UDim2.new(0, 2, 0, 2)
shine.BorderSizePixel = 0
shine.ZIndex = 7
shine.Parent = knob
corner(shine, 4)
local state = default and true or false
local trackStroke = track:FindFirstChildOfClass("UIStroke")
local rowStroke = row:FindFirstChildOfClass("UIStroke")
local function setVisual(on)
state = on and true or false
_G.AdaptSetRowAccent(row, state)
tween(knob, {
Position = state and UDim2.new(1,-17,0.5,-7) or UDim2.new(0,3,0.5,-7),
BackgroundColor3 = state and COLORS.accent or Color3.fromRGB(255,255,255)
}, 0.18)
tween(track, {
BackgroundColor3 = state and COLORS.accentDark or Color3.fromRGB(6,6,9),
BackgroundTransparency = 0
}, 0.18)
if trackStroke then
tween(trackStroke, {
Color = state and COLORS.accent or COLORS.stroke,
Transparency = state and 0 or 0.45,
Thickness = state and 1.6 or 1
}, 0.18)
end
if rowStroke then
rowStroke.Thickness = 1
end
row.BackgroundTransparency = 0.5
end
setVisual(state)
button.Activated:Connect(function()
end)
return row, setVisual
end
_G.AdaptSyncToggleVisuals = function()
pcall(function() if setAutoStealVisual then setAutoStealVisual(autoStealEnabled == true) end end)
pcall(function() if setInfJumpVisual then setInfJumpVisual(infJumpEnabled == true) end end)
pcall(function() if setAntiRagdollVisual then setAntiRagdollVisual(antiRagdollEnabled == true) end end)
pcall(function() if setAutoCarrySpeedVisual then setAutoCarrySpeedVisual(autoCarrySpeedEnabled == true) end end)
pcall(function() if setAutoTPVisual then setAutoTPVisual(autoTPEnabled == true) end end)
pcall(function() if setAutoResetOnMedVisual then setAutoResetOnMedVisual(autoResetOnMedEnabled == true) end end)
end
_G.AdaptActionToggleRow = function(parent, labelText, default, order)
local row = baseRow(parent, labelText, order)
local button = Instance.new("TextButton")
button.Name = "ToggleButton"
button.BackgroundTransparency = 1
button.Text = ""
button.Size = UDim2.new(1, 0, 1, 0)
button.Position = UDim2.new(0, 0, 0, 0)
button.AutoButtonColor = false
button.ZIndex = 7
button.Parent = row
local track = Instance.new("Frame")
track.Name = "Track"
track.BackgroundColor3 = Color3.fromRGB(6,6,9)
track.BackgroundTransparency = 0
track.Size = UDim2.new(0, 36, 0, 20)
track.Position = UDim2.new(1, -50, 0.5, -10)
track.BorderSizePixel = 0
track.ZIndex = 5
track.Parent = button
corner(track, 9)
stroke(track, COLORS.strokeSoft, 1, 0.45)
local knob = Instance.new("Frame")
knob.Name = "Knob"
knob.BackgroundColor3 = Color3.fromRGB(255,255,255)
knob.Size = UDim2.new(0, 14, 0, 14)
knob.Position = default and UDim2.new(1, -17, 0.5, -7) or UDim2.new(0, 3, 0.5, -7)
knob.BorderSizePixel = 0
knob.ZIndex = 6
knob.Parent = track
corner(knob, 999)
local shine = Instance.new("Frame")
shine.Name = "Shine"
shine.BackgroundColor3 = COLORS.white
shine.BackgroundTransparency = 0.72
shine.Size = UDim2.new(1, -4, 0, 4)
shine.Position = UDim2.new(0, 2, 0, 2)
shine.BorderSizePixel = 0
shine.ZIndex = 7
shine.Parent = knob
corner(shine, 4)
local trackStroke = track:FindFirstChildOfClass("UIStroke")
local rowStroke = row:FindFirstChildOfClass("UIStroke")
local function setVisual(on)
local state = on and true or false
_G.AdaptSetRowAccent(row, state)
tween(knob, {
Position = state and UDim2.new(1, -17, 0.5, -7) or UDim2.new(0, 3, 0.5, -7),
BackgroundColor3 = state and COLORS.accent or Color3.fromRGB(255,255,255)
}, 0.18)
tween(track, {
BackgroundTransparency = 0,
BackgroundColor3 = state and COLORS.accentDark or Color3.fromRGB(6,6,9)
}, 0.18)
if trackStroke then
tween(trackStroke, {
Color = state and COLORS.accent or COLORS.stroke,
Transparency = state and 0 or 0.45,
Thickness = state and 1.6 or 1
}, 0.18)
end
if rowStroke then
tween(rowStroke, {
Color = COLORS.stroke,
Transparency = 0.45,
Thickness = 1
}, 0.18)
end
tween(row, {BackgroundTransparency = 0.5}, 0.18)
end
setVisual(default)
return row, setVisual, button
end
function dropdownRow(parent, labelText, value, order)
local row = baseRow(parent, labelText, order)
local select = Instance.new("TextButton")
select.Name = "Dropdown"
select.BackgroundColor3 = Color3.fromRGB(8, 8, 12)
select.BackgroundTransparency = 0.5
select.Text = tostring(value or "None") .. "  ▼"
select.TextColor3 = COLORS.white
select.TextSize = 11
select.Font = Enum.Font.GothamMedium
select.Size = UDim2.new(0, 70, 0, 24)
select.Position = UDim2.new(1, -80, 0.5, -12)
select.BorderSizePixel = 0
select.ZIndex = 6
select.Parent = row
corner(select, 7)
stroke(select, COLORS.strokeSoft, 1, 0.45)
return row, select
end
function refreshAnimationPackRow()
local displayName = tostring(selectedAnimationPack or "OFF")
if animationPackValueLabel and animationPackValueLabel.Parent then
animationPackValueLabel.Text = displayName
end
pcall(function()
    if pages and pages.VISUALS then
        for _, obj in ipairs(pages.VISUALS:GetDescendants()) do
            if obj:IsA("TextLabel") and obj.Name == "AnimationPackValue" then
                obj.Text = displayName
            end
        end
    end
end)
end
function animationPackRow(parent, order)
local row = baseRow(parent, "Animation Pack", order)
row.Size = UDim2.new(1,-4,0,52)
row.BackgroundTransparency = 1
local animRowStroke = row:FindFirstChildOfClass("UIStroke")
if animRowStroke then animRowStroke.Transparency = 1 end
local label = row:FindFirstChild("Label")
if label then
label.Text = "Animation Pack"
label.Position = UDim2.new(0,2,0,0)
label.Size = UDim2.new(1,0,0,16)
label.TextSize = 12
label.Font = Enum.Font.GothamBlack
end
local left = Instance.new("TextButton")
left.Name = "LeftArrow"
left.BackgroundColor3 = Color3.fromRGB(8, 8, 12)
left.BackgroundTransparency = 0.5
left.Text = "<"
left.TextColor3 = COLORS.white
left.TextSize = 12
left.Font = Enum.Font.GothamMedium
left.Size = UDim2.new(0,44,0,25)
left.Position = UDim2.new(0,0,0,22)
left.BorderSizePixel = 0
left.ZIndex = 6
left.Parent = row
corner(left, 7)
stroke(left, COLORS.strokeSoft, 1, 0.45)
animationPackValueLabel = Instance.new("TextLabel")
animationPackValueLabel.Name = "AnimationPackValue"
animationPackValueLabel.BackgroundColor3 = Color3.fromRGB(8,8,12)
animationPackValueLabel.BackgroundTransparency = 0.5
animationPackValueLabel.BorderSizePixel = 0
animationPackValueLabel.Text = selectedAnimationPack
animationPackValueLabel.TextColor3 = COLORS.white
animationPackValueLabel.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
animationPackValueLabel.TextStrokeTransparency = 1
animationPackValueLabel.TextSize = 11
animationPackValueLabel.Font = Enum.Font.GothamMedium
animationPackValueLabel.TextXAlignment = Enum.TextXAlignment.Center
animationPackValueLabel.Size = UDim2.new(1,-96,0,28)
animationPackValueLabel.Position = UDim2.new(0,48,0,22)
animationPackValueLabel.ZIndex = 6
animationPackValueLabel.Parent = row
corner(animationPackValueLabel,7)
stroke(animationPackValueLabel,COLORS.strokeSoft,1,0.45)
local rowAnimationPackValueLabel = animationPackValueLabel
local more = Instance.new("TextButton")
more.Name = "MoreAnimations"
more.BackgroundColor3 = Color3.fromRGB(8, 8, 12)
more.BackgroundTransparency = 0.5
more.Text = "MORE"
more.TextColor3 = COLORS.white
more.TextSize = 9
more.Font = Enum.Font.GothamMedium
more.Size = UDim2.new(0, 52, 0, 28)
more.Position = UDim2.new(0, 116, 0.5, -14)
more.BorderSizePixel = 0
more.ZIndex = 6
more.Parent = row
more.Visible = false
corner(more, 8)
stroke(more, COLORS.strokeSoft, 1, 0.45)
local function getPackThumb(packName)
    if packName == "OFF" then
        local ok, img = pcall(function()
            return Players:GetUserThumbnailAsync(
                LP.UserId,
                Enum.ThumbnailType.AvatarBust,
                Enum.ThumbnailSize.Size150x150
            )
        end)
        if ok then return img end
        return ""
    end
    if packName == "Unwalk" then
        return "rbxassetid://71408678974152"
    end
    local pack = AnimationPacks[packName]
    local idle = pack and pack.idle and pack.idle[1] and pack.idle[1][1]
    local id = idle and tostring(idle):match("(%d+)")
    if id then
        return "rbxthumb://type=Asset&id=" .. id .. "&w=150&h=150"
    end
    return ""
end
local function resolveBundleMappings(bundledItems)
    local mappings = {}
    if type(bundledItems) ~= "table" then return mappings end
    for _, assetIds in pairs(bundledItems) do
        if type(assetIds) == "table" then
            for _, assetId in pairs(assetIds) do
                local success, objects = pcall(function()
                    return game:GetObjects("rbxassetid://" .. tostring(assetId))
                end)
                if success and objects then
                    local function searchTree(parent, parentPath)
                        for _, child in pairs(parent:GetChildren()) do
                            if child:IsA("Animation") then
                                local animationPath = parentPath .. "." .. child.Name
                                local pathParts = animationPath:split(".")
                                table.insert(mappings, {
                                    category = pathParts[#pathParts - 1],
                                    name = pathParts[#pathParts],
                                    animationId = child.AnimationId
                                })
                            elseif #child:GetChildren() > 0 then
                                searchTree(child, parentPath .. "." .. child.Name)
                            end
                        end
                    end
                    for _, obj in pairs(objects) do
                        searchTree(obj, obj.Name)
                        pcall(function() obj:Destroy() end)
                    end
                end
            end
        end
    end
    return mappings
end
applyFullAnimationBundle = function(animationData)
    local char = LP.Character
    local animate = char and char:FindFirstChild("Animate")
    if not char or not animate then return end
    backupAnimations(char)
    if unwalkEnabled then
        disableUnwalk()
        animate = char:FindFirstChild("Animate") or char:WaitForChild("Animate", 2)
        if not animate then return end
    end
    local mappings = resolveBundleMappings(animationData.bundledItems)
    if #mappings == 0 then
        if showActionNotification then
            pcall(function() showActionNotification("ANIMATION DATA NOT FOUND") end)
        end
        return
    end
    stopCurrentAnimations(char)
    for _, m in ipairs(mappings) do
        local cat = tostring(m.category or ""):lower()
        local name = tostring(m.name or "")
        local folder = animate:FindFirstChild(cat)
        if folder then
            local target = folder:FindFirstChild(name)
            if not target then
                if cat == "walk" then target = folder:FindFirstChild("WalkAnim")
                elseif cat == "run" then target = folder:FindFirstChild("RunAnim")
                elseif cat == "jump" then target = folder:FindFirstChild("JumpAnim")
                elseif cat == "fall" then target = folder:FindFirstChild("FallAnim")
                elseif cat == "climb" then target = folder:FindFirstChild("ClimbAnim")
                elseif cat == "swim" then target = folder:FindFirstChild("Swim")
                elseif cat == "swimidle" then target = folder:FindFirstChild("SwimIdle")
                elseif cat == "idle" then
                    target = folder:FindFirstChild(name) or folder:FindFirstChild("Animation1")
                end
            end
            setAnimId(target, m.animationId)
        end
    end
    reloadAnimate(animate)
    _G.AdaptSelectedMoreAnimationBundle = {
        id = animationData.id,
        name = animationData.name,
        bundledItems = animationData.bundledItems
    }
    selectedAnimationPack = "OFF"
    syncAnimationPackIndex()
    if refreshAnimationPackRow then refreshAnimationPackRow() end
    if saveAdaptConfig then do end end
    if showActionNotification then
        pcall(function() showActionNotification("ANIMATION - " .. tostring(animationData.name or animationData.id)) end)
    end
end
local function openAnimationGallery()
    local existing = PlayerGui:FindFirstChild("AdaptAnimationGallery")
    if existing then existing:Destroy() end
    local sg = Instance.new("ScreenGui")
    sg.Name = "AdaptAnimationGallery"
    sg.ResetOnSpawn = false
    sg.IgnoreGuiInset = true
    sg.DisplayOrder = 99999
    sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    safeParentGui(sg)
    local shade = Instance.new("TextButton")
    shade.Text = ""
    shade.AutoButtonColor = false
    shade.BackgroundColor3 = Color3.fromRGB(0,0,0)
    shade.BackgroundTransparency = 0.25
    shade.Size = UDim2.fromScale(1,1)
    shade.ZIndex = 1
    shade.Parent = sg
    local panel = Instance.new("Frame")
    panel.AnchorPoint = Vector2.new(0.5,0.5)
    panel.Position = UDim2.fromScale(0.5,0.5)
    panel.Size = UDim2.new(0, 540, 0, 480)
    panel.BackgroundColor3 = Color3.fromRGB(10,10,15)
    panel.BackgroundTransparency = 0.04
    panel.BorderSizePixel = 0
    panel.ZIndex = 2
    panel.Parent = sg
    corner(panel,16)
    stroke(panel,COLORS.strokeSoft,1.2,0.15)
    pcall(function()
        local selectedColor = (_G.AdaptThemeColors and _G.AdaptThemeColors[_G.AdaptThemeName])
            or Color3.fromRGB(255,255,255)
        panel.BackgroundColor3 = selectedColor:Lerp(Color3.fromRGB(8,8,12), 0.78)
        local exactImage = nil
        local exactColor = selectedColor
        local exactTransparency = 0
        if BgImage and BgImage.Parent and BgImage.Visible and BgImage.Image and BgImage.Image ~= "" then
            exactImage = BgImage.Image
            exactColor = BgImage.ImageColor3
            exactTransparency = BgImage.ImageTransparency
        elseif currentBackground and tonumber(currentBackground) and tonumber(currentBackground) > 0
            and BackgroundIDs and BackgroundIDs[tonumber(currentBackground)] then
            exactImage = "rbxassetid://" .. tostring(BackgroundIDs[tonumber(currentBackground)])
        end
        if exactImage and exactImage ~= "" then
            local image = Instance.new("ImageLabel")
            image.Name = "ThemeBackground"
            image.BackgroundTransparency = 1
            image.Size = UDim2.fromScale(1,1)
            image.Position = UDim2.fromScale(0,0)
            image.Image = exactImage
            image.ImageColor3 = exactColor
            image.ImageTransparency = exactTransparency
            image.ScaleType = Enum.ScaleType.Crop
            image.ZIndex = 2
            image.Parent = panel
            corner(image,16)
            local wash = Instance.new("Frame")
            wash.Name = "BackgroundWash"
            wash.BackgroundColor3 = Color3.fromRGB(0,0,0)
            wash.BackgroundTransparency = 0.52
            wash.BorderSizePixel = 0
            wash.Size = UDim2.fromScale(1,1)
            wash.ZIndex = 2
            wash.Parent = panel
            corner(wash,16)
        end
    end)
    if UserInputService.TouchEnabled then
        panel.Size = UDim2.new(0.95,0,0.80,0)
    end
    do
        local dragObj = nil
        local dragging = false
        local dragStart = nil
        local startPos = nil
        local function updateDrag(input)
            if not dragging or not dragStart or not startPos then return end
            local delta = input.Position - dragStart
            panel.Position = UDim2.new(
                startPos.X.Scale,
                startPos.X.Offset + delta.X,
                startPos.Y.Scale,
                startPos.Y.Offset + delta.Y
            )
        end
        panel.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1
                or input.UserInputType == Enum.UserInputType.Touch then
                dragging = true
                dragObj = input
                dragStart = input.Position
                startPos = panel.Position
                input.Changed:Connect(function()
                    if input.UserInputState == Enum.UserInputState.End then
                        dragging = false
                    end
                end)
            end
        end)
        UserInputService.InputChanged:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseMovement
                or input.UserInputType == Enum.UserInputType.Touch then
                if input.UserInputType == Enum.UserInputType.Touch and input ~= dragObj then return end
                updateDrag(input)
            end
        end)
    end
    local title = Instance.new("TextLabel")
    title.BackgroundTransparency = 1
    title.Text = "ALL ANIMATION BUNDLES"
    title.TextColor3 = COLORS.white
    title.Font = Enum.Font.GothamMedium
    title.TextSize = 14
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Position = UDim2.new(0,16,0,10)
    title.Size = UDim2.new(1,-60,0,28)
    title.ZIndex = 3
    title.Parent = panel
    local sub = Instance.new("TextLabel")
    sub.BackgroundTransparency = 1
    sub.Text = "Online + Offsale animation bundles"
    sub.TextColor3 = Color3.fromRGB(175,175,185)
    sub.Font = Enum.Font.GothamMedium
    sub.TextSize = 11
    sub.TextXAlignment = Enum.TextXAlignment.Left
    sub.Position = UDim2.new(0,16,0,34)
    sub.Size = UDim2.new(1,-60,0,20)
    sub.ZIndex = 3
    sub.Parent = panel
    local close = Instance.new("TextButton")
    close.Text = "X"
    close.Font = Enum.Font.GothamMedium
    close.TextSize = 12
    close.TextColor3 = COLORS.white
    close.BackgroundColor3 = Color3.fromRGB(18,18,24)
    close.BackgroundTransparency = 0.08
    close.Size = UDim2.fromOffset(32,32)
    close.Position = UDim2.new(1,-42,0,8)
    close.BorderSizePixel = 0
    close.ZIndex = 4
    close.Parent = panel
    corner(close,9)
    local searchBox = Instance.new("TextBox")
    searchBox.PlaceholderText = "Search bundle / ID..."
    searchBox.Text = ""
    searchBox.ClearTextOnFocus = false
    searchBox.Font = Enum.Font.GothamMedium
    searchBox.TextSize = 12
    searchBox.TextColor3 = COLORS.white
    searchBox.PlaceholderColor3 = Color3.fromRGB(135,135,145)
    searchBox.BackgroundColor3 = Color3.fromRGB(16,16,22)
    searchBox.BackgroundTransparency = 0.06
    searchBox.BorderSizePixel = 0
    searchBox.Position = UDim2.new(0,14,0,60)
    searchBox.Size = UDim2.new(1,-28,0,32)
    searchBox.ZIndex = 3
    searchBox.Parent = panel
    corner(searchBox,9)
    stroke(searchBox,COLORS.strokeSoft,1,0.5)
    local scroll = Instance.new("ScrollingFrame")
    scroll.BackgroundTransparency = 1
    scroll.BorderSizePixel = 0
    scroll.Position = UDim2.new(0,10,0,102)
    scroll.Size = UDim2.new(1,-20,1,-116)
    scroll.ScrollBarThickness = 4
    scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scroll.CanvasSize = UDim2.new(0,0,0,0)
    scroll.ZIndex = 3
    scroll.Parent = panel
    local grid = Instance.new("UIGridLayout")
    grid.CellSize = UDim2.fromOffset(122,145)
    grid.CellPadding = UDim2.fromOffset(8,8)
    grid.HorizontalAlignment = Enum.HorizontalAlignment.Center
    grid.SortOrder = Enum.SortOrder.LayoutOrder
    grid.Parent = scroll
    local status = Instance.new("TextLabel")
    status.BackgroundTransparency = 1
    status.Text = "Loading..."
    status.TextColor3 = Color3.fromRGB(160,160,170)
    status.Font = Enum.Font.GothamMedium
    status.TextSize = 10
    status.TextXAlignment = Enum.TextXAlignment.Left
    status.Position = UDim2.new(0,16,1,-27)
    status.Size = UDim2.new(1,-32,0,20)
    status.ZIndex = 4
    status.Parent = panel
    local allAnimations = {}
    local function clearCards()
        for _, child in ipairs(scroll:GetChildren()) do
            if child:IsA("GuiButton") then child:Destroy() end
        end
    end
    local function addCard(item, order)
        local card = Instance.new("TextButton")
        card.Text = ""
        card.AutoButtonColor = false
        card.BackgroundColor3 = Color3.fromRGB(16,16,22)
        card.BackgroundTransparency = 0.07
        card.BorderSizePixel = 0
        card.LayoutOrder = order
        card.ZIndex = 4
        card.Parent = scroll
        corner(card,11)
        stroke(card,COLORS.strokeSoft,1,0.55)
        local img = Instance.new("ImageLabel")
        img.BackgroundColor3 = Color3.fromRGB(7,7,11)
        img.BackgroundTransparency = 0.12
        img.BorderSizePixel = 0
        img.Image = "rbxthumb://type=BundleThumbnail&id=" .. tostring(item.id) .. "&w=150&h=150"
        img.ScaleType = Enum.ScaleType.Fit
        img.Position = UDim2.new(0,7,0,7)
        img.Size = UDim2.new(1,-14,0,92)
        img.ZIndex = 5
        img.Parent = card
        corner(img,8)
        local name = Instance.new("TextLabel")
        name.BackgroundTransparency = 1
        name.Text = tostring(item.name or ("Animation " .. tostring(item.id)))
        name.TextColor3 = COLORS.white
        name.Font = Enum.Font.GothamMedium
        name.TextSize = 10
        name.TextWrapped = true
        name.TextYAlignment = Enum.TextYAlignment.Top
        name.Position = UDim2.new(0,6,0,104)
        name.Size = UDim2.new(1,-12,0,32)
        name.ZIndex = 5
        name.Parent = card
        card.MouseButton1Click:Connect(function()
            applyFullAnimationBundle(item)
            if sg and sg.Parent then
                sg:Destroy()
            end
        end)
    end
    local function render()
        clearCards()
        local q = (searchBox.Text or ""):lower()
        local count = 0
        for _, item in ipairs(allAnimations) do
            local match = q == "" or tostring(item.id) == q or tostring(item.name or ""):lower():find(q,1,true)
            if match then
                count += 1
                addCard(item,count)
            end
        end
        status.Text = tostring(count) .. " animation bundles"
    end
    searchBox:GetPropertyChangedSignal("Text"):Connect(function()
        task.defer(render)
    end)
    close.MouseButton1Click:Connect(function() sg:Destroy() end)
    task.spawn(function()
        local seen = {}
        local urls = {
            "https://raw.githubusercontent.com/7yd7/sniper-Emote/refs/heads/test/AnimationSniper.json",
            "https://raw.githubusercontent.com/7yd7/sniper-Emote/refs/heads/test/AnimationSniperoffsale.json"
        }
        for _, url in ipairs(urls) do
            local ok, body = pcall(function() return game:HttpGet(url) end)
            if ok and body and body ~= "" then
                local ok2, data = pcall(function() return HttpService:JSONDecode(body) end)
                if ok2 and data then
                    for _, item in pairs(data.data or {}) do
                        local id = tonumber(item.id)
                        if id and id > 0 and not seen[id] and item.bundledItems then
                            seen[id] = true
                            table.insert(allAnimations, {
                                id = id,
                                name = item.name or ("Animation_" .. tostring(id)),
                                bundledItems = item.bundledItems
                            })
                        end
                    end
                end
            end
        end
        table.sort(allAnimations,function(a,b)
            return tostring(a.name or ""):lower() < tostring(b.name or ""):lower()
        end)
        render()
    end)
end
more.MouseButton1Click:Connect(openAnimationGallery)
local right = Instance.new("TextButton")
right.Name = "RightArrow"
right.BackgroundColor3 = Color3.fromRGB(8, 8, 12)
right.BackgroundTransparency = 0.5
right.Text = ">"
right.TextColor3 = COLORS.white
right.TextSize = 12
right.Font = Enum.Font.GothamMedium
right.Size = UDim2.new(0,44,0,25)
right.Position = UDim2.new(1,-44,0,22)
right.BorderSizePixel = 0
right.ZIndex = 6
right.Parent = row
corner(right, 7)
stroke(right, COLORS.strokeSoft, 1, 0.45)
local function setPackIndex(nextIndex)
if nextIndex < 1 then nextIndex = #AnimationPackList end
if nextIndex > #AnimationPackList then nextIndex = 1 end
AnimationPackIndex = nextIndex
local chosenPack = AnimationPackList[AnimationPackIndex] or "OFF"
_G.AdaptSelectedMoreAnimationBundle = nil
selectedAnimationPack = chosenPack
if rowAnimationPackValueLabel and rowAnimationPackValueLabel.Parent then
    rowAnimationPackValueLabel.Text = chosenPack
end
refreshAnimationPackRow()
applyAnimationPack(chosenPack)
task.defer(function()
    if rowAnimationPackValueLabel and rowAnimationPackValueLabel.Parent then
        rowAnimationPackValueLabel.Text = chosenPack
    end
    if selectedAnimationPack == chosenPack then
        refreshAnimationPackRow()
    end
end)
if saveAdaptConfig then pcall(saveAdaptConfig) end
end
left.MouseButton1Click:Connect(function()
setPackIndex(AnimationPackIndex - 1)
end)
right.MouseButton1Click:Connect(function()
setPackIndex(AnimationPackIndex + 1)
end)
return row
end
function keyName(key)
if not key then return "None" end
local name = tostring(key):gsub("Enum.KeyCode.", "")
name = name:gsub("Button", "BTN ")
name = name:gsub("DPad", "DPad ")
return name
end
function refreshSpeedKeybindButton(keyId)
local btn = speedKeybindButtons[keyId]
if btn then
if listeningForSpeedKey == keyId then
btn.Text = "Press..."
else
btn.Text = keyName(speedKeybinds[keyId])
end
end
end
function refreshAllSpeedKeybinds()
for keyId in pairs(speedKeybindButtons) do
refreshSpeedKeybindButton(keyId)
end
end
function refreshTPDownKeybind()
if tpDownKeybindButton then
tpDownKeybindButton.Text = listeningForTPDownKey and "Press..." or keyName(tpDownKeybind)
end
end
function tpDownKeybindRow(parent, order)
local row = baseRow(parent, "TP Down", order)
local btn = Instance.new("TextButton")
btn.Name = "TPDownKeybindButton"
btn.BackgroundColor3 = Color3.fromRGB(8, 8, 12)
btn.BackgroundTransparency = 0.5
btn.Text = keyName(tpDownKeybind)
btn.TextColor3 = COLORS.white
btn.TextSize = 11
btn.Font = Enum.Font.GothamMedium
btn.Size = UDim2.new(0, 56, 0, 24)
btn.Position = UDim2.new(1, -64, 0.5, -12)
btn.BorderSizePixel = 0
btn.ZIndex = 6
btn.AutoButtonColor = false
btn.Parent = row
corner(btn, 14)
stroke(btn, COLORS.strokeSoft, 1, 0.45)
local clearBtn = Instance.new("TextButton")
clearBtn.Name = "ClearKeybindButton"
clearBtn.BackgroundColor3 = Color3.fromRGB(8, 8, 12)
clearBtn.BackgroundTransparency = 0.5
clearBtn.Text = "×"
clearBtn.TextColor3 = COLORS.white
clearBtn.TextSize = 14
clearBtn.Font = Enum.Font.GothamMedium
clearBtn.Size = UDim2.new(0, 22, 0, 24)
clearBtn.Position = UDim2.new(1, -90, 0.5, -12)
clearBtn.BorderSizePixel = 0
clearBtn.ZIndex = 6
clearBtn.AutoButtonColor = false
clearBtn.Parent = row
corner(clearBtn, 7)
stroke(clearBtn, COLORS.strokeSoft, 1, 0.45)
tpDownKeybindButton = btn
btn.Activated:Connect(function()
listeningForSpeedKey = nil
listeningForTPDownKey = true
keybindListenStartedAt = tick()
refreshAllSpeedKeybinds()
refreshTPDownKeybind()
end)
clearBtn.Activated:Connect(function()
listeningForSpeedKey = nil
listeningForTPDownKey = false
tpDownKeybind = nil
if tpDownKeybindButton then tpDownKeybindButton.Text = "None" end
refreshAllSpeedKeybinds()
refreshTPDownKeybind()
do end
end)
return row, btn
end
function speedKeybindRow(parent, labelText, keyId, order)
local row = baseRow(parent, labelText, order)
local btn = Instance.new("TextButton")
btn.Name = "KeybindButton"
btn.BackgroundColor3 = Color3.fromRGB(8, 8, 12)
btn.BackgroundTransparency = 0.5
btn.Text = keyName(speedKeybinds[keyId])
btn.TextColor3 = COLORS.white
btn.TextSize = 11
btn.Font = Enum.Font.GothamMedium
btn.Size = UDim2.new(0, 56, 0, 24)
btn.Position = UDim2.new(1, -64, 0.5, -12)
btn.BorderSizePixel = 0
btn.ZIndex = 6
btn.AutoButtonColor = false
btn.Parent = row
corner(btn, 14)
stroke(btn, COLORS.strokeSoft, 1, 0.45)
local clearBtn = Instance.new("TextButton")
clearBtn.Name = "ClearKeybindButton"
clearBtn.BackgroundColor3 = Color3.fromRGB(8, 8, 12)
clearBtn.BackgroundTransparency = 0.5
clearBtn.Text = "×"
clearBtn.TextColor3 = COLORS.white
clearBtn.TextSize = 14
clearBtn.Font = Enum.Font.GothamMedium
clearBtn.Size = UDim2.new(0, 22, 0, 24)
clearBtn.Position = UDim2.new(1, -90, 0.5, -12)
clearBtn.BorderSizePixel = 0
clearBtn.ZIndex = 6
clearBtn.AutoButtonColor = false
clearBtn.Parent = row
corner(clearBtn, 7)
stroke(clearBtn, COLORS.strokeSoft, 1, 0.45)
speedKeybindButtons[keyId] = btn
btn.Activated:Connect(function()
listeningForSpeedKey = keyId
listeningForTPDownKey = false
keybindListenStartedAt = tick()
refreshAllSpeedKeybinds()
refreshTPDownKeybind()
end)
clearBtn.Activated:Connect(function()
listeningForSpeedKey = nil
listeningForTPDownKey = false
speedKeybinds[keyId] = nil
if speedKeybindButtons[keyId] then speedKeybindButtons[keyId].Text = "None" end
refreshAllSpeedKeybinds()
refreshTPDownKeybind()
do end
end)
return row, btn
end
local normalModeValueLabel = nil
local laggerModeValueLabel = nil
local aimbotButtonLabel = nil
local aimbotSpeedLabel = nil
local laggerAimbotSpeedLabel = nil
local combatAimbotKeybindLabel = nil
function getAimbotModeDisplay()
if selectedAimbotMode == "Anti Bypass" or selectedAimbotMode == "Bypass" then
return "Anti Bypass"
end
return "Normal"
end
function refreshAimbotButtonLabel()
if aimbotButtonLabel then
aimbotButtonLabel.Text = getAimbotModeDisplay() .. " Aimbot"
end
end
function refreshAimbotModeLabels()
local modeName = getAimbotModeDisplay()
if aimbotSpeedLabel then
aimbotSpeedLabel.Text = modeName .. " Aimbot Speed"
end
if laggerAimbotSpeedLabel then
laggerAimbotSpeedLabel.Text = modeName .. " Lagger Aimbot Speed"
end
if combatAimbotKeybindLabel then
combatAimbotKeybindLabel.Text = modeName .. " Aimbot"
end
refreshAimbotButtonLabel()
end
refreshSpeedModeRows = function()
if normalModeValueLabel then
normalModeValueLabel.Text = (currentSpeedMode == "Carry") and "Carry" or "Normal"
end
if laggerModeValueLabel then
laggerModeValueLabel.Text = (currentSpeedMode == "Lagger Carry") and "Lagger Carry" or "Lagger"
end
end
function modeDisplayRow(parent, order, side)
local row = baseRow(parent, "Mode", order)
row.Size = UDim2.new(1, -4, 0, 34)
row.BackgroundTransparency = 0.3
local label = row:FindFirstChild("Label")
if label then
label.Text = "Mode"
label.TextSize = 11
label.Size = UDim2.new(1, -132, 1, 0)
label.Position = UDim2.new(0, 12, 0, 0)
label.TextColor3 = Color3.fromRGB(245, 245, 255)
end
local value = Instance.new("TextLabel")
value.Name = "ModeValue"
value.BackgroundTransparency = 1
value.Text = side == "Normal" and "Normal" or "Lagger"
value.TextColor3 = Color3.fromRGB(255, 255, 255)
value.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
value.TextStrokeTransparency = 1
value.TextSize = 12
value.Font = Enum.Font.GothamMedium
value.TextXAlignment = Enum.TextXAlignment.Right
value.Position = UDim2.new(1, -150, 0, 0)
value.Size = UDim2.new(0, 138, 1, 0)
value.ZIndex = 6
value.Parent = row
local click = Instance.new("TextButton")
click.Name = "ModeClick"
click.BackgroundTransparency = 1
click.Text = ""
click.Size = UDim2.new(1, 0, 1, 0)
click.Position = UDim2.new(0, 0, 0, 0)
click.AutoButtonColor = false
click.ZIndex = 8
click.Parent = row
if side == "Normal" then
normalModeValueLabel = value
click.MouseButton1Click:Connect(function()
setSpeedMode(currentSpeedMode == "Normal" and "Carry" or "Normal")
end)
else
laggerModeValueLabel = value
click.MouseButton1Click:Connect(function()
setSpeedMode(currentSpeedMode == "Lagger" and "Lagger Carry" or "Lagger")
end)
end
refreshSpeedModeRows()
return row, value
end
function aimbotModeButtonRow(parent, order)
local row, setVisual = toggleRow(parent, tostring(selectedAimbotMode) .. " Aimbot", false, order)
aimbotButtonLabel = row and row:FindFirstChild("Label")
_G.AdaptAimbotSetVisual = setVisual
refreshAimbotButtonLabel()
if _G.AdaptRefreshAimbotVisual then _G.AdaptRefreshAimbotVisual() end
local toggleBtn = row and row:FindFirstChild("ToggleButton")
if toggleBtn then
toggleBtn.Size = UDim2.new(0, 54, 1, 0)
toggleBtn.Position = UDim2.new(1, -54, 0, 0)
toggleBtn.Activated:Connect(function()
if _G.AdaptToggleSelectedAimbot then
_G.AdaptToggleSelectedAimbot()
end
end)
end
local arrow = Instance.new("TextButton")
arrow.Name = "ArrowButton"
arrow.BackgroundColor3 = Color3.fromRGB(8, 8, 12)
arrow.BackgroundTransparency = 0.5
arrow.BorderSizePixel = 0
arrow.Text = "▼"
arrow.TextColor3 = COLORS.white
arrow.TextSize = 18
arrow.Font = Enum.Font.GothamBlack
arrow.AutoButtonColor = false
arrow.Size = UDim2.new(0, 38, 0, 26)
arrow.Position = UDim2.new(1, -100, 0.5, -13)
arrow.ZIndex = 20
arrow.Parent = row
corner(arrow, 7)
stroke(arrow, COLORS.strokeSoft, 1.2, 0.25)
return row, setVisual, arrow
end
_G.AdaptAimbotSelectorRow = function(parent, order)
local holder = Instance.new("Frame")
holder.Name = "Aimbot Mode"
holder.BackgroundColor3 = COLORS.row
holder.BackgroundTransparency = 0.28
holder.Size = UDim2.new(1, -4, 0, 42)
holder.BorderSizePixel = 0
holder.LayoutOrder = order
holder.ZIndex = 4
holder.ClipsDescendants = true
holder.Parent = parent
corner(holder, 9)
stroke(holder, COLORS.strokeSoft, 1.15, 0.38)
local slide = Instance.new("Frame")
slide.Name = "SelectedSlide"
slide.BackgroundColor3 = Color3.fromRGB(58, 58, 64)
slide.BackgroundTransparency = 0.08
slide.Size = UDim2.new(0.5, -3, 1, -8)
slide.Position = UDim2.new(0, 4, 0, 4)
slide.BorderSizePixel = 0
slide.ZIndex = 5
slide.Parent = holder
corner(slide, 9)
local slideStroke = Instance.new("UIStroke")
slideStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
slideStroke.Color = Color3.fromRGB(235, 235, 245)
slideStroke.Thickness = 1
slideStroke.Transparency = 0.08
slideStroke.Parent = slide
local slideGradient = Instance.new("UIGradient")
slideGradient.Color = ColorSequence.new({
ColorSequenceKeypoint.new(0, Color3.fromRGB(24, 24, 28)),
ColorSequenceKeypoint.new(0.5, Color3.fromRGB(46, 46, 52)),
ColorSequenceKeypoint.new(1, Color3.fromRGB(18, 18, 22)),
})
slideGradient.Transparency = NumberSequence.new({
NumberSequenceKeypoint.new(0, 0.08),
NumberSequenceKeypoint.new(0.5, 0.02),
NumberSequenceKeypoint.new(1, 0.08),
})
slideGradient.Parent = slide
local normalText = Instance.new("TextLabel")
normalText.Name = "NormalText"
normalText.BackgroundTransparency = 1
normalText.Text = "NORMAL"
normalText.TextColor3 = COLORS.white
normalText.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
normalText.TextStrokeTransparency = 1
normalText.TextSize = 11
normalText.Font = Enum.Font.GothamMedium
normalText.TextXAlignment = Enum.TextXAlignment.Center
normalText.Size = UDim2.new(0.5, 0, 1, 0)
normalText.Position = UDim2.new(0, 0, 0, 0)
normalText.ZIndex = 8
normalText.Parent = holder
local bypassText = Instance.new("TextLabel")
bypassText.Name = "BypassText"
bypassText.BackgroundTransparency = 1
bypassText.Text = "BYPASS"
bypassText.TextColor3 = COLORS.white
bypassText.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
bypassText.TextStrokeTransparency = 1
bypassText.TextSize = 10
bypassText.Font = Enum.Font.GothamMedium
bypassText.TextXAlignment = Enum.TextXAlignment.Center
bypassText.Size = UDim2.new(0.5, 0, 1, 0)
bypassText.Position = UDim2.new(0.5, 0, 0, 0)
bypassText.ZIndex = 8
bypassText.Parent = holder
local normalClick = Instance.new("TextButton")
normalClick.Name = "NormalClick"
normalClick.BackgroundTransparency = 1
normalClick.Text = ""
normalClick.AutoButtonColor = false
normalClick.Size = UDim2.new(0.5, 0, 1, 0)
normalClick.Position = UDim2.new(0, 0, 0, 0)
normalClick.ZIndex = 10
normalClick.Parent = holder
local bypassClick = Instance.new("TextButton")
bypassClick.Name = "BypassClick"
bypassClick.BackgroundTransparency = 1
bypassClick.Text = ""
bypassClick.AutoButtonColor = false
bypassClick.Size = UDim2.new(0.5, 0, 1, 0)
bypassClick.Position = UDim2.new(0.5, 0, 0, 0)
bypassClick.ZIndex = 10
bypassClick.Parent = holder
local function setMode(mode)
if mode == "Bypass" then
mode = "Anti Bypass"
elseif mode ~= "Anti Bypass" then
mode = "Normal"
end
selectedAimbotMode = mode
refreshAimbotModeLabels()
if _G.AdaptRefreshAimbotSpeedBoxes then _G.AdaptRefreshAimbotSpeedBoxes() end
if _G.AdaptRefreshAimbotVisual then _G.AdaptRefreshAimbotVisual() end
do end
local onBypass = selectedAimbotMode == "Anti Bypass"
tween(slide, {
Position = onBypass and UDim2.new(0.5, -1, 0, 4) or UDim2.new(0, 4, 0, 4)
}, 0.18)
tween(normalText, {
TextTransparency = onBypass and 0.18 or 0,
TextStrokeTransparency = onBypass and 0.38 or 0.2
}, 0.14)
tween(bypassText, {
TextTransparency = onBypass and 0 or 0.18,
TextStrokeTransparency = onBypass and 0.2 or 0.38
}, 0.14)
end
normalClick.MouseButton1Click:Connect(function()
setMode("Normal")
end)
bypassClick.MouseButton1Click:Connect(function()
setMode("Anti Bypass")
end)
setMode(selectedAimbotMode)
return holder, setMode
end
function autoStealSelectorRow(parent, order)
local holder = Instance.new("Frame")
holder.Name = "Auto Steal Mode"
holder.BackgroundColor3 = COLORS.row
holder.BackgroundTransparency = 0.28
holder.Size = UDim2.new(1, -4, 0, 42)
holder.BorderSizePixel = 0
holder.LayoutOrder = order
holder.ZIndex = 4
holder.ClipsDescendants = true
holder.Parent = parent
corner(holder, 9)
stroke(holder, COLORS.strokeSoft, 1.15, 0.38)
local slide = Instance.new("Frame")
slide.Name = "SelectedSlide"
slide.BackgroundColor3 = Color3.fromRGB(58, 58, 64)
slide.BackgroundTransparency = 0.08
slide.Size = UDim2.new(0.5, -3, 1, -8)
slide.Position = UDim2.new(0, 4, 0, 4)
slide.BorderSizePixel = 0
slide.ZIndex = 5
slide.Parent = holder
corner(slide, 9)
local slideStroke = Instance.new("UIStroke")
slideStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
slideStroke.Color = Color3.fromRGB(235, 235, 245)
slideStroke.Thickness = 1
slideStroke.Transparency = 0.08
slideStroke.Parent = slide
local slideGradient = Instance.new("UIGradient")
slideGradient.Color = ColorSequence.new({
ColorSequenceKeypoint.new(0, Color3.fromRGB(24, 24, 28)),
ColorSequenceKeypoint.new(0.5, Color3.fromRGB(46, 46, 52)),
ColorSequenceKeypoint.new(1, Color3.fromRGB(18, 18, 22)),
})
slideGradient.Transparency = NumberSequence.new({
NumberSequenceKeypoint.new(0, 0.08),
NumberSequenceKeypoint.new(0.5, 0.02),
NumberSequenceKeypoint.new(1, 0.08),
})
slideGradient.Parent = slide
local normalText = Instance.new("TextLabel")
normalText.Name = "NormalText"
normalText.BackgroundTransparency = 1
normalText.Text = "AUTO STEAL V3"
normalText.TextColor3 = COLORS.white
normalText.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
normalText.TextStrokeTransparency = 1
normalText.TextSize = 11
normalText.Font = Enum.Font.GothamMedium
normalText.TextXAlignment = Enum.TextXAlignment.Center
normalText.Size = UDim2.new(0.5, 0, 1, 0)
normalText.Position = UDim2.new(0, 0, 0, 0)
normalText.ZIndex = 8
normalText.Parent = holder
local semiText = Instance.new("TextLabel")
semiText.Name = "SemiText"
semiText.BackgroundTransparency = 1
semiText.Text = "SEMI"
semiText.TextColor3 = COLORS.white
semiText.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
semiText.TextStrokeTransparency = 1
semiText.TextSize = 11
semiText.Font = Enum.Font.GothamMedium
semiText.TextXAlignment = Enum.TextXAlignment.Center
semiText.Size = UDim2.new(0.5, 0, 1, 0)
semiText.Position = UDim2.new(0.5, 0, 0, 0)
semiText.ZIndex = 8
semiText.Parent = holder
local normalClick = Instance.new("TextButton")
normalClick.Name = "NormalClick"
normalClick.BackgroundTransparency = 1
normalClick.Text = ""
normalClick.AutoButtonColor = false
normalClick.Size = UDim2.new(0.5, 0, 1, 0)
normalClick.Position = UDim2.new(0, 0, 0, 0)
normalClick.ZIndex = 10
normalClick.Parent = holder
local semiClick = Instance.new("TextButton")
semiClick.Name = "SemiClick"
semiClick.BackgroundTransparency = 1
semiClick.Text = ""
semiClick.AutoButtonColor = false
semiClick.Size = UDim2.new(0.5, 0, 1, 0)
semiClick.Position = UDim2.new(0.5, 0, 0, 0)
semiClick.ZIndex = 10
semiClick.Parent = holder
local function setMode(mode)
if mode ~= "Semi" then
mode = "Auto Steal V3"
end
_G.AdaptStealRadii = _G.AdaptStealRadii or {Normal = 62, Semi = 9}
_G.AdaptStealRadii[selectedStealMode] = tonumber(autoStealRadius) or _G.AdaptStealRadii[selectedStealMode]
selectedStealMode = mode
autoStealRadius = _G.AdaptStealRadii[selectedStealMode] or ((selectedStealMode == "Semi") and 9 or 63)
if autoStealRadiusBox then
autoStealRadiusBox.Text = tostring(autoStealRadius)
end
do end
if _G.AdaptNormalAutoStealSetRadius then _G.AdaptNormalAutoStealSetRadius(_G.AdaptStealRadii.Normal or 62) end
if _G.AdaptSemiAutoStealSetRadius then _G.AdaptSemiAutoStealSetRadius(_G.AdaptStealRadii.Semi or 9) end
if _G.AdaptAutoStealSync then _G.AdaptAutoStealSync() end
local onSemi = selectedStealMode == "Semi"
tween(slide, {
Position = onSemi and UDim2.new(0.5, -1, 0, 4) or UDim2.new(0, 4, 0, 4)
}, 0.18)
tween(normalText, {
TextTransparency = onSemi and 0.18 or 0,
TextStrokeTransparency = onSemi and 0.38 or 0.2
}, 0.14)
tween(semiText, {
TextTransparency = onSemi and 0 or 0.18,
TextStrokeTransparency = onSemi and 0.2 or 0.38
}, 0.14)
end
normalClick.MouseButton1Click:Connect(function()
setMode("Auto Steal V3")
end)
semiClick.MouseButton1Click:Connect(function()
setMode("Semi")
end)
setMode(selectedStealMode)
return holder, setMode
end
function infiniteJumpSelectorRow(parent, order)
local holder = Instance.new("Frame")
holder.Name = "Infinite Jump Mode"
holder.BackgroundColor3 = COLORS.row
holder.BackgroundTransparency = 0.28
holder.Size = UDim2.new(1, -4, 0, 42)
holder.BorderSizePixel = 0
holder.LayoutOrder = order
holder.ZIndex = 4
holder.ClipsDescendants = true
holder.Parent = parent
corner(holder, 9)
stroke(holder, COLORS.strokeSoft, 1.15, 0.38)
local slide = Instance.new("Frame")
slide.Name = "SelectedSlide"
slide.BackgroundColor3 = Color3.fromRGB(58, 58, 64)
slide.BackgroundTransparency = 0.08
slide.Size = UDim2.new(0.5, -3, 1, -8)
slide.Position = UDim2.new(0, 4, 0, 4)
slide.BorderSizePixel = 0
slide.ZIndex = 5
slide.Parent = holder
corner(slide, 9)
local slideStroke = Instance.new("UIStroke")
slideStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
slideStroke.Color = Color3.fromRGB(235, 235, 245)
slideStroke.Thickness = 1
slideStroke.Transparency = 0.08
slideStroke.Parent = slide
local slideGradient = Instance.new("UIGradient")
slideGradient.Color = ColorSequence.new({
ColorSequenceKeypoint.new(0, Color3.fromRGB(24, 24, 28)),
ColorSequenceKeypoint.new(0.5, Color3.fromRGB(46, 46, 52)),
ColorSequenceKeypoint.new(1, Color3.fromRGB(18, 18, 22)),
})
slideGradient.Transparency = NumberSequence.new({
NumberSequenceKeypoint.new(0, 0.08),
NumberSequenceKeypoint.new(0.5, 0.02),
NumberSequenceKeypoint.new(1, 0.08),
})
slideGradient.Parent = slide
local tapText = Instance.new("TextLabel")
tapText.Name = "TapText"
tapText.BackgroundTransparency = 1
tapText.Text = "TAP"
tapText.TextColor3 = COLORS.white
tapText.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
tapText.TextStrokeTransparency = 1
tapText.TextSize = 11
tapText.Font = Enum.Font.GothamMedium
tapText.TextXAlignment = Enum.TextXAlignment.Center
tapText.Size = UDim2.new(0.5, 0, 1, 0)
tapText.Position = UDim2.new(0, 0, 0, 0)
tapText.ZIndex = 8
tapText.Parent = holder
local holdText = Instance.new("TextLabel")
holdText.Name = "HoldText"
holdText.BackgroundTransparency = 1
holdText.Text = "HOLD"
holdText.TextColor3 = COLORS.white
holdText.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
holdText.TextStrokeTransparency = 1
holdText.TextSize = 11
holdText.Font = Enum.Font.GothamMedium
holdText.TextXAlignment = Enum.TextXAlignment.Center
holdText.Size = UDim2.new(0.5, 0, 1, 0)
holdText.Position = UDim2.new(0.5, 0, 0, 0)
holdText.ZIndex = 8
holdText.Parent = holder
local tapClick = Instance.new("TextButton")
tapClick.Name = "TapClick"
tapClick.BackgroundTransparency = 1
tapClick.Text = ""
tapClick.AutoButtonColor = false
tapClick.Size = UDim2.new(0.5, 0, 1, 0)
tapClick.Position = UDim2.new(0, 0, 0, 0)
tapClick.ZIndex = 10
tapClick.Parent = holder
local holdClick = Instance.new("TextButton")
holdClick.Name = "HoldClick"
holdClick.BackgroundTransparency = 1
holdClick.Text = ""
holdClick.AutoButtonColor = false
holdClick.Size = UDim2.new(0.5, 0, 1, 0)
holdClick.Position = UDim2.new(0.5, 0, 0, 0)
holdClick.ZIndex = 10
holdClick.Parent = holder
local function setMode(mode)
if mode ~= "Hold" then
mode = "Tap"
end
_G.AdaptInfJumpMode = mode
if _G.AdaptStopNormalInfJumpHoldState then
_G.AdaptStopNormalInfJumpHoldState()
end
do end
local onHold = _G.AdaptInfJumpMode == "Hold"
tween(slide, {
Position = onHold and UDim2.new(0.5, -1, 0, 4) or UDim2.new(0, 4, 0, 4)
}, 0.18)
tween(tapText, {
TextTransparency = onHold and 0.18 or 0,
TextStrokeTransparency = onHold and 0.38 or 0.2
}, 0.14)
tween(holdText, {
TextTransparency = onHold and 0 or 0.18,
TextStrokeTransparency = onHold and 0.2 or 0.38
}, 0.14)
end
tapClick.MouseButton1Click:Connect(function()
setMode("Tap")
end)
holdClick.MouseButton1Click:Connect(function()
setMode("Hold")
end)
setMode(_G.AdaptInfJumpMode)
return holder, setMode
end
function antiRagdollSelectorRow(parent, order)
local holder = Instance.new("Frame")
holder.Name = "Anti Ragdoll Mode"
holder.BackgroundColor3 = COLORS.row
holder.BackgroundTransparency = 0.28
holder.Size = UDim2.new(1, -4, 0, 42)
holder.BorderSizePixel = 0
holder.LayoutOrder = order
holder.ZIndex = 4
holder.ClipsDescendants = true
holder.Parent = parent
corner(holder, 9)
stroke(holder, COLORS.strokeSoft, 1.15, 0.38)
local slide = Instance.new("Frame")
slide.Name = "SelectedSlide"
slide.BackgroundColor3 = Color3.fromRGB(58,58,64)
slide.BackgroundTransparency = 0.08
slide.Size = UDim2.new(0.5, -3, 1, -8)
slide.Position = UDim2.new(0, 4, 0, 4)
slide.BorderSizePixel = 0
slide.ZIndex = 5
slide.Parent = holder
corner(slide, 9)
local slideStroke = Instance.new("UIStroke")
slideStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
slideStroke.Color = Color3.fromRGB(235,235,245)
slideStroke.Thickness = 1
slideStroke.Transparency = 0.08
slideStroke.Parent = slide
local slideGradient = Instance.new("UIGradient")
slideGradient.Color = ColorSequence.new({
ColorSequenceKeypoint.new(0, Color3.fromRGB(24,24,28)),
ColorSequenceKeypoint.new(0.5, Color3.fromRGB(46,46,52)),
ColorSequenceKeypoint.new(1, Color3.fromRGB(18,18,22)),
})
slideGradient.Parent = slide
local v1Text = Instance.new("TextLabel")
v1Text.BackgroundTransparency = 1
v1Text.Text = "ANTI RAGDOLL V1"
v1Text.TextColor3 = COLORS.white
v1Text.TextSize = 9
v1Text.Font = Enum.Font.GothamMedium
v1Text.Size = UDim2.new(0.5, 0, 1, 0)
v1Text.ZIndex = 8
v1Text.Parent = holder
local v2Text = Instance.new("TextLabel")
v2Text.BackgroundTransparency = 1
v2Text.Text = "ANTI RAGDOLL V2"
v2Text.TextColor3 = COLORS.white
v2Text.TextSize = 9
v2Text.Font = Enum.Font.GothamMedium
v2Text.Size = UDim2.new(0.5, 0, 1, 0)
v2Text.Position = UDim2.new(0.5, 0, 0, 0)
v2Text.ZIndex = 8
v2Text.Parent = holder
local v1Click = Instance.new("TextButton")
v1Click.BackgroundTransparency = 1
v1Click.Text = ""
v1Click.AutoButtonColor = false
v1Click.Size = UDim2.new(0.5, 0, 1, 0)
v1Click.ZIndex = 10
v1Click.Parent = holder
local v2Click = Instance.new("TextButton")
v2Click.BackgroundTransparency = 1
v2Click.Text = ""
v2Click.AutoButtonColor = false
v2Click.Size = UDim2.new(0.5, 0, 1, 0)
v2Click.Position = UDim2.new(0.5, 0, 0, 0)
v2Click.ZIndex = 10
v2Click.Parent = holder
local function setMode(mode)
_G.AdaptAntiRagdollMode = (mode == "V2") and "V2" or "V1"
local onV2 = _G.AdaptAntiRagdollMode == "V2"
tween(slide, {
Position = onV2 and UDim2.new(0.5, -1, 0, 4) or UDim2.new(0, 4, 0, 4)
}, 0.18)
tween(v1Text, {
TextTransparency = onV2 and 0.18 or 0,
TextStrokeTransparency = onV2 and 0.38 or 0.2
}, 0.14)
tween(v2Text, {
TextTransparency = onV2 and 0 or 0.18,
TextStrokeTransparency = onV2 and 0.2 or 0.38
}, 0.14)
if antiRagdollEnabled then
setAntiRagdoll(true)
end
do end
end
v1Click.MouseButton1Click:Connect(function()
setMode("V1")
end)
v2Click.MouseButton1Click:Connect(function()
setMode("V2")
end)
setMode(_G.AdaptAntiRagdollMode)
return holder, setMode
end
function dropModeSelectorRow(parent, order)
local holder = Instance.new("Frame")
holder.Name = "Drop Mode"
holder.BackgroundColor3 = COLORS.row
holder.BackgroundTransparency = 0.28
holder.Size = UDim2.new(1, -4, 0, 42)
holder.BorderSizePixel = 0
holder.LayoutOrder = order
holder.ZIndex = 4
holder.ClipsDescendants = true
holder.Parent = parent
corner(holder, 9)
stroke(holder, COLORS.strokeSoft, 1.15, 0.38)
local slide = Instance.new("Frame")
slide.Name = "SelectedSlide"
slide.BackgroundColor3 = Color3.fromRGB(58,58,64)
slide.BackgroundTransparency = 0.08
slide.Size = UDim2.new(0.5, -3, 1, -8)
slide.Position = UDim2.new(0, 4, 0, 4)
slide.BorderSizePixel = 0
slide.ZIndex = 5
slide.Parent = holder
corner(slide, 9)
local st = Instance.new("UIStroke")
st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
st.Color = Color3.fromRGB(235,235,245)
st.Thickness = 1
st.Transparency = 0.08
st.Parent = slide
local standText = Instance.new("TextLabel")
standText.BackgroundTransparency = 1
standText.Text = "STAND DROP"
standText.TextColor3 = COLORS.white
standText.TextSize = 10
standText.Font = Enum.Font.GothamMedium
standText.Size = UDim2.new(0.5,0,1,0)
standText.ZIndex = 8
standText.Parent = holder
local jumpText = Instance.new("TextLabel")
jumpText.BackgroundTransparency = 1
jumpText.Text = "JUMP DROP"
jumpText.TextColor3 = COLORS.white
jumpText.TextSize = 10
jumpText.Font = Enum.Font.GothamMedium
jumpText.Size = UDim2.new(0.5,0,1,0)
jumpText.Position = UDim2.new(0.5,0,0,0)
jumpText.ZIndex = 8
jumpText.Parent = holder
local standClick = Instance.new("TextButton")
standClick.BackgroundTransparency = 1
standClick.Text = ""
standClick.AutoButtonColor = false
standClick.Size = UDim2.new(0.5,0,1,0)
standClick.ZIndex = 10
standClick.Parent = holder
local jumpClick = Instance.new("TextButton")
jumpClick.BackgroundTransparency = 1
jumpClick.Text = ""
jumpClick.AutoButtonColor = false
jumpClick.Size = UDim2.new(0.5,0,1,0)
jumpClick.Position = UDim2.new(0.5,0,0,0)
jumpClick.ZIndex = 10
jumpClick.Parent = holder
local function setMode(mode)
_G.AdaptDropMode = (mode == "Jump Drop") and "Jump Drop" or "Stand Drop"
local jump = _G.AdaptDropMode == "Jump Drop"
tween(slide, {
Position = jump and UDim2.new(0.5,-1,0,4) or UDim2.new(0,4,0,4)
}, 0.18)
tween(standText, {TextTransparency = jump and 0.18 or 0}, 0.14)
tween(jumpText, {TextTransparency = jump and 0 or 0.18}, 0.14)
do end
end
standClick.MouseButton1Click:Connect(function() setMode("Stand Drop") end)
jumpClick.MouseButton1Click:Connect(function() setMode("Jump Drop") end)
setMode(_G.AdaptDropMode)
return holder, setMode
end
task.wait()
Movement = pages.MOVEMENT
section(Movement, "AUTO SPEED", -2)
_, setAutoCarrySpeedVisual = toggleRow(Movement, "Auto Carry Speed", autoCarrySpeedEnabled, -1)
do
local row = Movement:FindFirstChild("Auto Carry Speed")
_aceBtn = row and row:FindFirstChild("ToggleButton")
if _aceBtn then
_aceBtn.Activated:Connect(function()
autoCarrySpeedEnabled = not autoCarrySpeedEnabled
if autoCarrySpeedEnabled ~= true and _G.AutoCarrySpeed and _G.AutoCarrySpeed.Disable then
_G.AutoCarrySpeed.Disable()
end
if setAutoCarrySpeedVisual then setAutoCarrySpeedVisual(autoCarrySpeedEnabled == true) end
do end
end)
end
end
section(Movement, "NORMAL SPEED", 1)
_, normalSpeedBox = textboxRow(Movement, "Normal Speed", tostring(NS), 2)
normalSpeedBox.FocusLost:Connect(function()
local v = tonumber(normalSpeedBox.Text)
if v and v > 0 and v <= 250 then
NS = v
end
normalSpeedBox.Text = tostring(NS)
end)
_, carrySpeedBox = textboxRow(Movement, "Carry Speed", tostring(CS), 3)
carrySpeedBox.FocusLost:Connect(function()
local v = tonumber(carrySpeedBox.Text)
if v and v > 0 and v <= 250 then
CS = v
end
carrySpeedBox.Text = tostring(CS)
end)
modeDisplayRow(Movement, 4, "Normal")
section(Movement, "LAGGER SPEED", 5)
_, laggerSpeedBox = textboxRow(Movement, "Lagger Speed", tostring(LAGGER_SPEED), 6)
laggerSpeedBox.FocusLost:Connect(function()
local v = tonumber(laggerSpeedBox.Text)
if v and v > 0 and v <= 250 then
LAGGER_SPEED = v
end
laggerSpeedBox.Text = tostring(LAGGER_SPEED)
end)
_, laggerCarrySpeedBox = textboxRow(Movement, "Lagger Carry Speed", tostring(LAGGER_CARRY_SPEED), 7)
laggerCarrySpeedBox.FocusLost:Connect(function()
local v = tonumber(laggerCarrySpeedBox.Text)
if v and v > 0 and v <= 250 then
LAGGER_CARRY_SPEED = v
end
laggerCarrySpeedBox.Text = tostring(LAGGER_CARRY_SPEED)
end)
modeDisplayRow(Movement, 8, "Lagger")
section(Movement, "TELEPORT", 9)
autoTPRow = nil
autoTPRow, setAutoTPVisual = toggleRow(Movement, "Auto TP Down", autoTPEnabled, 10)
do
local autoTPButton = autoTPRow and autoTPRow:FindFirstChild("ToggleButton")
if autoTPButton then
autoTPButton.MouseButton1Click:Connect(function()
if autoTPClickDebounce then return end
autoTPClickDebounce = true
local nextState = not autoTPEnabled
toggleAutoTP(nextState)
task.delay(0.15, function()
autoTPClickDebounce = false
if setAutoTPVisual then setAutoTPVisual(autoTPEnabled) end
end)
end)
end
if autoTPEnabled then
startAutoTP()
else
stopAutoTP()
end
end
_, autoTPHeightBox = textboxRow(Movement, "Auto TP Height", tostring(autoTPHeight), 11)
autoTPHeightBox.FocusLost:Connect(function()
local v = tonumber(autoTPHeightBox.Text)
if v and v >= -500 and v <= 500 then
autoTPHeight = v
end
autoTPHeightBox.Text = tostring(autoTPHeight)
do end
end)
section(Movement, "JUMP", 15)
_, setInfJumpVisual = toggleRow(Movement, "Infinite Jump", infJumpEnabled, 16)
_G.AdaptInfJumpMainRow = Movement:FindFirstChild("Infinite Jump")
_G.AdaptInfJumpToggleBtn = _G.AdaptInfJumpMainRow and _G.AdaptInfJumpMainRow:FindFirstChild("ToggleButton")
if _G.AdaptInfJumpToggleBtn then
_G.AdaptInfJumpToggleBtn.Size = UDim2.new(0, 54, 1, 0)
_G.AdaptInfJumpToggleBtn.Position = UDim2.new(1, -54, 0, 0)
end
_G.AdaptInfJumpArrow = Instance.new("TextButton")
_G.AdaptInfJumpArrow.Name = "ArrowButton"
_G.AdaptInfJumpArrow.BackgroundColor3 = Color3.fromRGB(8, 8, 12)
_G.AdaptInfJumpArrow.BackgroundTransparency = 0.5
_G.AdaptInfJumpArrow.BorderSizePixel = 0
_G.AdaptInfJumpArrow.Text = "▼"
_G.AdaptInfJumpArrow.TextColor3 = COLORS.white
_G.AdaptInfJumpArrow.TextSize = 18
_G.AdaptInfJumpArrow.Font = Enum.Font.GothamBlack
_G.AdaptInfJumpArrow.AutoButtonColor = false
_G.AdaptInfJumpArrow.Size = UDim2.new(0, 38, 0, 26)
_G.AdaptInfJumpArrow.Position = UDim2.new(1, -100, 0.5, -13)
_G.AdaptInfJumpArrow.ZIndex = 20
_G.AdaptInfJumpArrow.Parent = _G.AdaptInfJumpMainRow
corner(_G.AdaptInfJumpArrow, 7)
stroke(_G.AdaptInfJumpArrow, COLORS.strokeSoft, 1.2, 0.25)
_G.AdaptInfJumpSelector = infiniteJumpSelectorRow(Movement, 16.1)
_G.AdaptInfJumpSelector.Visible = false
_G.AdaptInfJumpSelector.Size = UDim2.new(1, -4, 0, 0)
_G.AdaptInfJumpExpanded = false
_G.AdaptInfJumpArrow.MouseButton1Click:Connect(function()
_G.AdaptInfJumpExpanded = not _G.AdaptInfJumpExpanded
if _G.AdaptInfJumpExpanded then
_G.AdaptInfJumpSelector.Visible = true
tween(_G.AdaptInfJumpSelector, {Size = UDim2.new(1, -4, 0, 42)}, 0.2)
tween(_G.AdaptInfJumpArrow, {Rotation = 180}, 0.15)
else
tween(_G.AdaptInfJumpArrow, {Rotation = 0}, 0.15)
tween(_G.AdaptInfJumpSelector, {Size = UDim2.new(1, -4, 0, 0)}, 0.2)
task.delay(0.2, function()
if not _G.AdaptInfJumpExpanded then
_G.AdaptInfJumpSelector.Visible = false
end
end)
end
end)
do
local row = Movement:FindFirstChild("Infinite Jump")
_aceBtn = row and row:FindFirstChild("ToggleButton")
if _aceBtn then
_aceBtn.Activated:Connect(function()
setInfJumpInternal(not infJumpEnabled)
if setInfJumpVisual then setInfJumpVisual(infJumpEnabled == true) end
do end
end)
end
end
_, setAntiRagdollVisual = toggleRow(Movement, "Anti Ragdoll", antiRagdollEnabled, 17)
do
    local row = Movement:FindFirstChild("Anti Ragdoll")
    local btn = row and row:FindFirstChild("ToggleButton")
    if btn then
        btn.Activated:Connect(function()
            setAntiRagdoll(not antiRagdollEnabled)
            if setAntiRagdollVisual then
                setAntiRagdollVisual(antiRagdollEnabled == true)
            end
        end)
    end
end
task.wait()
local APEX_LAGGER_BYPASS_SOURCE = [=[
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local NetworkClient = game:GetService("NetworkClient")

local LP = Players.LocalPlayer
local PlayerGui = LP:WaitForChild("PlayerGui")

local C_BORDER       = Color3.fromRGB(180, 180, 180)
local C_PANEL        = Color3.fromRGB(15, 15, 15)
local C_TEXT_TITLE   = Color3.fromRGB(255, 255, 255)
local C_TEXT_SUB     = Color3.fromRGB(200, 200, 200)
local C_INACTIVE     = Color3.fromRGB(255, 80, 100)
local C_ACTIVE       = Color3.fromRGB(100, 255, 120)
local C_TOGGLE_ON    = Color3.fromRGB(200, 200, 200)
local C_TOGGLE_OFF   = Color3.fromRGB(40, 40, 40)

local C_BG_IMAGE = "rbxassetid://111695605803559"

local GUI_WIDTH = 320
local GUI_HEIGHT = 340

local TWEEN_FAST = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local TWEEN_MED  = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local function hasFunc(n) return type(getfenv()[n]) == "function" end
local FILE_API = hasFunc("writefile") and hasFunc("readfile") and hasFunc("isfile")
local FOLDER = "ApexGui"
local SAVEFILE = FOLDER .. "/settings.json"

local function ensureFolder()
    if not FILE_API then return end
    if hasFunc("isfolder") and hasFunc("makefolder") then
        local ok, exists = pcall(isfolder, FOLDER)
        if ok and not exists then pcall(makefolder, FOLDER) end
    end
end

local DEFAULTS = {
    ui = {
        posX_Scale = 0.5, posX_Offset = -160,
        posY_Scale = 0.5, posY_Offset = -170,
        collapsed = false,
    },
    ping = { power = 100000, delay = 0.125, activeOnSteal = false },
    lag = { keyboardBind = "F", controllerBind = "ButtonR2" },
    bypass = {
        enabled = false, mode = "PC", version = "V1", keybind = "R",
        pcPower = 97000, mobilePower = 72000, _listening = false,
    },
    tools = { antiBat = false, infJump = false },
}

local Config = HttpService:JSONDecode(HttpService:JSONEncode(DEFAULTS))

local function safeMerge(target, source)
    if type(source) ~= "table" then return end
    for k, v in pairs(target) do
        local s = source[k]
        if s ~= nil then
            if type(v) == "table" and type(s) == "table" then
                safeMerge(v, s)
            elseif type(v) == type(s) then
                target[k] = s
            end
        end
    end
end

local function loadConfig()
    if not FILE_API then return end
    local ok, exists = pcall(isfile, SAVEFILE)
    if not ok or not exists then return end
    local okR, raw = pcall(readfile, SAVEFILE)
    if not okR or type(raw) ~= "string" or raw == "" then return end
    local okD, decoded = pcall(function() return HttpService:JSONDecode(raw) end)
    if not okD or type(decoded) ~= "table" then return end
    safeMerge(Config, decoded)
end

local lastSaveTime = 0
local SAVE_DEBOUNCE = 0.5
local function saveConfig()
    if not FILE_API then return end
    local now = tick()
    if now - lastSaveTime < SAVE_DEBOUNCE then
        task.delay(SAVE_DEBOUNCE, function()
            if tick() - lastSaveTime >= SAVE_DEBOUNCE - 0.05 then
                ensureFolder()
                pcall(function() writefile(SAVEFILE, HttpService:JSONEncode(Config)) end)
                lastSaveTime = tick()
            end
        end)
    else
        lastSaveTime = now
        ensureFolder()
        pcall(function() writefile(SAVEFILE, HttpService:JSONEncode(Config)) end)
    end
end

loadConfig()

for _, name in ipairs({"ApexGui", "AntiDieUI", "WeeklyPingLaggerGui", "AspectSpeedBypassGUI", "22sHub"}) do
    local old = PlayerGui:FindFirstChild(name)
    if old then old:Destroy() end
end

local function tween(obj, props, info)
    local t = TweenService:Create(obj, info or TWEEN_FAST, props)
    t:Play()
    return t
end

local function makeDraggable(handle, target, onEnd)
    local dragging, dragInput, dragStart, startPos = false, nil, nil, nil
    local dragObj = nil
    handle.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            if inp.UserInputType == Enum.UserInputType.Touch and dragging then return end
            dragging = true
            dragObj = inp
            dragStart = inp.Position
            startPos = target.Position
            inp.Changed:Connect(function()
                if inp.UserInputState == Enum.UserInputState.End then
                    if inp == dragObj then
                        dragging = false
                        dragObj = nil
                        if onEnd then onEnd() end
                    end
                end
            end)
        end
    end)
    handle.InputChanged:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.Touch and inp ~= dragObj then return end
        if inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch then
            dragInput = inp
        end
    end)
    UIS.InputChanged:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.Touch and inp ~= dragObj then return end
        if inp == dragInput and dragging then
            local dx = inp.Position.X - dragStart.X
            local dy = inp.Position.Y - dragStart.Y
            target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + dx, startPos.Y.Scale, startPos.Y.Offset + dy)
        end
    end)
end

local gui = Instance.new("ScreenGui")
gui.Name = "ApexGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 20
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = PlayerGui

local main = Instance.new("Frame", gui)
main.Name = "Main"
main.Size = UDim2.new(0, GUI_WIDTH, 0, GUI_HEIGHT)
main.Position = UDim2.new(
    Config.ui.posX_Scale, Config.ui.posX_Offset,
    Config.ui.posY_Scale, Config.ui.posY_Offset
)
main.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
main.BorderSizePixel = 0
main.Active = true
main.ClipsDescendants = true
main.ZIndex = 1

local mainCorner = Instance.new("UICorner", main)
mainCorner.CornerRadius = UDim.new(0, 16)

local mainStroke = Instance.new("UIStroke", main)
mainStroke.Color = C_BORDER
mainStroke.Thickness = 1
mainStroke.Transparency = 0.4

local bgImage = Instance.new("ImageLabel", main)
bgImage.Size = UDim2.new(1, 0, 1, 0)
bgImage.BackgroundTransparency = 1
bgImage.Image = C_BG_IMAGE
bgImage.ScaleType = Enum.ScaleType.Crop
bgImage.ZIndex = 0
bgImage.ImageTransparency = 0
local imageCorner = Instance.new("UICorner", bgImage)
imageCorner.CornerRadius = UDim.new(0, 16)

local darkOverlay = Instance.new("Frame", main)
darkOverlay.Size = UDim2.new(1, 0, 1, 0)
darkOverlay.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
darkOverlay.BackgroundTransparency = 0.4
darkOverlay.BorderSizePixel = 0
darkOverlay.ZIndex = 2
local overlayCorner = Instance.new("UICorner", darkOverlay)
overlayCorner.CornerRadius = UDim.new(0, 16)

makeDraggable(main, main, function()
    Config.ui.posX_Scale = main.Position.X.Scale
    Config.ui.posX_Offset = main.Position.X.Offset
    Config.ui.posY_Scale = main.Position.Y.Scale
    Config.ui.posY_Offset = main.Position.Y.Offset
    saveConfig()
end)

local titleDot = Instance.new("Frame", main)
titleDot.Size = UDim2.new(0, 10, 0, 10)
titleDot.Position = UDim2.new(0, 16, 0, 12)
titleDot.BackgroundColor3 = C_BORDER
titleDot.BorderSizePixel = 0
titleDot.ZIndex = 5
local dotCorner = Instance.new("UICorner", titleDot)
dotCorner.CornerRadius = UDim.new(1, 0)

local titleLbl = Instance.new("TextLabel", main)
titleLbl.Size = UDim2.new(0, 220, 0, 18)
titleLbl.Position = UDim2.new(0, 36, 0, 6)
titleLbl.BackgroundTransparency = 1
titleLbl.Text = "APEX"
titleLbl.TextColor3 = C_TEXT_TITLE
titleLbl.Font = Enum.Font.GothamBlack
titleLbl.TextSize = 15
titleLbl.TextXAlignment = Enum.TextXAlignment.Left
titleLbl.ZIndex = 5

local subLbl = Instance.new("TextButton", main)
subLbl.Size = UDim2.new(0, 250, 0, 14)
subLbl.Position = UDim2.new(0, 36, 0, 26)
subLbl.BackgroundTransparency = 1
subLbl.Text = "discord.gg/FZQ4RgFYw"
subLbl.TextColor3 = C_TEXT_SUB
subLbl.Font = Enum.Font.Gotham
subLbl.TextSize = 10
subLbl.TextXAlignment = Enum.TextXAlignment.Left
subLbl.AutoButtonColor = false
subLbl.ZIndex = 5

subLbl.MouseEnter:Connect(function()
    subLbl.TextColor3 = C_TEXT_TITLE
end)
subLbl.MouseLeave:Connect(function()
    subLbl.TextColor3 = C_TEXT_SUB
end)
subLbl.MouseButton1Click:Connect(function()
    if setclipboard then setclipboard("https://discord.gg/FZQ4RgFYw") end
end)

local minBtn = Instance.new("TextButton", main)
minBtn.Size = UDim2.new(0, 24, 0, 24)
minBtn.Position = UDim2.new(1, -32, 0, 10)
minBtn.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
minBtn.BackgroundTransparency = 0.5
minBtn.Text = "−"
minBtn.TextColor3 = C_TEXT_TITLE
minBtn.Font = Enum.Font.GothamBlack
minBtn.TextSize = 16
minBtn.AutoButtonColor = false
minBtn.ZIndex = 5
local minCorner = Instance.new("UICorner", minBtn)
minCorner.CornerRadius = UDim.new(0, 6)

local TABS = {"PING", "LAG", "BYPASS", "TOOLS"}
local tabBar = Instance.new("Frame", main)
tabBar.Size = UDim2.new(1, -24, 0, 26)
tabBar.Position = UDim2.new(0, 12, 0, 48)
tabBar.BackgroundColor3 = C_PANEL
tabBar.BackgroundTransparency = 0.4
tabBar.BorderSizePixel = 0
tabBar.ZIndex = 4
local tabBarCorner = Instance.new("UICorner", tabBar)
tabBarCorner.CornerRadius = UDim.new(0, 8)

local tabIndicator = Instance.new("Frame", tabBar)
tabIndicator.Size = UDim2.new(0.25, -4, 1, -4)
tabIndicator.Position = UDim2.new(0, 2, 0, 2)
tabIndicator.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
tabIndicator.BorderSizePixel = 0
tabIndicator.ZIndex = 5
local indCorner = Instance.new("UICorner", tabIndicator)
indCorner.CornerRadius = UDim.new(0, 6)

local indStroke = Instance.new("UIStroke", tabIndicator)
indStroke.Color = C_BORDER
indStroke.Thickness = 1
indStroke.Transparency = 0.5

local tabButtons = {}
for i, name in ipairs(TABS) do
    local tab = Instance.new("TextButton", tabBar)
    tab.Name = name .. "Tab"
    tab.Size = UDim2.new(0.25, 0, 1, 0)
    tab.Position = UDim2.new(0.25 * (i - 1), 0, 0, 0)
    tab.BackgroundTransparency = 1
    tab.Text = name
    tab.TextColor3 = i == 1 and C_TEXT_TITLE or C_TEXT_SUB
    tab.Font = Enum.Font.GothamBold
    tab.TextSize = 10
    tab.AutoButtonColor = false
    tab.ZIndex = 6
    tabButtons[name] = tab
end

local contentArea = Instance.new("Frame", main)
contentArea.Name = "Content"
contentArea.Size = UDim2.new(1, -24, 1, -134)
contentArea.Position = UDim2.new(0, 12, 0, 82)
contentArea.BackgroundTransparency = 1
contentArea.ZIndex = 3

local pages = {}
for _, name in ipairs(TABS) do
    local page = Instance.new("Frame", contentArea)
    page.Name = name .. "Page"
    page.Size = UDim2.new(1, 0, 1, 0)
    page.BackgroundTransparency = 1
    page.Visible = (name == "PING")
    page.ZIndex = 3
    pages[name] = page
end

local function createPanel(parent, yPos, height)
    local p = Instance.new("Frame", parent)
    p.Size = UDim2.new(1, 0, 0, height)
    p.Position = UDim2.new(0, 0, 0, yPos)
    p.BackgroundColor3 = C_PANEL
    p.BackgroundTransparency = 0.35
    p.BorderSizePixel = 0
    p.ZIndex = 4
    local c = Instance.new("UICorner", p)
    c.CornerRadius = UDim.new(0, 10)
    local s = Instance.new("UIStroke", p)
    s.Color = C_BORDER
    s.Thickness = 1
    s.Transparency = 0.7
    return p
end

local function createLabel(parent, text, xPos, width, yPos)
    local lbl = Instance.new("TextLabel", parent)
    lbl.Size = UDim2.new(0, width or 100, 0, 16)
    lbl.Position = UDim2.new(0, xPos, 0, yPos or 6)
    lbl.BackgroundTransparency = 1
    lbl.Text = text
    lbl.TextColor3 = C_TEXT_TITLE
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 11
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.ZIndex = 6
    return lbl
end

local function createSubLabel(parent, text, xPos, width, yPos)
    local lbl = Instance.new("TextLabel", parent)
    lbl.Size = UDim2.new(0, width or 150, 0, 12)
    lbl.Position = UDim2.new(0, xPos, 0, yPos or 24)
    lbl.BackgroundTransparency = 1
    lbl.Text = text
    lbl.TextColor3 = C_TEXT_SUB
    lbl.Font = Enum.Font.Gotham
    lbl.TextSize = 9
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.ZIndex = 6
    return lbl
end

local function createTextBox(parent, default, xPos, width)
    local box = Instance.new("TextBox", parent)
    box.Size = UDim2.new(0, width or 70, 0, 22)
    box.Position = UDim2.new(1, xPos or -80, 0.5, -11)
    box.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
    box.BackgroundTransparency = 0.3
    box.BorderSizePixel = 0
    box.Text = tostring(default)
    box.TextColor3 = C_BORDER
    box.Font = Enum.Font.GothamBold
    box.TextSize = 11
    box.ClearTextOnFocus = false
    box.ZIndex = 6
    local c = Instance.new("UICorner", box)
    c.CornerRadius = UDim.new(0, 6)
    local s = Instance.new("UIStroke", box)
    s.Color = C_BORDER
    s.Thickness = 1
    s.Transparency = 0.6
    return box, s
end

local function createToggle(parent, yPos)
    local track = Instance.new("Frame", parent)
    track.Size = UDim2.new(0, 42, 0, 22)
    track.Position = UDim2.new(1, -54, 0.5, -11)
    if yPos then track.Position = UDim2.new(1, -54, 0, yPos) end
    track.BackgroundColor3 = C_TOGGLE_OFF
    track.BorderSizePixel = 0
    track.ZIndex = 6
    local tc = Instance.new("UICorner", track)
    tc.CornerRadius = UDim.new(1, 0)

    local knob = Instance.new("Frame", track)
    knob.Size = UDim2.new(0, 16, 0, 16)
    knob.Position = UDim2.new(0, 3, 0.5, -8)
    knob.BackgroundColor3 = C_TOGGLE_ON
    knob.BorderSizePixel = 0
    knob.ZIndex = 7
    local kc = Instance.new("UICorner", knob)
    kc.CornerRadius = UDim.new(1, 0)

    local btn = Instance.new("TextButton", parent)
    btn.Size = UDim2.new(0, 60, 1, 0)
    btn.Position = UDim2.new(1, -60, 0, 0)
    btn.BackgroundTransparency = 1
    btn.Text = ""
    btn.ZIndex = 8

    return track, knob, btn
end

local function setToggleState(track, knob, state, animate)
    local trackColor = state and Color3.fromRGB(80, 80, 80) or C_TOGGLE_OFF
    local knobPos = state and UDim2.new(1, -19, 0.5, -8) or UDim2.new(0, 3, 0.5, -8)
    if animate == false then
        track.BackgroundColor3 = trackColor
        knob.Position = knobPos
    else
        tween(track, {BackgroundColor3 = trackColor}, TWEEN_FAST)
        tween(knob, {Position = knobPos}, TWEEN_FAST)
    end
end

local pingPage = pages["PING"]
local pingActive = false

local pingStatusPanel = createPanel(pingPage, 0, 32)
local pingStatusDot = Instance.new("Frame", pingStatusPanel)
pingStatusDot.Size = UDim2.new(0, 8, 0, 8)
pingStatusDot.Position = UDim2.new(0, 14, 0.5, -4)
pingStatusDot.BackgroundColor3 = C_INACTIVE
pingStatusDot.BorderSizePixel = 0
pingStatusDot.ZIndex = 6
local psdCorner = Instance.new("UICorner", pingStatusDot)
psdCorner.CornerRadius = UDim.new(1, 0)

createLabel(pingStatusPanel, "Status", 30, 80, 7)

local pingStatusVal = Instance.new("TextLabel", pingStatusPanel)
pingStatusVal.Size = UDim2.new(0, 120, 1, 0)
pingStatusVal.Position = UDim2.new(1, -134, 0, 0)
pingStatusVal.BackgroundTransparency = 1
pingStatusVal.Text = "INACTIVE"
pingStatusVal.TextColor3 = C_INACTIVE
pingStatusVal.Font = Enum.Font.GothamBlack
pingStatusVal.TextSize = 13
pingStatusVal.TextXAlignment = Enum.TextXAlignment.Right
pingStatusVal.ZIndex = 6

local powerPanel = createPanel(pingPage, 38, 40)
createLabel(powerPanel, "Power", 14, 80, 4)
createSubLabel(powerPanel, "Lagger intensity", 14, 150, 22)
local powerBox, powerStroke = createTextBox(powerPanel, Config.ping.power, -80, 70)

local delayPanel = createPanel(pingPage, 84, 40)
createLabel(delayPanel, "Delay (s)", 14, 80, 4)
createSubLabel(delayPanel, "Time between packets", 14, 150, 22)
local delayBox, delayStroke = createTextBox(delayPanel, Config.ping.delay, -80, 70)

local stealPanel = createPanel(pingPage, 130, 40)
createLabel(stealPanel, "Active on Steal", 14, 120, 4)
createSubLabel(stealPanel, "Auto activate when stolen", 14, 160, 22)
local stealTrack, stealKnob, stealBtn = createToggle(stealPanel)

local activateBtn = Instance.new("TextButton", pingPage)
activateBtn.Size = UDim2.new(1, 0, 0, 34)
activateBtn.Position = UDim2.new(0, 0, 0, 176)
activateBtn.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
activateBtn.BackgroundTransparency = 0.2
activateBtn.BorderSizePixel = 0
activateBtn.Text = "ACTIVATE LAG"
activateBtn.TextColor3 = C_TEXT_TITLE
activateBtn.Font = Enum.Font.GothamBlack
activateBtn.TextSize = 12
activateBtn.AutoButtonColor = false
activateBtn.ZIndex = 5
local abCorner = Instance.new("UICorner", activateBtn)
abCorner.CornerRadius = UDim.new(0, 10)
local abStroke = Instance.new("UIStroke", activateBtn)
abStroke.Color = C_BORDER
abStroke.Thickness = 1
abStroke.Transparency = 0.4

local function setPingActivated(state)
    pingActive = state
    if state then
        activateBtn.Text = "ACTIVATED"
        activateBtn.TextColor3 = C_ACTIVE
        abStroke.Color = C_ACTIVE
        abStroke.Transparency = 0.2
        pingStatusVal.Text = "ACTIVE"
        pingStatusVal.TextColor3 = C_ACTIVE
        pingStatusDot.BackgroundColor3 = C_ACTIVE
    else
        activateBtn.Text = "ACTIVATE LAG"
        activateBtn.TextColor3 = C_TEXT_TITLE
        abStroke.Color = C_BORDER
        abStroke.Transparency = 0.4
        pingStatusVal.Text = "INACTIVE"
        pingStatusVal.TextColor3 = C_INACTIVE
        pingStatusDot.BackgroundColor3 = C_INACTIVE
    end
end

activateBtn.MouseButton1Click:Connect(function()
    setPingActivated(not pingActive)
end)

powerBox.Focused:Connect(function() powerStroke.Transparency = 0 end)
powerBox.FocusLost:Connect(function()
    local n = tonumber(powerBox.Text)
    if n then
        Config.ping.power = math.clamp(math.floor(n), 1, 1000000)
        powerBox.Text = tostring(Config.ping.power)
        saveConfig()
    else
        powerBox.Text = tostring(Config.ping.power)
    end
    powerStroke.Transparency = 0.6
end)

delayBox.Focused:Connect(function() delayStroke.Transparency = 0 end)
delayBox.FocusLost:Connect(function()
    local n = tonumber(delayBox.Text)
    if n then
        Config.ping.delay = math.clamp(n, 0.01, 10)
        delayBox.Text = tostring(Config.ping.delay)
        saveConfig()
    else
        delayBox.Text = tostring(Config.ping.delay)
    end
    delayStroke.Transparency = 0.6
end)

setToggleState(stealTrack, stealKnob, Config.ping.activeOnSteal, false)
stealBtn.MouseButton1Click:Connect(function()
    Config.ping.activeOnSteal = not Config.ping.activeOnSteal
    setToggleState(stealTrack, stealKnob, Config.ping.activeOnSteal)
    saveConfig()
end)

local lagPage = pages["LAG"]

local kbPanel = createPanel(lagPage, 0, 44)
createLabel(kbPanel, "Keyboard Bind", 14, 120, 4)
createSubLabel(kbPanel, "Click to change", 14, 120, 24)

local kbBtn = Instance.new("TextButton", kbPanel)
kbBtn.Size = UDim2.new(0, 70, 0, 24)
kbBtn.Position = UDim2.new(1, -100, 0.5, -12)
kbBtn.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
kbBtn.BackgroundTransparency = 0.3
kbBtn.BorderSizePixel = 0
kbBtn.Text = Config.lag.keyboardBind
kbBtn.TextColor3 = C_BORDER
kbBtn.Font = Enum.Font.GothamBold
kbBtn.TextSize = 11
kbBtn.AutoButtonColor = false
kbBtn.ZIndex = 6
local kbc = Instance.new("UICorner", kbBtn)
kbc.CornerRadius = UDim.new(0, 6)

local clearKbBtn = Instance.new("TextButton", kbPanel)
clearKbBtn.Size = UDim2.new(0, 24, 0, 24)
clearKbBtn.Position = UDim2.new(1, -28, 0.5, -12)
clearKbBtn.BackgroundColor3 = Color3.fromRGB(45, 20, 20)
clearKbBtn.BorderSizePixel = 0
clearKbBtn.Text = "×"
clearKbBtn.TextColor3 = C_INACTIVE
clearKbBtn.Font = Enum.Font.GothamBold
clearKbBtn.TextSize = 14
clearKbBtn.AutoButtonColor = false
clearKbBtn.ZIndex = 6
local ckbc = Instance.new("UICorner", clearKbBtn)
ckbc.CornerRadius = UDim.new(0, 6)

local ctrlPanel = createPanel(lagPage, 50, 44)
createLabel(ctrlPanel, "Controller Bind", 14, 120, 4)
createSubLabel(ctrlPanel, "Gamepad button", 14, 120, 24)

local ctrlBtn = Instance.new("TextButton", ctrlPanel)
ctrlBtn.Size = UDim2.new(0, 90, 0, 24)
ctrlBtn.Position = UDim2.new(1, -120, 0.5, -12)
ctrlBtn.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
ctrlBtn.BackgroundTransparency = 0.3
ctrlBtn.BorderSizePixel = 0
ctrlBtn.Text = Config.lag.controllerBind
ctrlBtn.TextColor3 = C_BORDER
ctrlBtn.Font = Enum.Font.GothamBold
ctrlBtn.TextSize = 11
ctrlBtn.AutoButtonColor = false
ctrlBtn.ZIndex = 6
local cc = Instance.new("UICorner", ctrlBtn)
cc.CornerRadius = UDim.new(0, 6)

local clearCtrlBtn = Instance.new("TextButton", ctrlPanel)
clearCtrlBtn.Size = UDim2.new(0, 24, 0, 24)
clearCtrlBtn.Position = UDim2.new(1, -28, 0.5, -12)
clearCtrlBtn.BackgroundColor3 = Color3.fromRGB(45, 20, 20)
clearCtrlBtn.BorderSizePixel = 0
clearCtrlBtn.Text = "×"
clearCtrlBtn.TextColor3 = C_INACTIVE
clearCtrlBtn.Font = Enum.Font.GothamBold
clearCtrlBtn.TextSize = 14
clearCtrlBtn.AutoButtonColor = false
clearCtrlBtn.ZIndex = 6
local ccc = Instance.new("UICorner", clearCtrlBtn)
ccc.CornerRadius = UDim.new(0, 6)

local lagListening = {kb = false, ctrl = false}

kbBtn.MouseButton1Click:Connect(function()
    lagListening.kb = true
    lagListening.ctrl = false
    kbBtn.Text = "..."
    kbBtn.TextColor3 = C_TEXT_TITLE
end)

clearKbBtn.MouseButton1Click:Connect(function()
    Config.lag.keyboardBind = "None"
    lagListening.kb = false
    kbBtn.Text = "None"
    kbBtn.TextColor3 = C_BORDER
    saveConfig()
end)

ctrlBtn.MouseButton1Click:Connect(function()
    lagListening.ctrl = true
    lagListening.kb = false
    ctrlBtn.Text = "..."
    ctrlBtn.TextColor3 = C_TEXT_TITLE
end)

clearCtrlBtn.MouseButton1Click:Connect(function()
    Config.lag.controllerBind = "None"
    lagListening.ctrl = false
    ctrlBtn.Text = "None"
    ctrlBtn.TextColor3 = C_BORDER
    saveConfig()
end)

local bypassPage = pages["BYPASS"]

local bpStatusPanel = createPanel(bypassPage, 0, 32)
local bpStatusDot = Instance.new("Frame", bpStatusPanel)
bpStatusDot.Size = UDim2.new(0, 8, 0, 8)
bpStatusDot.Position = UDim2.new(0, 14, 0.5, -4)
bpStatusDot.BackgroundColor3 = C_INACTIVE
bpStatusDot.BorderSizePixel = 0
bpStatusDot.ZIndex = 6
local bsdCorner = Instance.new("UICorner", bpStatusDot)
bsdCorner.CornerRadius = UDim.new(1, 0)

createLabel(bpStatusPanel, "State", 30, 80, 7)

local bpStatusVal = Instance.new("TextLabel", bpStatusPanel)
bpStatusVal.Size = UDim2.new(0, 120, 1, 0)
bpStatusVal.Position = UDim2.new(1, -134, 0, 0)
bpStatusVal.BackgroundTransparency = 1
bpStatusVal.Text = "DISABLED"
bpStatusVal.TextColor3 = C_INACTIVE
bpStatusVal.Font = Enum.Font.GothamBlack
bpStatusVal.TextSize = 13
bpStatusVal.TextXAlignment = Enum.TextXAlignment.Right
bpStatusVal.ZIndex = 6

local bpStatusBtn = Instance.new("TextButton", bpStatusPanel)
bpStatusBtn.Size = UDim2.new(1, 0, 1, 0)
bpStatusBtn.BackgroundTransparency = 1
bpStatusBtn.Text = ""
bpStatusBtn.ZIndex = 10

local bpKeyPanel = createPanel(bypassPage, 38, 40)
createLabel(bpKeyPanel, "Keybind", 14, 80, 4)
createSubLabel(bpKeyPanel, "Toggle bypass", 14, 150, 22)

local bpKeyBtn = Instance.new("TextButton", bpKeyPanel)
bpKeyBtn.Size = UDim2.new(0, 70, 0, 22)
bpKeyBtn.Position = UDim2.new(1, -80, 0.5, -11)
bpKeyBtn.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
bpKeyBtn.BackgroundTransparency = 0.3
bpKeyBtn.BorderSizePixel = 0
bpKeyBtn.Text = Config.bypass.keybind
bpKeyBtn.TextColor3 = C_BORDER
bpKeyBtn.Font = Enum.Font.GothamBold
bpKeyBtn.TextSize = 11
bpKeyBtn.AutoButtonColor = false
bpKeyBtn.ZIndex = 6
local bpc = Instance.new("UICorner", bpKeyBtn)
bpc.CornerRadius = UDim.new(0, 6)

local bpPowerPanel = createPanel(bypassPage, 84, 40)
createLabel(bpPowerPanel, "Power", 14, 80, 4)
createSubLabel(bpPowerPanel, "Bypass strength", 14, 150, 22)
local bpPowerBox, bpPowerStroke = createTextBox(bpPowerPanel, Config.bypass.pcPower, -80, 70)

local modePanel = createPanel(bypassPage, 130, 40)
createLabel(modePanel, "Mode", 14, 80, 4)
createSubLabel(modePanel, "PC or Mobile", 14, 150, 22)

local modeContainer = Instance.new("Frame", modePanel)
modeContainer.Size = UDim2.new(0, 100, 0, 22)
modeContainer.Position = UDim2.new(1, -114, 0.5, -11)
modeContainer.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
modeContainer.BackgroundTransparency = 0.3
modeContainer.BorderSizePixel = 0
modeContainer.ZIndex = 6
local mcc = Instance.new("UICorner", modeContainer)
mcc.CornerRadius = UDim.new(0, 6)

local modeIndicator = Instance.new("Frame", modeContainer)
modeIndicator.Size = UDim2.new(0, 48, 1, -4)
modeIndicator.Position = UDim2.new(0, 2, 0, 2)
modeIndicator.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
modeIndicator.BorderSizePixel = 0
modeIndicator.ZIndex = 7
local mic = Instance.new("UICorner", modeIndicator)
mic.CornerRadius = UDim.new(0, 5)
local mis = Instance.new("UIStroke", modeIndicator)
mis.Color = C_BORDER
mis.Thickness = 1
mis.Transparency = 0.5

local modePC = Instance.new("TextButton", modeContainer)
modePC.Size = UDim2.new(0.5, 0, 1, 0)
modePC.BackgroundTransparency = 1
modePC.Text = "PC"
modePC.TextColor3 = C_TEXT_TITLE
modePC.Font = Enum.Font.GothamBold
modePC.TextSize = 10
modePC.AutoButtonColor = false
modePC.ZIndex = 8

local modeMOB = Instance.new("TextButton", modeContainer)
modeMOB.Size = UDim2.new(0.5, 0, 1, 0)
modeMOB.Position = UDim2.new(0.5, 0, 0, 0)
modeMOB.BackgroundTransparency = 1
modeMOB.Text = "MOB"
modeMOB.TextColor3 = C_TEXT_SUB
modeMOB.Font = Enum.Font.GothamBold
modeMOB.TextSize = 10
modeMOB.AutoButtonColor = false
modeMOB.ZIndex = 8

local verPanel = createPanel(bypassPage, 176, 40)
createLabel(verPanel, "Version", 14, 80, 4)
createSubLabel(verPanel, "Bypass method", 14, 150, 22)

local v1Btn = Instance.new("TextButton", verPanel)
v1Btn.Size = UDim2.new(0, 44, 0, 22)
v1Btn.Position = UDim2.new(1, -98, 0.5, -11)
v1Btn.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
v1Btn.BorderSizePixel = 0
v1Btn.Text = "V1"
v1Btn.TextColor3 = C_TEXT_TITLE
v1Btn.Font = Enum.Font.GothamBold
v1Btn.TextSize = 11
v1Btn.AutoButtonColor = false
v1Btn.ZIndex = 6
local v1c = Instance.new("UICorner", v1Btn)
v1c.CornerRadius = UDim.new(0, 6)

local v2Btn = Instance.new("TextButton", verPanel)
v2Btn.Size = UDim2.new(0, 44, 0, 22)
v2Btn.Position = UDim2.new(1, -50, 0.5, -11)
v2Btn.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
v2Btn.BorderSizePixel = 0
v2Btn.Text = "V2"
v2Btn.TextColor3 = C_TEXT_SUB
v2Btn.Font = Enum.Font.GothamBold
v2Btn.TextSize = 11
v2Btn.AutoButtonColor = false
v2Btn.ZIndex = 6
local v2c = Instance.new("UICorner", v2Btn)
v2c.CornerRadius = UDim.new(0, 6)

local V1_DEPTH = 296
local V1_SPAM_DELAY = 0.12
local V1_running = false
local V1_spamThread = nil
local V1_bomb = nil

local function buildNestedBomb(depth, power)
    local maintable = {}
    local maxRep = math.floor(power / (depth + 2))
    for _ = 1, maxRep do
        local spammedtable = {}
        local current = spammedtable
        for _ = 1, depth do
            local child = {}
            table.insert(current, child)
            current = child
        end
        table.insert(maintable, spammedtable)
    end
    return maintable
end

local function V1_startSpam(power)
    V1_bomb = buildNestedBomb(V1_DEPTH, power)
    local rrs = game:FindFirstChild("RobloxReplicatedStorage")
    local remote = rrs and rrs:FindFirstChild("SetPlayerBlockList")
    if not remote then return end
    V1_spamThread = task.spawn(function()
        while V1_running do
            pcall(function() remote:FireServer(V1_bomb) end)
            task.wait(V1_SPAM_DELAY)
        end
    end)
end

local function V1_stopSpam()
    if V1_spamThread then
        pcall(function() task.cancel(V1_spamThread) end)
        V1_spamThread = nil
    end
    V1_bomb = nil
end

local function V1_Toggle(active, power)
    V1_running = active
    if active then
        pcall(function() NetworkClient:SetOutgoingKBPSLimit(math.huge) end)
        V1_startSpam(power)
    else
        V1_stopSpam()
    end
end

local V2_DEPTH = 296
local V2_SPAM_DELAY = 0.125
local V2_running = false
local V2_bomb = nil
local V2_spamThread = nil

local function V2_stop()
    V2_running = false
    if V2_spamThread then
        pcall(function() task.cancel(V2_spamThread) end)
        V2_spamThread = nil
    end
    V2_bomb = nil
end

local function V2_start(power)
    V2_stop()
    V2_running = true
    V2_bomb = buildNestedBomb(V2_DEPTH, power)
    local rrs = game:FindFirstChild("RobloxReplicatedStorage")
    local remote = rrs and rrs:FindFirstChild("SetPlayerBlockList")
    if not remote then
        V2_running = false
        return
    end
    V2_spamThread = task.spawn(function()
        while V2_running do
            pcall(function() remote:FireServer(V2_bomb) end)
            task.wait(V2_SPAM_DELAY)
        end
    end)
end

local function V2_Toggle(active, power)
    if active then V2_start(power) else V2_stop() end
end

local function getBypassPower()
    if Config.bypass.mode == "MOB" then return Config.bypass.mobilePower
    else return Config.bypass.pcPower end
end

local function stopAllBypass()
    V1_Toggle(false, 0)
    V2_Toggle(false, 0)
end

local function startBypass()
    if Config.bypass.version == "V1" then V1_Toggle(true, getBypassPower())
    else V2_Toggle(true, getBypassPower()) end
end

local function updateBypassUI()
    if Config.bypass.enabled then
        bpStatusVal.Text = "ENABLED"
        bpStatusVal.TextColor3 = C_ACTIVE
        bpStatusDot.BackgroundColor3 = C_ACTIVE
    else
        bpStatusVal.Text = "DISABLED"
        bpStatusVal.TextColor3 = C_INACTIVE
        bpStatusDot.BackgroundColor3 = C_INACTIVE
    end
end

local function applyBypass()
    if Config.bypass.enabled then startBypass() else stopAllBypass() end
end

bpStatusBtn.MouseButton1Click:Connect(function()
    Config.bypass.enabled = not Config.bypass.enabled
    updateBypassUI()
    applyBypass()
    saveConfig()
end)

bpKeyBtn.MouseButton1Click:Connect(function()
    bpKeyBtn.Text = "..."
    bpKeyBtn.TextColor3 = C_TEXT_TITLE
    Config.bypass._listening = true
end)

bpPowerBox.Focused:Connect(function() bpPowerStroke.Transparency = 0 end)
bpPowerBox.FocusLost:Connect(function()
    local n = tonumber(bpPowerBox.Text)
    if n then
        n = math.clamp(math.floor(n), 10000, 500000)
        if Config.bypass.mode == "MOB" then
            Config.bypass.mobilePower = n
        else
            Config.bypass.pcPower = n
        end
        bpPowerBox.Text = tostring(n)
        saveConfig()
        if Config.bypass.enabled then
            stopAllBypass()
            startBypass()
        end
    else
        bpPowerBox.Text = tostring(getBypassPower())
    end
    bpPowerStroke.Transparency = 0.6
end)

local function updateModeUI(animate)
    local isPC = Config.bypass.mode == "PC"
    local targetPos = isPC and UDim2.new(0, 2, 0, 2) or UDim2.new(0.5, -2, 0, 2)
    if animate == false then
        modeIndicator.Position = targetPos
    else
        tween(modeIndicator, {Position = targetPos}, TWEEN_FAST)
    end
    modePC.TextColor3 = isPC and C_TEXT_TITLE or C_TEXT_SUB
    modeMOB.TextColor3 = isPC and C_TEXT_SUB or C_TEXT_TITLE
end

modePC.MouseButton1Click:Connect(function()
    if Config.bypass.mode == "PC" then return end
    Config.bypass.mode = "PC"
    updateModeUI()
    bpPowerBox.Text = tostring(Config.bypass.pcPower)
    saveConfig()
    if Config.bypass.enabled then stopAllBypass(); startBypass() end
end)

modeMOB.MouseButton1Click:Connect(function()
    if Config.bypass.mode == "MOB" then return end
    Config.bypass.mode = "MOB"
    updateModeUI()
    bpPowerBox.Text = tostring(Config.bypass.mobilePower)
    saveConfig()
    if Config.bypass.enabled then stopAllBypass(); startBypass() end
end)

local function updateVersionUI()
    if Config.bypass.version == "V1" then
        v1Btn.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
        v1Btn.TextColor3 = C_TEXT_TITLE
        v2Btn.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
        v2Btn.TextColor3 = C_TEXT_SUB
    else
        v2Btn.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
        v2Btn.TextColor3 = C_TEXT_TITLE
        v1Btn.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
        v1Btn.TextColor3 = C_TEXT_SUB
    end
end

v1Btn.MouseButton1Click:Connect(function()
    if Config.bypass.version == "V1" then return end
    Config.bypass.version = "V1"
    updateVersionUI()
    saveConfig()
    if Config.bypass.enabled then stopAllBypass(); startBypass() end
end)

v2Btn.MouseButton1Click:Connect(function()
    if Config.bypass.version == "V2" then return end
    Config.bypass.version = "V2"
    updateVersionUI()
    saveConfig()
    if Config.bypass.enabled then stopAllBypass(); startBypass() end
end)

local toolsPage = pages["TOOLS"]

local antiBatPanel = createPanel(toolsPage, 0, 50)
createLabel(antiBatPanel, "Anti Bat", 14, 100, 4)
createSubLabel(antiBatPanel, "Prevents bat attacks", 14, 150, 24)
local antiBatTrack, antiBatKnob, antiBatBtn = createToggle(antiBatPanel)

local infJumpPanel = createPanel(toolsPage, 56, 50)
createLabel(infJumpPanel, "Inf Jump", 14, 100, 4)
createSubLabel(infJumpPanel, "Infinite jumping", 14, 150, 24)
local infJumpTrack, infJumpKnob, infJumpBtn = createToggle(infJumpPanel)

local ANTIBAT_RANGE = 4000
local antiBatConnection = nil

local function enableAntiBat()
    if antiBatConnection then return end
    antiBatConnection = RunService.Heartbeat:Connect(function()
        local char = LP.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not hrp then return end
        local v = hrp.Velocity
        hrp.Velocity = Vector3.new(
            math.random(-ANTIBAT_RANGE, ANTIBAT_RANGE),
            v.Y,
            math.random(-ANTIBAT_RANGE, ANTIBAT_RANGE)
        )
        RunService.RenderStepped:Wait()
        if hrp and hrp.Parent then
            hrp.Velocity = v
        end
    end)
end

local function disableAntiBat()
    if antiBatConnection then
        antiBatConnection:Disconnect()
        antiBatConnection = nil
    end
end

antiBatBtn.MouseButton1Click:Connect(function()
    Config.tools.antiBat = not Config.tools.antiBat
    setToggleState(antiBatTrack, antiBatKnob, Config.tools.antiBat)
    if Config.tools.antiBat then enableAntiBat() else disableAntiBat() end
    saveConfig()
end)

UIS.JumpRequest:Connect(function()
    if not Config.tools.infJump then return end
    local char = LP.Character
    if not char then return end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    local hum = char:FindFirstChildOfClass("Humanoid")
    if hrp and hum then
        local state = hum:GetState()
        if state == Enum.HumanoidStateType.Jumping or state == Enum.HumanoidStateType.Freefall then
            hrp.Velocity = Vector3.new(hrp.Velocity.X, 55, hrp.Velocity.Z)
        end
    end
end)

infJumpBtn.MouseButton1Click:Connect(function()
    Config.tools.infJump = not Config.tools.infJump
    setToggleState(infJumpTrack, infJumpKnob, Config.tools.infJump)
    saveConfig()
end)

LP.CharacterAdded:Connect(function()
    task.wait(0.5)
    if Config.tools.antiBat then enableAntiBat() end
    if Config.bypass.enabled then
        task.wait(1)
        stopAllBypass()
        startBypass()
    end
end)

local function showTab(name)
    for tabName, page in pairs(pages) do
        page.Visible = (tabName == name)
        tabButtons[tabName].TextColor3 = (tabName == name) and C_TEXT_TITLE or C_TEXT_SUB
    end
    local idx = 1
    for i, n in ipairs(TABS) do
        if n == name then idx = i break end
    end
    tween(tabIndicator, {Position = UDim2.new(0.25 * (idx - 1), 2, 0, 2)}, TWEEN_MED)
end

for name, btn in pairs(tabButtons) do
    btn.MouseButton1Click:Connect(function() showTab(name) end)
end

local isCollapsed = Config.ui.collapsed
local COLLAPSED_HEIGHT = 50

local function applyCollapsed(state, animate)
    isCollapsed = state
    Config.ui.collapsed = state
    local targetH = state and COLLAPSED_HEIGHT or GUI_HEIGHT
    if animate then
        tween(main, {Size = UDim2.new(0, GUI_WIDTH, 0, targetH)}, TWEEN_MED)
    else
        main.Size = UDim2.new(0, GUI_WIDTH, 0, targetH)
    end
    contentArea.Visible = not state
    tabBar.Visible = not state
    saveConfig()
end

minBtn.MouseButton1Click:Connect(function()
    applyCollapsed(not isCollapsed, true)
end)

UIS.InputBegan:Connect(function(input, gp)
    if gp then return end

    if lagListening.kb then
        if input.UserInputType == Enum.UserInputType.Keyboard then
            if input.KeyCode == Enum.KeyCode.Unknown then return end
            Config.lag.keyboardBind = input.KeyCode.Name
            kbBtn.Text = input.KeyCode.Name
            kbBtn.TextColor3 = C_BORDER
            lagListening.kb = false
            saveConfig()
        end
        return
    end
    if lagListening.ctrl then
        if input.UserInputType.Name:match("Gamepad") then
            if input.KeyCode == Enum.KeyCode.Unknown then return end
            Config.lag.controllerBind = input.KeyCode.Name
            ctrlBtn.Text = input.KeyCode.Name
            ctrlBtn.TextColor3 = C_BORDER
            lagListening.ctrl = false
            saveConfig()
        end
        return
    end

    if Config.bypass._listening then
        if input.UserInputType == Enum.UserInputType.Keyboard or input.UserInputType.Name:match("Gamepad") then
            if input.KeyCode ~= Enum.KeyCode.Unknown then
                Config.bypass.keybind = input.KeyCode.Name
                bpKeyBtn.Text = input.KeyCode.Name
                bpKeyBtn.TextColor3 = C_BORDER
                Config.bypass._listening = false
                saveConfig()
            end
        end
        return
    end

    if Config.lag.keyboardBind ~= "None" and input.UserInputType == Enum.UserInputType.Keyboard then
        if input.KeyCode.Name == Config.lag.keyboardBind then
            setPingActivated(not pingActive)
            showTab("PING")
            return
        end
    end
    if input.UserInputType.Name:match("Gamepad") and Config.lag.controllerBind ~= "None" then
        if input.KeyCode.Name == Config.lag.controllerBind then
            setPingActivated(not pingActive)
            return
        end
    end

    if input.KeyCode.Name == Config.bypass.keybind then
        Config.bypass.enabled = not Config.bypass.enabled
        updateBypassUI()
        applyBypass()
        saveConfig()
    end
end)

updateBypassUI()
updateModeUI(false)
updateVersionUI()
setToggleState(stealTrack, stealKnob, Config.ping.activeOnSteal, false)
setToggleState(antiBatTrack, antiBatKnob, Config.tools.antiBat, false)
setToggleState(infJumpTrack, infJumpKnob, Config.tools.infJump, false)
bpPowerBox.Text = tostring(getBypassPower())
kbBtn.Text = Config.lag.keyboardBind
ctrlBtn.Text = Config.lag.controllerBind
bpKeyBtn.Text = Config.bypass.keybind

if isCollapsed then
    applyCollapsed(true, false)
end

if Config.tools.antiBat then enableAntiBat() end
if Config.bypass.enabled then applyBypass() end

showTab("PING")

print("APEX GUI Loaded")
print("Discord: https://discord.gg/FZQ4RgFYw")

_G.APEX_LaggerBypassController = {
    Stop = function()
        pingActive = false
        Config.bypass.enabled = false
        pcall(setPingActivated, false)
        pcall(stopAllBypass)
        pcall(disableAntiBat)
        pcall(function()
            local oldGui = PlayerGui:FindFirstChild("ApexGui")
            if oldGui then oldGui:Destroy() end
        end)
    end,
    Show = function()
        local oldGui = PlayerGui:FindFirstChild("ApexGui")
        if oldGui then
            oldGui.Enabled = true
        end
    end
}
]=]

local APEX_LAGGER_BYPASS_LOADED = false
local function APEX_SetLaggerBypass(enabled)
    if enabled then
        -- FIX: only reuse the old controller if its GUI still exists.
        -- Stop() destroys the GUI, so after a stop we must rebuild it from source.
        local existingGui = LP:WaitForChild("PlayerGui"):FindFirstChild("ApexGui")
        local controller = _G.APEX_LaggerBypassController
        if existingGui and controller and controller.Show then
            pcall(controller.Show)
            APEX_LAGGER_BYPASS_LOADED = true
            return true
        end
        _G.APEX_LaggerBypassController = nil
        APEX_LAGGER_BYPASS_LOADED = false

        local loaderFn = loadstring or load
        if type(loaderFn) ~= "function" then
            warn("[APEX] loadstring/load is unavailable; Lagger/Bypass GUI cannot start.")
            return false
        end
        local ok, err = pcall(function()
            local fn, compileErr = loaderFn(APEX_LAGGER_BYPASS_SOURCE, "APEX_LaggerBypass_Embedded")
            if type(fn) ~= "function" then error(compileErr or "Embedded Lagger/Bypass source did not compile") end
            fn()
        end)
        if not ok then
            warn("[APEX] Lagger/Bypass GUI error: " .. tostring(err))
            return false
        end
        APEX_LAGGER_BYPASS_LOADED = true
        return true
    else
        local controller = _G.APEX_LaggerBypassController
        if controller and controller.Stop then
            pcall(controller.Stop)
        end
        -- FIX: clear the stale controller so the next enable rebuilds the GUI.
        _G.APEX_LaggerBypassController = nil
        APEX_LAGGER_BYPASS_LOADED = false
        return true
    end
end


section(Movement, "HELPERS", 19)
local _G_AdaptLaggerBypassRow, _G_AdaptLaggerBypassVisual = toggleRow(Movement, "Lag/Bypass", false, 20)
do
    local _lagBypassButton = _G_AdaptLaggerBypassRow and _G_AdaptLaggerBypassRow:FindFirstChild("ToggleButton")
    if _lagBypassButton then
        _lagBypassButton.Activated:Connect(function()
            local _next = not (_G_AdaptLaggerBypassEnabled == true)
            _G_AdaptLaggerBypassEnabled = _next
            local _ok = APEX_SetLaggerBypass(_next)
            if not _ok then
                _G_AdaptLaggerBypassEnabled = false
            end
            if _G_AdaptLaggerBypassVisual then
                _G_AdaptLaggerBypassVisual(_G_AdaptLaggerBypassEnabled == true)
            end
        end)
    end
end
-- ===== ANTI DIE (embedded) =====
do
local APEX_ANTIDIE_SOURCE = [==[
local _APEX_AD_CONNS = {}
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local Workspace = game:GetService("Workspace")
local LP = Players.LocalPlayer

local C_BORDER = Color3.fromRGB(180, 180, 180)
local C_PANEL = Color3.fromRGB(15, 15, 15)
local C_TEXT_TITLE = Color3.fromRGB(255, 255, 255)
local C_TEXT_SUB = Color3.fromRGB(200, 200, 200)
local C_INACTIVE = Color3.fromRGB(255, 80, 100)
local C_ACTIVE = Color3.fromRGB(100, 255, 120)
local C_TOGGLE_ON = Color3.fromRGB(200, 200, 200)
local C_TOGGLE_OFF = Color3.fromRGB(40, 40, 40)

local GUI_WIDTH = 250
local GUI_EXPANDED_HEIGHT = 195
local GUI_COLLAPSED_HEIGHT = 50

local ConfigFile = "AntiDie_Config.json"
local Config = { Position = {X_Scale = 0.5, X_Offset = -125, Y_Scale = 0.5, Y_Offset = -100} }

local function SaveConfig()
    if writefile then pcall(function() writefile(ConfigFile, HttpService:JSONEncode(Config)) end) end
end
local function LoadConfig()
    if isfile and isfile(ConfigFile) then
        local success, data = pcall(function() return HttpService:JSONDecode(readfile(ConfigFile)) end)
        if success and data and data.Position then Config.Position = data.Position end
    end
end
LoadConfig()

local State = { antiDieToggled = false, guiVisible = true, isCollapsed = false }
local Keys = { antiDie = Enum.KeyCode.X, guiHide = Enum.KeyCode.RightControl }

for _, name in pairs({"ApexUI", "AntiDieUI", "VioletteTPBat"}) do
    local old = game:GetService("CoreGui"):FindFirstChild(name)
    if old then old:Destroy() end
end

local gui = Instance.new("ScreenGui")
gui.Name = "ApexUI"
gui.ResetOnSpawn = false
gui.DisplayOrder = 10
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

if not pcall(function() gui.Parent = game:GetService("CoreGui") end) then
    gui.Parent = LP:WaitForChild("PlayerGui")
end

local main = Instance.new("Frame", gui)
main.Name = "Main"
main.Size = UDim2.new(0, GUI_WIDTH, 0, GUI_EXPANDED_HEIGHT)
main.Position = UDim2.new(Config.Position.X_Scale, Config.Position.X_Offset, Config.Position.Y_Scale, Config.Position.Y_Offset)
main.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
main.BackgroundTransparency = 0
main.BorderSizePixel = 0
main.Active = true
main.ClipsDescendants = true
main.ZIndex = 1
local mainCorner = Instance.new("UICorner", main)
mainCorner.CornerRadius = UDim.new(0, 16)

local bgImage = Instance.new("ImageLabel", main)
bgImage.Size = UDim2.new(1, 0, 1, 0)
bgImage.BackgroundTransparency = 1
bgImage.Image = "rbxassetid://101894744159774"
bgImage.ScaleType = Enum.ScaleType.Stretch
bgImage.ZIndex = 0
local imageCorner = Instance.new("UICorner", bgImage)
imageCorner.CornerRadius = UDim.new(0, 16)

local dragging, dragInput, dragStart, mainStart = false, nil, nil, nil
main.InputBegan:Connect(function(inp)
    if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
        dragging = true; dragStart = inp.Position; mainStart = main.Position
        inp.Changed:Connect(function()
            if inp.UserInputState == Enum.UserInputState.End then 
                dragging = false
                Config.Position = {X_Scale = main.Position.X.Scale, X_Offset = main.Position.X.Offset, Y_Scale = main.Position.Y.Scale, Y_Offset = main.Position.Y.Offset}
                SaveConfig()
            end
        end)
    end
end)
main.InputChanged:Connect(function(inp)
    if inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch then dragInput = inp end
end)
_APEX_AD_CONNS[#_APEX_AD_CONNS+1] = UIS.InputChanged:Connect(function(inp)
    if inp == dragInput and dragging then
        local dx = inp.Position.X - dragStart.X
        local dy = inp.Position.Y - dragStart.Y
        main.Position = UDim2.new(mainStart.X.Scale, mainStart.X.Offset+dx, mainStart.Y.Scale, mainStart.Y.Offset+dy)
    end
end)

local titleDot = Instance.new("Frame", main)
titleDot.Size = UDim2.new(0, 10, 0, 10)
titleDot.Position = UDim2.new(0, 16, 0, 12)
titleDot.BackgroundColor3 = C_BORDER
titleDot.BorderSizePixel = 0
titleDot.ZIndex = 5
Instance.new("UICorner", titleDot).CornerRadius = UDim.new(1, 0)

local titleLbl = Instance.new("TextLabel", main)
titleLbl.Size = UDim2.new(0, 180, 0, 18)
titleLbl.Position = UDim2.new(0, 36, 0, 6)
titleLbl.BackgroundTransparency = 1
titleLbl.Text = "APEX"
titleLbl.TextColor3 = C_TEXT_TITLE
titleLbl.Font = Enum.Font.GothamBlack
titleLbl.TextSize = 15
titleLbl.TextXAlignment = Enum.TextXAlignment.Left
titleLbl.ZIndex = 5

local subLbl = Instance.new("TextLabel", main)
subLbl.Size = UDim2.new(0, 180, 0, 14)
subLbl.Position = UDim2.new(0, 36, 0, 26)
subLbl.BackgroundTransparency = 1
subLbl.Text = "discord.gg/FZQ4RgFYw"
subLbl.TextColor3 = C_TEXT_SUB
subLbl.Font = Enum.Font.Gotham
subLbl.TextSize = 10
subLbl.TextXAlignment = Enum.TextXAlignment.Left
subLbl.ZIndex = 5

local minBtn = Instance.new("TextButton", main)
minBtn.Size = UDim2.new(0, 24, 0, 24)
minBtn.Position = UDim2.new(1, -32, 0, 10)
minBtn.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
minBtn.BackgroundTransparency = 0.5
minBtn.Text = "-"
minBtn.TextColor3 = C_TEXT_TITLE
minBtn.Font = Enum.Font.GothamBlack
minBtn.TextSize = 16
minBtn.ZIndex = 5
Instance.new("UICorner", minBtn).CornerRadius = UDim.new(0, 6)
minBtn.MouseButton1Click:Connect(function()
    State.isCollapsed = not State.isCollapsed
    local targetHeight = State.isCollapsed and GUI_COLLAPSED_HEIGHT or GUI_EXPANDED_HEIGHT
    TweenService:Create(main, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {
        Size = UDim2.new(0, GUI_WIDTH, 0, targetHeight)
    }):Play()
end)

local function CreatePanel(yPos, height)
    local p = Instance.new("Frame", main)
    p.Size = UDim2.new(1, -24, 0, height)
    p.Position = UDim2.new(0, 12, 0, yPos)
    p.BackgroundColor3 = C_PANEL
    p.BackgroundTransparency = 0.5
    p.ZIndex = 4
    Instance.new("UICorner", p).CornerRadius = UDim.new(0, 12)
    return p
end

local statusPanel = CreatePanel(62, 32)
local statusDot = Instance.new("Frame", statusPanel)
statusDot.Size = UDim2.new(0, 8, 0, 8)
statusDot.Position = UDim2.new(0, 14, 0.5, -4)
statusDot.BackgroundColor3 = C_INACTIVE
statusDot.BorderSizePixel = 0
statusDot.ZIndex = 6
Instance.new("UICorner", statusDot).CornerRadius = UDim.new(1, 0)

local statusTxt = Instance.new("TextLabel", statusPanel)
statusTxt.Size = UDim2.new(0, 100, 1, 0)
statusTxt.Position = UDim2.new(0, 30, 0, 0)
statusTxt.BackgroundTransparency = 1
statusTxt.Text = "Status"
statusTxt.TextColor3 = C_TEXT_TITLE
statusTxt.Font = Enum.Font.GothamBold
statusTxt.TextSize = 13
statusTxt.TextXAlignment = Enum.TextXAlignment.Left
statusTxt.ZIndex = 6

local statusVal = Instance.new("TextLabel", statusPanel)
statusVal.Size = UDim2.new(0, 100, 1, 0)
statusVal.Position = UDim2.new(1, -114, 0, 0)
statusVal.BackgroundTransparency = 1
statusVal.Text = "INACTIVE"
statusVal.TextColor3 = C_INACTIVE
statusVal.Font = Enum.Font.GothamBlack
statusVal.TextSize = 14
statusVal.TextXAlignment = Enum.TextXAlignment.Right
statusVal.ZIndex = 6

local diePanel = CreatePanel(102, 50)
local dieTitle = Instance.new("TextLabel", diePanel)
dieTitle.Size = UDim2.new(0, 150, 0, 18)
dieTitle.Position = UDim2.new(0, 14, 0, 6)
dieTitle.BackgroundTransparency = 1
dieTitle.Text = "Anti Die"
dieTitle.TextColor3 = C_TEXT_TITLE
dieTitle.Font = Enum.Font.GothamBlack
dieTitle.TextSize = 14
dieTitle.TextXAlignment = Enum.TextXAlignment.Left
dieTitle.ZIndex = 6

local keybindLbl = Instance.new("TextLabel", diePanel)
keybindLbl.Size = UDim2.new(0, 30, 0, 20)
keybindLbl.Position = UDim2.new(1, -100, 0.5, -10)
keybindLbl.BackgroundTransparency = 1
keybindLbl.Text = Keys.antiDie.Name
keybindLbl.TextColor3 = C_BORDER
keybindLbl.Font = Enum.Font.GothamBlack
keybindLbl.TextSize = 12
keybindLbl.ZIndex = 6

local toggleBg = Instance.new("Frame", diePanel)
toggleBg.Size = UDim2.new(0, 44, 0, 22)
toggleBg.Position = UDim2.new(1, -58, 0.5, -11)
toggleBg.BackgroundColor3 = C_TOGGLE_OFF
toggleBg.BorderSizePixel = 0
toggleBg.ZIndex = 6
Instance.new("UICorner", toggleBg).CornerRadius = UDim.new(1, 0)

local toggleDot = Instance.new("Frame", toggleBg)
toggleDot.Size = UDim2.new(0, 16, 0, 16)
toggleDot.Position = UDim2.new(0, 3, 0.5, -8)
toggleDot.BackgroundColor3 = C_TOGGLE_ON
toggleDot.BorderSizePixel = 0
toggleDot.ZIndex = 7
Instance.new("UICorner", toggleDot).CornerRadius = UDim.new(1, 0)

local btnPanel = CreatePanel(160, 32)
local mainBtn = Instance.new("TextButton", btnPanel)
mainBtn.Size = UDim2.new(1, 0, 1, 0)
mainBtn.BackgroundTransparency = 1
mainBtn.Text = ""
mainBtn.ZIndex = 6

local function updateVisuals()
    local on = State.antiDieToggled
    statusVal.Text = on and "ACTIVE" or "INACTIVE"
    statusVal.TextColor3 = on and C_ACTIVE or C_INACTIVE
    statusDot.BackgroundColor3 = on and C_ACTIVE or C_INACTIVE
    TweenService:Create(toggleDot, TweenInfo.new(0.2, Enum.EasingStyle.Back), {
        Position = on and UDim2.new(1, -21, 0.5, -8) or UDim2.new(0, 3, 0.5, -8)
    }):Play()
end

local heartConn = nil
local deathConns = {}
local charAddedConn = nil

local function protectChar(char)
    if not char then return end
    local hum = char:WaitForChild("Humanoid", 5)
    if not hum then return end

    hum.MaxHealth = math.huge
    hum.Health = math.huge

    local sc = hum.StateChanged:Connect(function(_, new)
        if not State.antiDieToggled then return end
        if new == Enum.HumanoidStateType.Dead then
            hum.Health = math.huge
            hum:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
        end
    end)
    table.insert(deathConns, sc)

    hum:SetStateEnabled(Enum.HumanoidStateType.Dead, false)

    local hc = hum:GetPropertyChangedSignal("Health"):Connect(function()
        if not State.antiDieToggled then return end
        if hum.Health < hum.MaxHealth then
            hum.Health = math.huge
        end
    end)
    table.insert(deathConns, hc)

    if heartConn then heartConn:Disconnect() end
    heartConn = RunService.Heartbeat:Connect(function()
        if not State.antiDieToggled then return end
        if hum and hum.Parent and hum.Health < hum.MaxHealth then
            hum.Health = math.huge
        end
    end)
end

local function startProtect()
    for _, c in ipairs(deathConns) do pcall(function() c:Disconnect() end) end
    deathConns = {}
    if heartConn then heartConn:Disconnect(); heartConn = nil end
    if charAddedConn then charAddedConn:Disconnect(); charAddedConn = nil end

    local char = LP.Character
    protectChar(char)

    charAddedConn = LP.CharacterAdded:Connect(function(c)
        if not State.antiDieToggled then return end
        task.wait(0.1)
        for _, c2 in ipairs(deathConns) do pcall(function() c2:Disconnect() end) end
        deathConns = {}
        protectChar(c)
    end)
end

local function stopProtect()
    for _, c in ipairs(deathConns) do pcall(function() c:Disconnect() end) end
    deathConns = {}
    if heartConn then heartConn:Disconnect(); heartConn = nil end
    if charAddedConn then charAddedConn:Disconnect(); charAddedConn = nil end

    local char = LP.Character
    if char then
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum then
            hum:SetStateEnabled(Enum.HumanoidStateType.Dead, true)
            hum.MaxHealth = 100
            hum.Health = 100
        end
    end
end

mainBtn.MouseButton1Click:Connect(function()
    State.antiDieToggled = not State.antiDieToggled
    if State.antiDieToggled then startProtect() else stopProtect() end
    updateVisuals()
end)

local invisibleToggleBtn = Instance.new("TextButton", diePanel)
invisibleToggleBtn.Size = UDim2.new(0, 50, 1, 0)
invisibleToggleBtn.Position = UDim2.new(1, -65, 0, 0)
invisibleToggleBtn.BackgroundTransparency = 1
invisibleToggleBtn.Text = ""
invisibleToggleBtn.ZIndex = 10
invisibleToggleBtn.MouseButton1Click:Connect(function()
    State.antiDieToggled = not State.antiDieToggled
    if State.antiDieToggled then startProtect() else stopProtect() end
    updateVisuals()
end)

local kListening = false
local kConn = nil
local invisibleKeyBtn = Instance.new("TextButton", diePanel)
invisibleKeyBtn.Size = UDim2.new(0, 40, 1, 0)
invisibleKeyBtn.Position = UDim2.new(1, -110, 0, 0)
invisibleKeyBtn.BackgroundTransparency = 1
invisibleKeyBtn.Text = ""
invisibleKeyBtn.ZIndex = 10
invisibleKeyBtn.MouseButton1Click:Connect(function()
    if kListening then return end
    kListening = true
    keybindLbl.Text = "..."
    kConn = UIS.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.Keyboard then
            Keys.antiDie = inp.KeyCode
            keybindLbl.Text = inp.KeyCode.Name
            kListening = false
            kConn:Disconnect()
        end
    end)
end)

_APEX_AD_CONNS[#_APEX_AD_CONNS+1] = UIS.InputBegan:Connect(function(inp, gp)
    if gp then return end
    if inp.UserInputType == Enum.UserInputType.Keyboard then
        if inp.KeyCode == Keys.antiDie and not kListening then
            State.antiDieToggled = not State.antiDieToggled
            if State.antiDieToggled then startProtect() else stopProtect() end
            updateVisuals()
        elseif inp.KeyCode == Keys.guiHide then
            State.guiVisible = not State.guiVisible
            main.Visible = State.guiVisible
        end
    end
end)

updateVisuals()

_G.APEX_AntiDieController = {
    Stop = function()
        State.antiDieToggled = false
        pcall(stopProtect)
        pcall(function() if kConn then kConn:Disconnect() end end)
        for _, c in ipairs(_APEX_AD_CONNS) do pcall(function() c:Disconnect() end) end
        pcall(function() gui:Destroy() end)
    end,
    Show = function()
        State.guiVisible = true
        pcall(function() gui.Enabled = true; main.Visible = true end)
    end
}
]==]

local function APEX_SetAntiDie(enabled)
    if enabled then
        local existingGui = CoreGui:FindFirstChild("ApexUI")
        local controller = _G.APEX_AntiDieController
        if existingGui and controller and controller.Show then
            pcall(controller.Show)
            return true
        end
        _G.APEX_AntiDieController = nil
        local loaderFn = loadstring or load
        if type(loaderFn) ~= "function" then
            warn("[APEX] loadstring/load is unavailable; Anti Die cannot start.")
            return false
        end
        local ok, err = pcall(function()
            local fn, compileErr = loaderFn(APEX_ANTIDIE_SOURCE, "APEX_AntiDie_Embedded")
            if type(fn) ~= "function" then error(compileErr or "Embedded Anti Die source did not compile") end
            fn()
        end)
        if not ok then
            warn("[APEX] Anti Die error: " .. tostring(err))
            return false
        end
        return true
    else
        local controller = _G.APEX_AntiDieController
        if controller and controller.Stop then
            pcall(controller.Stop)
        end
        _G.APEX_AntiDieController = nil
        return true
    end
end

local _adRow, _adVisual = toggleRow(Movement, "Anti Die", false, 21)
local _adEnabled = false
local _adButton = _adRow and _adRow:FindFirstChild("ToggleButton")
if _adButton then
    _adButton.Activated:Connect(function()
        local _next = not _adEnabled
        local _ok = APEX_SetAntiDie(_next)
        _adEnabled = _ok and _next or false
        if _adVisual then _adVisual(_adEnabled) end
    end)
end
end
-- ===== END ANTI DIE =====
refreshSpeedModeRows()
task.wait()
Combat = pages.COMBAT
section(Combat, "AUTO STEAL", 1)
_aceRow, setAutoStealVisual = toggleRow(Combat, "Auto Steal", autoStealEnabled, 2)
do
_aceBtn = _aceRow and _aceRow:FindFirstChild("ToggleButton")
if _aceBtn then
_aceBtn.Size = UDim2.new(0, 54, 1, 0)
_aceBtn.Position = UDim2.new(1, -54, 0, 0)
_aceBtn.Activated:Connect(function()
autoStealEnabled = not autoStealEnabled
if setAutoStealVisual then
setAutoStealVisual(autoStealEnabled)
end
if _G.AdaptAutoStealSync then _G.AdaptAutoStealSync() end
do end
end)
end
end
_G.AdaptStealArrow = Instance.new("TextButton")
_G.AdaptStealArrow.Name = "ArrowButton"
_G.AdaptStealArrow.BackgroundColor3 = Color3.fromRGB(8, 8, 12)
_G.AdaptStealArrow.BackgroundTransparency = 0.5
_G.AdaptStealArrow.BorderSizePixel = 0
_G.AdaptStealArrow.Text = "▼"
_G.AdaptStealArrow.TextColor3 = COLORS.white
_G.AdaptStealArrow.TextSize = 18
_G.AdaptStealArrow.Font = Enum.Font.GothamBlack
_G.AdaptStealArrow.AutoButtonColor = false
_G.AdaptStealArrow.Size = UDim2.new(0, 38, 0, 26)
_G.AdaptStealArrow.Position = UDim2.new(1, -100, 0.5, -13)
_G.AdaptStealArrow.ZIndex = 20
_G.AdaptStealArrow.Parent = _aceRow
corner(_G.AdaptStealArrow, 7)
stroke(_G.AdaptStealArrow, COLORS.strokeSoft, 1.2, 0.25)
_G.AdaptStealSelector = autoStealSelectorRow(Combat, 2.1)
_G.AdaptStealSelector.Visible = false
_G.AdaptStealSelector.Size = UDim2.new(1, -4, 0, 0)
_G.AdaptStealExpanded = false
_G.AdaptStealArrow.MouseButton1Click:Connect(function()
_G.AdaptStealExpanded = not _G.AdaptStealExpanded
if _G.AdaptStealExpanded then
_G.AdaptStealSelector.Visible = true
tween(_G.AdaptStealSelector, {Size = UDim2.new(1, -4, 0, 42)}, 0.2)
tween(_G.AdaptStealArrow, {Rotation = 180}, 0.15)
else
tween(_G.AdaptStealArrow, {Rotation = 0}, 0.15)
tween(_G.AdaptStealSelector, {Size = UDim2.new(1, -4, 0, 0)}, 0.2)
task.delay(0.2, function()
if not _G.AdaptStealExpanded then
_G.AdaptStealSelector.Visible = false
end
end)
end
end)
_, radiusBox = textboxRow(Combat, "Radius", tostring(autoStealRadius), 3)
autoStealRadiusBox = radiusBox
radiusBox.FocusLost:Connect(function()
local v = tonumber(radiusBox.Text)
if v and v > 0 and v <= 500 then
autoStealRadius = v
if selectedStealMode == "Auto Steal V3" then
    _G.AdaptStealRadii = _G.AdaptStealRadii or {}
    _G.AdaptStealRadii["Auto Steal V3"] = v
end
end
_G.AdaptStealRadii = _G.AdaptStealRadii or {Normal = 62, Semi = 9}
_G.AdaptStealRadii[selectedStealMode] = autoStealRadius
radiusBox.Text = tostring(autoStealRadius)
if _G.AdaptNormalAutoStealSetRadius then _G.AdaptNormalAutoStealSetRadius(_G.AdaptStealRadii.Normal or 62) end
if _G.AdaptSemiAutoStealSetRadius then _G.AdaptSemiAutoStealSetRadius(_G.AdaptStealRadii.Semi or 9) end
if _G.AdaptAutoStealSync then _G.AdaptAutoStealSync() end
if saveAdaptConfig then
    pcall(saveAdaptConfig)
end
do end
end)
local aimbotMainRow, _, aimbotArrow = aimbotModeButtonRow(Combat, 5)
local aimbotSelector = _G.AdaptAimbotSelectorRow(Combat, 5.1)
aimbotSelector.Visible = false
aimbotSelector.Size = UDim2.new(1, -4, 0, 0)
local aimbotExpanded = false
if aimbotArrow then
aimbotArrow.MouseButton1Click:Connect(function()
aimbotExpanded = not aimbotExpanded
if aimbotExpanded then
aimbotSelector.Visible = true
tween(aimbotSelector, {Size = UDim2.new(1, -4, 0, 42)}, 0.2)
tween(aimbotArrow, {Rotation = 180}, 0.15)
else
tween(aimbotArrow, {Rotation = 0}, 0.15)
tween(aimbotSelector, {Size = UDim2.new(1, -4, 0, 0)}, 0.2)
task.delay(0.2, function()
if not aimbotExpanded then
aimbotSelector.Visible = false
end
end)
end
end)
end
if _G.AdaptRefreshAimbotVisual then
_G.AdaptRefreshAimbotVisual()
end
_G.AdaptNormalAutoSwingRow, _G.AdaptNormalAutoSwingSetVisual, _G.AdaptNormalAutoSwingBtn = _G.AdaptActionToggleRow(Combat, "Auto Swing", autoSwingEnabled, 7)
do
if _G.AdaptNormalAutoSwingBtn then
_G.AdaptNormalAutoSwingBtn.MouseButton1Click:Connect(function()
if _G.AdaptAutoSwingClickBusy then return end
_G.AdaptAutoSwingClickBusy = true
autoSwingEnabled = not autoSwingEnabled
if _G.AdaptNormalAutoSwingSetVisual then _G.AdaptNormalAutoSwingSetVisual(autoSwingEnabled) end
do end
task.delay(0.12, function() _G.AdaptAutoSwingClickBusy = false end)
end)
end
end
_G.AdaptMirrorTPDownRow, _G.AdaptMirrorTPDownSetVisual, _G.AdaptMirrorTPDownBtn = _G.AdaptActionToggleRow(Combat, "Mirror TP Down (Recommended)", mirrorTPDownEnabled, 7.1)
local mirrorTPDownLabel = _G.AdaptMirrorTPDownRow and _G.AdaptMirrorTPDownRow:FindFirstChild("Label")
if mirrorTPDownLabel then mirrorTPDownLabel.TextSize = 10 end
if _G.AdaptMirrorTPDownBtn then
_G.AdaptMirrorTPDownBtn.MouseButton1Click:Connect(function()
if _G.AdaptMirrorTPDownClickBusy then return end
_G.AdaptMirrorTPDownClickBusy = true
_G.AdaptSetMirrorTPDown(not mirrorTPDownEnabled)
do end
task.delay(0.12, function() _G.AdaptMirrorTPDownClickBusy = false end)
end)
end
aimbotSpeedRow, aimbotSpeedBox = textboxRow(Combat, "Normal Aimbot Speed", tostring(AIMBOT_SPEED), 8)
_G.AdaptAimbotSpeedBox = aimbotSpeedBox
aimbotSpeedLabel = aimbotSpeedRow and aimbotSpeedRow:FindFirstChild("Label")
refreshAimbotModeLabels()
aimbotSpeedBox.FocusLost:Connect(function()
local v = tonumber(aimbotSpeedBox.Text)
if v and v > 0 and v <= 250 then
_G.AdaptSetSelectedAimbotSpeedValues(v, nil)
end
if _G.AdaptRefreshAimbotSpeedBoxes then _G.AdaptRefreshAimbotSpeedBoxes() else aimbotSpeedBox.Text = tostring(AIMBOT_SPEED) end
do end
end)
laggerAimbotSpeedRow, laggerAimbotSpeedBox = textboxRow(Combat, "Normal Lagger Aimbot Speed", tostring(LAGGER_AIMBOT_SPEED), 9)
_G.AdaptLaggerAimbotSpeedBox = laggerAimbotSpeedBox
laggerAimbotSpeedLabel = laggerAimbotSpeedRow and laggerAimbotSpeedRow:FindFirstChild("Label")
refreshAimbotModeLabels()
if _G.AdaptRefreshAimbotSpeedBoxes then _G.AdaptRefreshAimbotSpeedBoxes() end
laggerAimbotSpeedBox.FocusLost:Connect(function()
local v = tonumber(laggerAimbotSpeedBox.Text)
if v and v > 0 and v <= 250 then
_G.AdaptSetSelectedAimbotSpeedValues(nil, v)
end
if _G.AdaptRefreshAimbotSpeedBoxes then _G.AdaptRefreshAimbotSpeedBoxes() else laggerAimbotSpeedBox.Text = tostring(LAGGER_AIMBOT_SPEED) end
do end
end)
_, _G.AdaptBodyLockVisual = toggleRow(Combat, "Body Lock", _G.AdaptBodyLockEnabled, 6.5)
_G.AdaptBodyLockMainRow = Combat:FindFirstChild("Body Lock")
_G.AdaptBodyLockToggleBtn = _G.AdaptBodyLockMainRow and _G.AdaptBodyLockMainRow:FindFirstChild("ToggleButton")
if _G.AdaptBodyLockToggleBtn then
_G.AdaptBodyLockToggleBtn.Size = UDim2.new(0, 54, 1, 0)
_G.AdaptBodyLockToggleBtn.Position = UDim2.new(1, -54, 0, 0)
end
_G.AdaptBodyLockArrow = Instance.new("TextButton")
_G.AdaptBodyLockArrow.Name = "ArrowButton"
_G.AdaptBodyLockArrow.BackgroundColor3 = Color3.fromRGB(8, 8, 12)
_G.AdaptBodyLockArrow.BackgroundTransparency = 0.5
_G.AdaptBodyLockArrow.BorderSizePixel = 0
_G.AdaptBodyLockArrow.Text = "▼"
_G.AdaptBodyLockArrow.TextColor3 = COLORS.white
_G.AdaptBodyLockArrow.TextSize = 18
_G.AdaptBodyLockArrow.Font = Enum.Font.GothamBlack
_G.AdaptBodyLockArrow.AutoButtonColor = false
_G.AdaptBodyLockArrow.Size = UDim2.new(0, 38, 0, 26)
_G.AdaptBodyLockArrow.Position = UDim2.new(1, -100, 0.5, -13)
_G.AdaptBodyLockArrow.ZIndex = 20
_G.AdaptBodyLockArrow.Parent = _G.AdaptBodyLockMainRow
corner(_G.AdaptBodyLockArrow, 7)
stroke(_G.AdaptBodyLockArrow, COLORS.strokeSoft, 1.2, 0.25)
_G.AdaptBodyLockSettings = baseRow(Combat, "", 6.6)
_G.AdaptBodyLockSettings.Visible = false
_G.AdaptBodyLockSettings.Size = UDim2.new(1, -4, 0, 0)
_G.AdaptBodyLockSettings.ClipsDescendants = true
_G.AdaptBodyLockRadiusLabel = Instance.new("TextLabel")
_G.AdaptBodyLockRadiusLabel.BackgroundTransparency = 1
_G.AdaptBodyLockRadiusLabel.Text = "RADIUS"
_G.AdaptBodyLockRadiusLabel.TextColor3 = COLORS.white
_G.AdaptBodyLockRadiusLabel.TextSize = 10
_G.AdaptBodyLockRadiusLabel.Font = Enum.Font.GothamMedium
_G.AdaptBodyLockRadiusLabel.TextXAlignment = Enum.TextXAlignment.Left
_G.AdaptBodyLockRadiusLabel.Size = UDim2.new(0.45, 0, 1, 0)
_G.AdaptBodyLockRadiusLabel.Position = UDim2.new(0, 12, 0, 0)
_G.AdaptBodyLockRadiusLabel.ZIndex = 7
_G.AdaptBodyLockRadiusLabel.Parent = _G.AdaptBodyLockSettings
_G.AdaptBodyLockRadiusBox = Instance.new("TextBox")
_G.AdaptBodyLockRadiusBox.BackgroundColor3 = Color3.fromRGB(8, 8, 12)
_G.AdaptBodyLockRadiusBox.BackgroundTransparency = 0.5
_G.AdaptBodyLockRadiusBox.Text = tostring(_G.AdaptBodyLockRadius)
_G.AdaptBodyLockRadiusBox.TextColor3 = COLORS.white
_G.AdaptBodyLockRadiusBox.TextSize = 11
_G.AdaptBodyLockRadiusBox.Font = Enum.Font.GothamMedium
_G.AdaptBodyLockRadiusBox.ClearTextOnFocus = false
_G.AdaptBodyLockRadiusBox.Size = UDim2.new(0, 76, 0, 28)
_G.AdaptBodyLockRadiusBox.Position = UDim2.new(1, -88, 0.5, -14)
_G.AdaptBodyLockRadiusBox.BorderSizePixel = 0
_G.AdaptBodyLockRadiusBox.ZIndex = 7
_G.AdaptBodyLockRadiusBox.Parent = _G.AdaptBodyLockSettings
corner(_G.AdaptBodyLockRadiusBox, 7)
stroke(_G.AdaptBodyLockRadiusBox, COLORS.strokeSoft, 1, 0.35)
_G.AdaptBodyLockRadiusBox.FocusLost:Connect(function()
local n = tonumber(_G.AdaptBodyLockRadiusBox.Text)
if n then
_G.AdaptBodyLockRadius = math.clamp(n, 5, 200)
end
_G.AdaptBodyLockRadiusBox.Text = tostring(_G.AdaptBodyLockRadius)
end)
_G.AdaptBodyLockExpanded = false
_G.AdaptBodyLockArrow.MouseButton1Click:Connect(function()
_G.AdaptBodyLockExpanded = not _G.AdaptBodyLockExpanded
if _G.AdaptBodyLockExpanded then
_G.AdaptBodyLockArrow.Text = "▲"
_G.AdaptBodyLockSettings.Visible = true
tween(_G.AdaptBodyLockSettings, {Size = UDim2.new(1, -4, 0, 42)}, 0.2)
else
_G.AdaptBodyLockArrow.Text = "▼"
tween(_G.AdaptBodyLockSettings, {Size = UDim2.new(1, -4, 0, 0)}, 0.2)
task.delay(0.2, function()
if not _G.AdaptBodyLockExpanded and _G.AdaptBodyLockSettings then
_G.AdaptBodyLockSettings.Visible = false
end
end)
end
end)
_G.AdaptBodyLockButton = _G.AdaptBodyLockToggleBtn
if _G.AdaptBodyLockButton then
_G.AdaptBodyLockButton.Activated:Connect(function()
_G.AdaptSetBodyLock(not _G.AdaptBodyLockEnabled)
if _G.AdaptBodyLockVisual then
_G.AdaptBodyLockVisual(_G.AdaptBodyLockEnabled)
end
end)
end
task.defer(function()
task.wait(0.5)
if _G.AdaptBodyLockEnabled then
_G.AdaptStartBodyLock()
end
if _G.AdaptBodyLockVisual then
_G.AdaptBodyLockVisual(_G.AdaptBodyLockEnabled)
end
end)
section(Combat, "TP BAT", 10)
_G.AdaptAntiDesyncAutoSwingRow, _G.AdaptAntiDesyncAutoSwingSetVisual, _G.AdaptAntiDesyncAutoSwingBtn = _G.AdaptActionToggleRow(Combat, "Auto Swing", antiDesyncAutoSwingEnabled, 11)
do
if _G.AdaptAntiDesyncAutoSwingBtn then
_G.AdaptAntiDesyncAutoSwingBtn.MouseButton1Click:Connect(function()
if _G.AdaptAntiDesyncAutoSwingClickBusy then return end
_G.AdaptAntiDesyncAutoSwingClickBusy = true
antiDesyncAutoSwingEnabled = not antiDesyncAutoSwingEnabled
if _G.AdaptAntiDesyncAutoSwingSetVisual then _G.AdaptAntiDesyncAutoSwingSetVisual(antiDesyncAutoSwingEnabled) end
do end
task.delay(0.12, function() _G.AdaptAntiDesyncAutoSwingClickBusy = false end)
end)
end
end
_G.AdaptAntiDesyncSetVisual = function(_) end
section(Combat, "COUNTERS", 13)
_aceRow, setBatCounterVisual = _G.AdaptActionToggleRow(Combat, "Bat Counter", batCounterEnabled, 14)
do
_aceBtn = _aceRow and _aceRow:FindFirstChild("ToggleButton")
if _aceBtn then
_aceBtn.Activated:Connect(function()
batCounterEnabled = not batCounterEnabled
if setBatCounterVisual then
setBatCounterVisual(batCounterEnabled)
end
if batCounterEnabled then
if _G.AdaptStartBatCounter then _G.AdaptStartBatCounter() end
else
if _G.AdaptStopBatCounter then _G.AdaptStopBatCounter() end
end
do end
end)
end
end
_aceRow, setMedCounterVisual = _G.AdaptActionToggleRow(Combat, "Med Counter", medCounterEnabled, 15)
do
_aceBtn = _aceRow and _aceRow:FindFirstChild("ToggleButton")
if _aceBtn then
_aceBtn.Activated:Connect(function()
medCounterEnabled = not medCounterEnabled
if setMedCounterVisual then
setMedCounterVisual(medCounterEnabled)
end
if medCounterEnabled then
if _G.AdaptStartMedCounter then _G.AdaptStartMedCounter(LP.Character) end
else
if _G.AdaptStopMedCounter then _G.AdaptStopMedCounter() end
end
do end
end)
end
end
_aceRow, _G.AdaptSetNoPlayerCollisionVisual = _G.AdaptActionToggleRow(Combat, "No Player Collision", _G.AdaptNoPlayerCollisionEnabled, 16)
do
_aceBtn = _aceRow and _aceRow:FindFirstChild("ToggleButton")
if _aceBtn then
_aceBtn.Activated:Connect(function()
_G.AdaptNoPlayerCollisionEnabled = not _G.AdaptNoPlayerCollisionEnabled
if _G.AdaptSetNoPlayerCollisionVisual then _G.AdaptSetNoPlayerCollisionVisual(_G.AdaptNoPlayerCollisionEnabled) end
if _G.AdaptNoPlayerCollisionEnabled then
if enableNoPlayerCollision then enableNoPlayerCollision() end
else
if disableNoPlayerCollision then disableNoPlayerCollision() end
end
do end
end)
end
end
_aceRow, setSafeModeVisual = _G.AdaptActionToggleRow(Combat, "Safe Mode", antiKickEnabled, 17)
do
_aceBtn = _aceRow and _aceRow:FindFirstChild("ToggleButton")
if _aceBtn then
_aceBtn.Activated:Connect(function()
antiKickEnabled = not antiKickEnabled
if setSafeModeVisual then setSafeModeVisual(antiKickEnabled) end
if antiKickEnabled and _G.AdaptSafeModeForceStop then _G.AdaptSafeModeForceStop("SAFE MODE") end
do end
end)
end
end
_, _G.AdaptAntiResetVisual = toggleRow(Combat, "Anti Die", _G.AdaptAntiResetEnabled, 18)
_G.AdaptAntiResetRow = Combat:FindFirstChild("Anti Die")
_G.AdaptAntiResetButton = _G.AdaptAntiResetRow and _G.AdaptAntiResetRow:FindFirstChild("ToggleButton")
if _G.AdaptAntiResetButton then
_G.AdaptAntiResetButton.Activated:Connect(function()
_G.AdaptSetAntiReset(not _G.AdaptAntiResetEnabled)
if _G.AdaptAntiResetVisual then _G.AdaptAntiResetVisual(_G.AdaptAntiResetEnabled == true) end
do end
end)
end
_G.AdaptDropModeMainRow = baseRow(Combat, "Drop", 18.5)
do
local _dropLbl = _G.AdaptDropModeMainRow and _G.AdaptDropModeMainRow:FindFirstChild("Label")
if _dropLbl then
    _dropLbl.TextXAlignment = Enum.TextXAlignment.Center
    _dropLbl.AnchorPoint = Vector2.new(0.5, 0)
    _dropLbl.Position = UDim2.new(0.5, -14, 0, 0)
    _dropLbl.Size = UDim2.new(0, 64, 1, 0)
end
end
_G.AdaptDropAction = Instance.new("TextButton")
_G.AdaptDropAction.Name = "DropAction"
_G.AdaptDropAction.BackgroundTransparency = 1
_G.AdaptDropAction.Text = ""
_G.AdaptDropAction.AutoButtonColor = false
_G.AdaptDropAction.Size = UDim2.new(1, -50, 1, 0)
_G.AdaptDropAction.Position = UDim2.new(0, 0, 0, 0)
_G.AdaptDropAction.ZIndex = 15
_G.AdaptDropAction.Parent = _G.AdaptDropModeMainRow
_G.AdaptDropArrow = Instance.new("TextButton")
_G.AdaptDropArrow.Name = "ArrowButton"
_G.AdaptDropArrow.BackgroundColor3 = Color3.fromRGB(8,8,12)
_G.AdaptDropArrow.BackgroundTransparency = 0.5
_G.AdaptDropArrow.BorderSizePixel = 0
_G.AdaptDropArrow.Text = "▼"
_G.AdaptDropArrow.TextColor3 = COLORS.white
_G.AdaptDropArrow.TextSize = 18
_G.AdaptDropArrow.Font = Enum.Font.GothamBlack
_G.AdaptDropArrow.AutoButtonColor = false
_G.AdaptDropArrow.Size = UDim2.new(0,38,0,26)
_G.AdaptDropArrow.Position = UDim2.new(0.5, 24, 0.5, -13)
_G.AdaptDropArrow.ZIndex = 20
_G.AdaptDropArrow.Parent = _G.AdaptDropModeMainRow
corner(_G.AdaptDropArrow, 7)
stroke(_G.AdaptDropArrow, COLORS.strokeSoft, 1.2, 0.25)
_G.AdaptDropSelector = dropModeSelectorRow(Combat, 18.6)
_G.AdaptDropSelector.Visible = false
_G.AdaptDropSelector.Size = UDim2.new(1,-4,0,0)
_G.AdaptDropExpanded = false
_G.AdaptDropAction.MouseButton1Click:Connect(function()
pcall(runDrop)
end)
_G.AdaptDropArrow.MouseButton1Click:Connect(function()
tween(_G.AdaptDropArrow, {
BackgroundTransparency = 0.02,
TextColor3 = Color3.fromRGB(255,255,255)
}, 0.08)
task.delay(0.09, function()
if _G.AdaptDropArrow then
tween(_G.AdaptDropArrow, {
BackgroundTransparency = 0.5
}, 0.12)
end
end)
_G.AdaptDropExpanded = not _G.AdaptDropExpanded
if _G.AdaptDropExpanded then
_G.AdaptDropArrow.Text = "▲"
_G.AdaptDropSelector.Visible = true
tween(_G.AdaptDropSelector, {Size = UDim2.new(1,-4,0,42)}, 0.2)
else
_G.AdaptDropArrow.Text = "▼"
tween(_G.AdaptDropSelector, {Size = UDim2.new(1,-4,0,0)}, 0.2)
task.delay(0.2, function()
if not _G.AdaptDropExpanded and _G.AdaptDropSelector then
_G.AdaptDropSelector.Visible = false
end
end)
end
end)
_, _G.AdaptAntiVoidVisual = toggleRow(Combat, "Anti Void", _G.AdaptAntiVoidEnabled, 19)
_G.AdaptAntiVoidRow = Combat:FindFirstChild("Anti Void")
_G.AdaptAntiVoidButton = _G.AdaptAntiVoidRow and _G.AdaptAntiVoidRow:FindFirstChild("ToggleButton")
if _G.AdaptAntiVoidButton then
_G.AdaptAntiVoidButton.Activated:Connect(function()
_G.AdaptAntiVoidSet(not _G.AdaptAntiVoidEnabled)
if _G.AdaptAntiVoidVisual then _G.AdaptAntiVoidVisual(_G.AdaptAntiVoidEnabled == true) end
do end
end)
end
_aceRow, setAutoResetOnMedVisual = toggleRow(Combat, "Auto Reset On Med Fling", autoResetOnMedEnabled, 18)
do
_aceBtn = _aceRow and _aceRow:FindFirstChild("ToggleButton")
if _aceBtn then
_aceBtn.Activated:Connect(function()
if _G.AdaptSetAutoResetOnMed then
_G.AdaptSetAutoResetOnMed(not autoResetOnMedEnabled)
else
autoResetOnMedEnabled = not autoResetOnMedEnabled
if setAutoResetOnMedVisual then setAutoResetOnMedVisual(autoResetOnMedEnabled) end
do end
end
end)
end
end
section(Movement, "AUTO PLAY", 100)
do
    local duelModeRow = baseRow(Movement, "Duel Mode", 101)
    duelModeRow.Size = UDim2.new(1,-4,0,42)
    local lbl = duelModeRow:FindFirstChild("Label")
    if lbl then
        lbl.Text = "Duel Mode"
        lbl.Size = UDim2.new(0.35,0,1,0)
    end
    local halfBtn = Instance.new("TextButton")
    halfBtn.Name = "HalfButton"
    halfBtn.Size = UDim2.new(0,58,0,28)
    halfBtn.Position = UDim2.new(1,-134,0.5,-14)
    halfBtn.BackgroundTransparency = 1
    halfBtn.BorderSizePixel = 0
    halfBtn.Text = "HALF"
    halfBtn.Font = Enum.Font.GothamMedium
    halfBtn.TextSize = 10
    halfBtn.ZIndex = 20
    halfBtn.Parent = duelModeRow
    corner(halfBtn,6)
    stroke(halfBtn,COLORS.strokeSoft,1,0.45)
    local fullBtn = Instance.new("TextButton")
    fullBtn.Name = "FullButton"
    fullBtn.Size = UDim2.new(0,58,0,28)
    fullBtn.Position = UDim2.new(1,-70,0.5,-14)
    fullBtn.BackgroundTransparency = 1
    fullBtn.BorderSizePixel = 0
    fullBtn.Text = "FULL"
    fullBtn.Font = Enum.Font.GothamMedium
    fullBtn.TextSize = 10
    fullBtn.ZIndex = 20
    fullBtn.Parent = duelModeRow
    corner(fullBtn,6)
    stroke(fullBtn,COLORS.strokeSoft,1,0.45)
    local function refreshDuelBtns()
        halfBtn.TextColor3 = (_G.AdaptDuelMode == "half")
            and Color3.fromRGB(255,255,255)
            or Color3.fromRGB(140,140,140)
        fullBtn.TextColor3 = (_G.AdaptDuelMode == "full")
            and Color3.fromRGB(255,255,255)
            or Color3.fromRGB(140,140,140)
        if _G.AdaptAutoMoveCarrySpeedBox then
            local row = _G.AdaptAutoMoveCarrySpeedBox.Parent
            if row then
                row.Visible = (_G.AdaptDuelMode == "full")
            end
        end
    end
    _G.AdaptRefreshDuelModeButtons = refreshDuelBtns
    halfBtn.MouseButton1Click:Connect(function()
        _G.AdaptDuelMode = "half"
        refreshDuelBtns()
        if saveAdaptConfig then pcall(saveAdaptConfig) end
    end)
    fullBtn.MouseButton1Click:Connect(function()
        _G.AdaptDuelMode = "full"
        refreshDuelBtns()
        if saveAdaptConfig then pcall(saveAdaptConfig) end
    end)
    refreshDuelBtns()
end
task.wait()
MenuCustomize = pages.MENU
task.wait()
Keybinds = pages.KEYBINDS
section(Keybinds, "MOVEMENT KEYBINDS", 1)
speedKeybindRow(Keybinds, "Speed Key", "SpeedToggle", 2)
speedKeybindRow(Keybinds, "Lagger Mode Key", "LaggerToggle", 3)
tpDownKeybindRow(Keybinds, 4)
speedKeybindRow(Keybinds, "Drop Brainrot", "DropBrainrot", 5)
section(Keybinds, "COMBAT KEYBINDS", 6)
aimbotKeybindRow = speedKeybindRow(Keybinds, "Normal Aimbot", "Aimbot", 7)
combatAimbotKeybindLabel = aimbotKeybindRow and aimbotKeybindRow:FindFirstChild("Label")
refreshAimbotModeLabels()
speedKeybindRow(Keybinds, "TP BAT", "AntiDesyncAimbot", 8)
speedKeybindRow(Keybinds, "Auto Left", "AutoLeft", 9)
speedKeybindRow(Keybinds, "Auto Right", "AutoRight", 10)
do
THEME_ACCENT = THEME_ACCENT or Color3.fromRGB(230, 230, 230)
THEME_ACCENT_DIM = THEME_ACCENT_DIM or Color3.fromRGB(145, 145, 145)
PlayerESP = PlayerESP or {enabled=false, playerData={}, conns={}, discordText="discord.gg/FZQ4RgFYw"}
BoxedESPOptions = BoxedESPOptions or {box=false, tracer=false}
BoxedESPData = BoxedESPData or {}
BoxedESPConn = BoxedESPConn or nil
stretchRezConn = stretchRezConn or nil
antiLagDescConn = antiLagDescConn or nil
noCamCollisionConn = noCamCollisionConn or nil
noCamCollisionParts = noCamCollisionParts or {}
_aceNukeConns = _aceNukeConns or {}
_aceNukeOn = _aceNukeOn or false
_aceCustomFontOrig = _aceCustomFontOrig or {}
_aceCustomFontConn = _aceCustomFontConn or nil
_aceCustomFont = _aceCustomFont or nil
function startPlayerESP()
if PlayerESP.enabled then return end
PlayerESP.enabled = true
function cleanup(plr)
local d=PlayerESP.playerData[plr]; if not d then return end
pcall(function() if d.highlight then d.highlight:Destroy() end end)
pcall(function() if d.billboard then d.billboard:Destroy() end end)
if d.conns then for _,c in ipairs(d.conns) do pcall(function() c:Disconnect() end) end end
PlayerESP.playerData[plr]=nil
end
function setup(plr,char)
if not PlayerESP.enabled or plr==LP then return end
cleanup(plr)
local hrp=char and (char:FindFirstChild("HumanoidRootPart") or char:WaitForChild("HumanoidRootPart",5))
local head=char and (char:FindFirstChild("Head") or char:WaitForChild("Head",5))
if not hrp or not head then return end
local hl=Instance.new("Highlight")
hl.Name="ApexESP"; hl.Adornee=char; hl.FillColor=(_G.AdaptThemeColors and _G.AdaptThemeColors[_G.AdaptThemeName]) or THEME_ACCENT; hl.FillTransparency=0.72
hl.OutlineColor=(_G.AdaptThemeColors and _G.AdaptThemeColors[_G.AdaptThemeName]) or THEME_ACCENT; hl.OutlineTransparency=0; hl.DepthMode=Enum.HighlightDepthMode.AlwaysOnTop; hl.Parent=char
local bb=Instance.new("BillboardGui")
bb.Name="ApexESPTag"; bb.Adornee=head; bb.Size=UDim2.new(0,170,0,42); bb.StudsOffset=Vector3.new(0,2.8,0); bb.AlwaysOnTop=true; bb.LightInfluence=0; bb.Parent=head
local box=Instance.new("Frame",bb); box.Size=UDim2.new(1,0,1,0); box.BackgroundTransparency=1; box.BorderSizePixel=0
Instance.new("UICorner",box).CornerRadius=UDim.new(0,9)
local n=Instance.new("TextLabel",box); n.Size=UDim2.new(1,-8,0,19); n.Position=UDim2.new(0,4,0,1); n.BackgroundTransparency=1; n.TextColor3=Color3.fromRGB(255,255,255); n.TextStrokeColor3=Color3.fromRGB(0,0,0); n.Font=Enum.Font.GothamBlack; n.TextSize=13; n.TextStrokeTransparency=0.08
local sub=Instance.new("TextLabel",box); sub.Size=UDim2.new(1,-8,0,17); sub.Position=UDim2.new(0,4,0,19); sub.BackgroundTransparency=1; sub.TextColor3=Color3.fromRGB(255,255,255); sub.TextStrokeColor3=Color3.fromRGB(0,0,0); sub.Font=Enum.Font.GothamBlack; sub.TextSize=11; sub.TextStrokeTransparency=0.08
local conn=RunService.Heartbeat:Connect(function()
if not PlayerESP.enabled or not hrp.Parent then return end
local v=hrp.AssemblyLinearVelocity or hrp.Velocity
n.Text=string.format("Speed: %.1f", Vector3.new(v.X,0,v.Z).Magnitude); sub.Text=plr.Name
end)
PlayerESP.playerData[plr]={highlight=hl,billboard=bb,conns={conn}}
end
for _,plr in ipairs(Players:GetPlayers()) do if plr~=LP then if plr.Character then setup(plr,plr.Character) end; table.insert(PlayerESP.conns, plr.CharacterAdded:Connect(function(c) task.defer(setup,plr,c) end)) end end
table.insert(PlayerESP.conns, Players.PlayerAdded:Connect(function(plr) if plr~=LP then table.insert(PlayerESP.conns, plr.CharacterAdded:Connect(function(c) task.defer(setup,plr,c) end)) end end))
table.insert(PlayerESP.conns, Players.PlayerRemoving:Connect(cleanup))
end
function stopPlayerESP()
PlayerESP.enabled=false
for _,c in ipairs(PlayerESP.conns or {}) do pcall(function() c:Disconnect() end) end
PlayerESP.conns={}
for plr,d in pairs(PlayerESP.playerData or {}) do pcall(function() if d.highlight then d.highlight:Destroy() end end); pcall(function() if d.billboard then d.billboard:Destroy() end end) end
PlayerESP.playerData={}
end
function _aceEspColor()
return THEME_ACCENT or Color3.fromRGB(230,230,230)
end
function _safeDrawing(kind, props)
if not Drawing or not Drawing.new then return nil end
local ok, obj = pcall(function() return Drawing.new(kind) end)
if not ok or not obj then return nil end
for k,v in pairs(props or {}) do pcall(function() obj[k]=v end) end
return obj
end
function _cleanupBoxedESPPlayer(player)
local data = BoxedESPData[player]
if not data then return end
for _,obj in pairs(data) do
pcall(function()
obj.Visible = false
if obj.Remove then obj:Remove() end
end)
end
BoxedESPData[player] = nil
end
function _cleanupBoxedESP()
for player,_ in pairs(BoxedESPData) do _cleanupBoxedESPPlayer(player) end
end
function _updateBoxedESP()
local cam = workspace.CurrentCamera
if not cam then return end
local anyOn = BoxedESPOptions.box or BoxedESPOptions.tracer
if not anyOn then
_cleanupBoxedESP()
return
end
for _,player in ipairs(Players:GetPlayers()) do
if player == LP then continue end
local char = player.Character
local root = char and char:FindFirstChild("HumanoidRootPart")
local head = char and char:FindFirstChild("Head")
if not root or not head then
_cleanupBoxedESPPlayer(player)
continue
end
local rootPos,onScreen = cam:WorldToViewportPoint(root.Position)
local headPos = cam:WorldToViewportPoint(head.Position + Vector3.new(0,0.55,0))
local data = BoxedESPData[player]
if not data then
data = {
box = _safeDrawing("Square",{Thickness=2,Filled=false,Transparency=1,Color=_aceEspColor()}),
tracer = _safeDrawing("Line",{Thickness=2,Transparency=1,Color=_aceEspColor()}),
}
BoxedESPData[player] = data
end
local color = _aceEspColor()
local height = math.abs(headPos.Y - rootPos.Y) * 2.15
if height < 20 or height ~= height then height = 65 end
local width = height / 2.15
local view = cam.ViewportSize
local centerX, centerY = view.X/2, view.Y/2
local targetX, targetY = rootPos.X, rootPos.Y + height/2
local targetVisible = onScreen and rootPos.Z > 0
if not targetVisible then
local dx = rootPos.X - centerX
local dy = rootPos.Y - centerY
if rootPos.Z <= 0 then
dx = -dx
dy = -dy
end
if math.abs(dx) < 1 and math.abs(dy) < 1 then
local rel = cam.CFrame:PointToObjectSpace(root.Position)
dx = rel.X
dy = -rel.Y
if rootPos.Z <= 0 then
dx = -dx
dy = -dy
end
end
local edgePad = 10
local scaleX = (dx ~= 0) and ((view.X/2 - edgePad) / math.abs(dx)) or math.huge
local scaleY = (dy ~= 0) and ((view.Y/2 - edgePad) / math.abs(dy)) or math.huge
local scale = math.min(scaleX, scaleY)
if scale == math.huge or scale ~= scale then scale = 1 end
targetX = math.clamp(centerX + dx * scale, edgePad, view.X - edgePad)
targetY = math.clamp(centerY + dy * scale, edgePad, view.Y - edgePad)
end
if data.box then
data.box.Color = color
data.box.Size = Vector2.new(width,height)
data.box.Position = Vector2.new(rootPos.X - width/2, rootPos.Y - height/2)
data.box.Visible = false
end
if data.tracer then
data.tracer.Color = color
local localChar = LP.Character
local localRoot = localChar and localChar:FindFirstChild("HumanoidRootPart")
local localHead = localChar and localChar:FindFirstChild("Head")
local fromX, fromY
if localRoot then
local localScreen = cam:WorldToViewportPoint(localRoot.Position)
fromX = localScreen.X
fromY = localScreen.Y + 15
end
if not fromX or not fromY then
fromX = cam.ViewportSize.X/2
fromY = cam.ViewportSize.Y - 88
end
data.tracer.From = Vector2.new(fromX, fromY)
data.tracer.To = Vector2.new(targetX, targetY)
data.tracer.Visible = BoxedESPOptions.tracer == true
end
end
end
function refreshBoxedESP()
local anyOn = BoxedESPOptions.box or BoxedESPOptions.tracer
if anyOn and not BoxedESPConn then
BoxedESPConn = RunService.RenderStepped:Connect(_updateBoxedESP)
elseif (not anyOn) and BoxedESPConn then
BoxedESPConn:Disconnect()
BoxedESPConn = nil
_cleanupBoxedESP()
end
end
Players.PlayerRemoving:Connect(_cleanupBoxedESPPlayer)
SKY_PRESETS_LIST = {"Off","Night","Aurora","Sunset","Galaxy","Cyber","Sakura","Pink Night","Blood Moon","Emerald Dawn","Volcanic","Arctic","Midnight Ocean","Vaporwave","Toxic","Solar Eclipse","Hellscape","Heaven","Storm","Sunrise","Deep Space","Lavender Dream","Inferno","Mint Sky"}
SKY_PRESETS = {
    ["Off"]={kind="off"},
    ["Night"]={clock=22,brightness=2,ambient={110,100,130},outAmb={120,110,140},sky={stars=4000,moon=18,sun=0,moonTex=true},atm={dens=0.45,color={120,60,180},decay={60,20,100},glare=0.5,haze=1.2}},
    ["Aurora"]={clock=14,brightness=3,ambient={150,120,150},outAmb={160,130,150},atm={dens=0.55,color={255,80,200},decay={255,20,150},glare=2.5,haze=3},clouds={cover=0.7,dens=0.7,color={255,240,250}}},
    ["Sunset"]={clock=17.2,brightness=2.5,ambient={170,120,100},outAmb={180,130,110},sky={stars=0,sun=25,moon=0},atm={dens=0.5,color={255,130,60},decay={255,80,30},glare=2,haze=2.5},clouds={cover=0.55,dens=0.55,color={255,200,140}}},
    ["Galaxy"]={clock=0,brightness=1.5,ambient={70,60,100},outAmb={80,70,110},sky={stars=10000,moon=30,sun=0},atm={dens=0.15,color={40,20,80},decay={20,10,50},glare=0.3,haze=0.5}},
    ["Cyber"]={clock=21,brightness=2.2,ambient={90,130,170},outAmb={100,140,180},sky={stars=2000,moon=12},atm={dens=0.4,color={0,200,255},decay={150,0,255},glare=2,haze=2},clouds={cover=0.4,dens=0.6,color={100,200,255}}},
    ["Sakura"]={clock=11,brightness=3.5,ambient={170,150,160},outAmb={180,160,170},sky={sun=8},atm={dens=0.3,color={255,200,220},decay={255,170,200},glare=1,haze=1.5},clouds={cover=0.6,dens=0.4,color={255,250,252}}},
    ["Pink Night"]={clock=23,brightness=2.2,ambient={120,60,110},outAmb={140,70,120},sky={stars=5000,moon=22,sun=0,moonTex=true},atm={dens=0.5,color={255,80,180},decay={140,30,100},glare=0.7,haze=1.4},clouds={cover=0.3,dens=0.5,color={180,90,150}}},
    ["Blood Moon"]={clock=22.5,brightness=1.6,ambient={130,40,40},outAmb={150,50,50},sky={stars=1500,moon=28,sun=0,moonTex=true},atm={dens=0.6,color={220,30,30},decay={120,10,10},glare=1.4,haze=2},clouds={cover=0.5,dens=0.7,color={120,30,30}}},
    ["Emerald Dawn"]={clock=6.5,brightness=2.8,ambient={130,170,140},outAmb={140,180,150},sky={sun=18,moon=0,stars=0},atm={dens=0.4,color={80,200,140},decay={40,150,90},glare=1.8,haze=2.2},clouds={cover=0.5,dens=0.5,color={200,255,220}}},
    ["Volcanic"]={clock=19,brightness=2,ambient={180,80,40},outAmb={200,90,50},sky={stars=200,sun=12,moon=0},atm={dens=0.75,color={255,60,0},decay={180,20,0},glare=3,haze=3.5},clouds={cover=0.8,dens=0.9,color={120,40,20}}},
    ["Arctic"]={clock=9,brightness=3.2,ambient={200,220,235},outAmb={210,230,245},sky={sun=10,stars=0,moon=0},atm={dens=0.3,color={180,220,255},decay={140,200,240},glare=1.5,haze=1.8},clouds={cover=0.7,dens=0.6,color={250,253,255}}},
    ["Midnight Ocean"]={clock=1.5,brightness=1.7,ambient={60,90,130},outAmb={70,100,140},sky={stars=6000,moon=24,sun=0,moonTex=true},atm={dens=0.5,color={20,60,140},decay={10,30,90},glare=0.6,haze=1.5}},
    ["Vaporwave"]={clock=19.5,brightness=2.4,ambient={180,120,200},outAmb={190,130,210},sky={stars=1000,moon=14},atm={dens=0.45,color={255,100,220},decay={120,60,255},glare=2.2,haze=2.4},clouds={cover=0.55,dens=0.55,color={200,150,255}}},
    ["Toxic"]={clock=13,brightness=2.5,ambient={140,180,80},outAmb={150,190,90},atm={dens=0.55,color={100,220,40},decay={60,150,20},glare=1.8,haze=2.6},clouds={cover=0.65,dens=0.7,color={180,255,120}}},
    ["Solar Eclipse"]={clock=12,brightness=0.9,ambient={50,40,60},outAmb={60,50,70},sky={stars=3500,sun=22,moon=0},atm={dens=0.5,color={255,140,40},decay={30,20,40},glare=2.8,haze=1.8}},
    ["Hellscape"]={clock=18,brightness=1.8,ambient={200,60,30},outAmb={220,70,40},sky={stars=100,sun=30,moon=0},atm={dens=0.85,color={255,30,0},decay={120,0,0},glare=3.5,haze=4},clouds={cover=0.95,dens=0.95,color={80,20,10}}},
    ["Heaven"]={clock=12,brightness=4,ambient={240,235,210},outAmb={250,245,220},sky={sun=16,moon=0,stars=0},atm={dens=0.25,color={255,250,220},decay={255,240,200},glare=3,haze=1.5},clouds={cover=0.85,dens=0.5,color={255,255,255}}},
    ["Storm"]={clock=15,brightness=1.4,ambient={90,90,110},outAmb={100,100,120},sky={stars=0,sun=6,moon=0},atm={dens=0.65,color={80,90,120},decay={40,50,80},glare=0.5,haze=3},clouds={cover=0.95,dens=0.95,color={60,65,80}}},
    ["Sunrise"]={clock=6.2,brightness=2.8,ambient={220,180,130},outAmb={230,190,140},sky={sun=22,stars=0,moon=0},atm={dens=0.45,color={255,180,100},decay={255,140,80},glare=2.4,haze=2.2},clouds={cover=0.4,dens=0.4,color={255,220,180}}},
    ["Deep Space"]={clock=0,brightness=1,ambient={30,25,50},outAmb={40,35,60},sky={stars=15000,moon=0,sun=0},atm={dens=0.08,color={15,5,40},decay={5,0,20},glare=0.2,haze=0.3}},
    ["Lavender Dream"]={clock=18.5,brightness=2.6,ambient={180,160,220},outAmb={190,170,230},sky={stars=800,moon=16,sun=0},atm={dens=0.4,color={200,160,255},decay={160,120,220},glare=1.4,haze=1.8},clouds={cover=0.55,dens=0.5,color={220,200,255}}},
    ["Inferno"]={clock=17.5,brightness=2.2,ambient={220,100,40},outAmb={235,110,50},sky={sun=26,moon=0,stars=0},atm={dens=0.6,color={255,90,20},decay={200,40,0},glare=3,haze=3.2},clouds={cover=0.7,dens=0.7,color={200,80,40}}},
    ["Mint Sky"]={clock=10,brightness=3.2,ambient={180,230,210},outAmb={190,240,220},sky={sun=10},atm={dens=0.32,color={150,255,210},decay={100,220,180},glare=1.6,haze=1.6},clouds={cover=0.55,dens=0.45,color={240,255,250}}},
}
local function _vC3(t)
    return Color3.fromRGB(t[1], t[2], t[3])
end
function _v4mpClearSky()
    for _, child in ipairs(Lighting:GetChildren()) do
        if child:GetAttribute("_AdaptDuelsSky") then
            pcall(function() child:Destroy() end)
        end
    end
    local terrain = workspace:FindFirstChildOfClass("Terrain")
    if terrain then
        for _, child in ipairs(terrain:GetChildren()) do
            if child:GetAttribute("_AdaptDuelsSky") then
                pcall(function() child:Destroy() end)
            end
        end
    end
end
function applyCustomSky(mode)
    _v4mpClearSky()
    local preset = SKY_PRESETS[mode]
    if not preset or preset.kind == "off" then
        Lighting.ClockTime = 14
        Lighting.Brightness = 2
        Lighting.OutdoorAmbient = Color3.fromRGB(127,127,127)
        Lighting.Ambient = Color3.fromRGB(127,127,127)
        Lighting.FogEnd = 100000
        Lighting.GlobalShadows = true
        skyTheme = "Off"
        return
    end
    Lighting.FogStart = 0
    Lighting.FogEnd = 100000
    Lighting.FogColor = Color3.fromRGB(200,200,200)
    Lighting.ColorShift_Top = Color3.fromRGB(0,0,0)
    Lighting.ColorShift_Bottom = Color3.fromRGB(0,0,0)
    Lighting.GlobalShadows = true
    Lighting.ClockTime = preset.clock or 14
    Lighting.Brightness = preset.brightness or 2
    if preset.outAmb then
        Lighting.OutdoorAmbient = _vC3(preset.outAmb)
    end
    if preset.ambient then
        Lighting.Ambient = _vC3(preset.ambient)
    end
    if preset.sky then
        local skyInst = Instance.new("Sky")
        skyInst:SetAttribute("_AdaptDuelsSky", true)
        if preset.sky.stars then skyInst.StarCount = preset.sky.stars end
        if preset.sky.moon then skyInst.MoonAngularSize = preset.sky.moon end
        if preset.sky.sun then skyInst.SunAngularSize = preset.sky.sun end
        if preset.sky.moonTex then skyInst.MoonTextureId = "rbxasset://sky/moon.jpg" end
        skyInst.Parent = Lighting
    end
    if preset.atm then
        local atm = Instance.new("Atmosphere")
        atm:SetAttribute("_AdaptDuelsSky", true)
        atm.Density = preset.atm.dens or 0.3
        atm.Color = _vC3(preset.atm.color)
        atm.Decay = _vC3(preset.atm.decay)
        atm.Glare = preset.atm.glare or 1
        atm.Haze = preset.atm.haze or 1
        atm.Parent = Lighting
    end
    local terrain = workspace:FindFirstChildOfClass("Terrain")
    if preset.clouds and terrain then
        local clouds = Instance.new("Clouds")
        clouds:SetAttribute("_AdaptDuelsSky", true)
        clouds.Cover = preset.clouds.cover or 0.5
        clouds.Density = preset.clouds.dens or 0.5
        clouds.Color = _vC3(preset.clouds.color)
        clouds.Parent = terrain
    end
    skyTheme = mode
end
_G.AdaptStretchValue = 0.70
_G.AdaptStretchPreset = "Medium"
_G.AdaptStretchPresets = {
    ["Light"] = 0.85,
    ["Medium"] = 0.70,
    ["Strong"] = 0.55,
    ["Extreme"] = 0.40,
}
function enableStretchRez()
    fpsBoostEnabled = true
    if stretchRezConn then stretchRezConn:Disconnect(); stretchRezConn=nil end
    stretchRezConn = RunService.RenderStepped:Connect(function()
        if not fpsBoostEnabled then
            if stretchRezConn then stretchRezConn:Disconnect(); stretchRezConn=nil end
            return
        end
        local cam = Workspace.CurrentCamera or workspace.CurrentCamera
        if cam then
            local sv = 0.70
            cam.CFrame = cam.CFrame * CFrame.new(
                0,0,0,
                1,0,0,
                0,sv,0,
                0,0,1
            )
        end
    end)
end
function disableStretchRez()
    fpsBoostEnabled = false
    if stretchRezConn then
        stretchRezConn:Disconnect()
        stretchRezConn = nil
    end
end
function _G.AdaptSetStretchPreset(name)
    local v = _G.AdaptStretchPresets[name]
    if not v then return end
    _G.AdaptStretchPreset = name
    _G.AdaptStretchValue = v
end
function enableCustomFov() fovEnabled=true; workspace.CurrentCamera.FieldOfView=fovValue; if customFovConn then customFovConn:Disconnect() end; customFovConn=RunService.RenderStepped:Connect(function() if not fovEnabled then customFovConn:Disconnect(); customFovConn=nil; return end; workspace.CurrentCamera.FieldOfView=fovValue end) end
function disableCustomFov() fovEnabled=false; if customFovConn then customFovConn:Disconnect(); customFovConn=nil end; workspace.CurrentCamera.FieldOfView=fpsBoostEnabled and 107 or 70 end
_G.AdaptZombieAntiLag = _G.AdaptZombieAntiLag or {
    conn=nil,
    active=false,
    defBrightness=nil,
    defFog=nil,
    defDiffuse=nil,
    defSpecular=nil,
}
function _applyAntiLagObj(obj)
    pcall(function()
        if obj:IsA("BasePart") then
            obj.Material = Enum.Material.Plastic
            obj.Reflectance = 0
            obj.CastShadow = false
        elseif obj:IsA("Decal") or obj:IsA("Texture") then
            obj.Transparency = 1
        elseif obj:IsA("ParticleEmitter")
            or obj:IsA("Trail")
            or obj:IsA("Beam")
            or obj:IsA("Fire")
            or obj:IsA("Smoke")
            or obj:IsA("Sparkles") then
            obj.Enabled = false
        elseif obj:IsA("AnimationController") or obj:IsA("Animator") then
            for _,tr in ipairs(obj:GetPlayingAnimationTracks()) do
                pcall(function() tr:Stop(0) end)
            end
        end
    end)
end
function enableAntiLag()
    antiLagVisualEnabled = true
    local S = _G.AdaptZombieAntiLag
    S.active = true
    S.defBrightness = S.defBrightness or Lighting.Brightness
    S.defFog = S.defFog or Lighting.FogEnd
    S.defDiffuse = S.defDiffuse or Lighting.EnvironmentDiffuseScale
    S.defSpecular = S.defSpecular or Lighting.EnvironmentSpecularScale
    Lighting.GlobalShadows = false
    Lighting.FogEnd = 1e10
    Lighting.EnvironmentDiffuseScale = 0
    Lighting.EnvironmentSpecularScale = 0
    for _,e in pairs(Lighting:GetChildren()) do
        pcall(function()
            if e:IsA("BlurEffect")
                or e:IsA("SunRaysEffect")
                or e:IsA("ColorCorrectionEffect")
                or e:IsA("BloomEffect")
                or e:IsA("DepthOfFieldEffect") then
                e.Enabled = false
            end
        end)
    end
    for _,obj in ipairs(workspace:GetDescendants()) do
        _applyAntiLagObj(obj)
    end
    if S.conn then S.conn:Disconnect() end
    S.conn = workspace.DescendantAdded:Connect(function(obj)
        if S.active then _applyAntiLagObj(obj) end
    end)
    antiLagDescConn = S.conn
end
function disableAntiLag()
    antiLagVisualEnabled = false
    local S = _G.AdaptZombieAntiLag
    S.active = false
    if S.conn then
        S.conn:Disconnect()
        S.conn = nil
    end
    antiLagDescConn = nil
    pcall(function()
        Lighting.GlobalShadows = true
        if S.defBrightness then Lighting.Brightness = S.defBrightness end
        if S.defFog then Lighting.FogEnd = S.defFog end
        if S.defDiffuse then Lighting.EnvironmentDiffuseScale = S.defDiffuse end
        if S.defSpecular then Lighting.EnvironmentSpecularScale = S.defSpecular end
        for _,e in pairs(Lighting:GetChildren()) do
            pcall(function()
                if e:IsA("BlurEffect")
                    or e:IsA("SunRaysEffect")
                    or e:IsA("ColorCorrectionEffect")
                    or e:IsA("BloomEffect")
                    or e:IsA("DepthOfFieldEffect") then
                    e.Enabled = true
                end
            end)
        end
    end)
end
function applyKTMOptimization()
    enableAntiLag()
end
function enableNukeOptimizer()
nukeOptimiserEnabled=true; _aceNukeOn=true; applyKTMOptimization(); applyCustomSky("Off")
for _,c in ipairs(_aceNukeConns) do pcall(function() c:Disconnect() end) end; _aceNukeConns={}
table.insert(_aceNukeConns, workspace.DescendantAdded:Connect(function(o) if nukeOptimiserEnabled then _applyAntiLagObj(o) end end))
task.spawn(function() while nukeOptimiserEnabled do pcall(function() setfpscap(240) end); task.wait(3) end end)
end
function disableNukeOptimizer() nukeOptimiserEnabled=false; _aceNukeOn=false; for _,c in ipairs(_aceNukeConns) do pcall(function() c:Disconnect() end) end; _aceNukeConns={} end
function enableNoCamCollision()
noCamCollisionEnabled=true; if noCamCollisionConn then noCamCollisionConn:Disconnect() end
noCamCollisionConn=RunService.RenderStepped:Connect(function()
if not noCamCollisionEnabled then return end
local cam=workspace.CurrentCamera; local char=LP.Character; local hrp=char and char:FindFirstChild("HumanoidRootPart"); if not cam or not hrp then return end
local params=RaycastParams.new(); params.FilterType=Enum.RaycastFilterType.Exclude; params.FilterDescendantsInstances=workspace.CurrentCamera and workspace.CurrentCamera:FindFirstChild("_AdaptAvatarOverlay") and {char,workspace.CurrentCamera:FindFirstChild("_AdaptAvatarOverlay")} or {char}; params.IgnoreWater=true
local res=workspace:Raycast(cam.CFrame.Position,(hrp.Position+Vector3.new(0,1.5,0))-cam.CFrame.Position,params)
local hit={}
if res and res.Instance and res.Instance:IsA("BasePart") then hit[res.Instance]=true; if noCamCollisionParts[res.Instance]==nil then noCamCollisionParts[res.Instance]=res.Instance.LocalTransparencyModifier end; res.Instance.LocalTransparencyModifier=1 end
for part,orig in pairs(noCamCollisionParts) do if not hit[part] then pcall(function() if part and part.Parent then part.LocalTransparencyModifier=orig end end); noCamCollisionParts[part]=nil end end
end)
end
function disableNoCamCollision() noCamCollisionEnabled=false; if noCamCollisionConn then noCamCollisionConn:Disconnect(); noCamCollisionConn=nil end; for p,orig in pairs(noCamCollisionParts) do pcall(function() if p and p.Parent then p.LocalTransparencyModifier=orig end end) end; noCamCollisionParts={} end
function enableCustomFont() customFontVisualEnabled=false; if V then V.customFontEnabled=false end end
function disableCustomFont() customFontVisualEnabled=false; if V then V.customFontEnabled=false end end
end
V = V or {}
V.skyTheme = skyTheme or V.skyTheme or "Off"
V.nukeOptEnabled = nukeOptimiserEnabled == true
V.customFontEnabled = false
V.potatoGraphicsEnabled = V.potatoGraphicsEnabled or false
function enableNoCamCollision()
noCamCollisionEnabled = true
if noCamCollisionConn then noCamCollisionConn:Disconnect() end
noCamCollisionConn = RunService.RenderStepped:Connect(function()
if not noCamCollisionEnabled then
if noCamCollisionConn then noCamCollisionConn:Disconnect();noCamCollisionConn=nil end
return
end
local cam = workspace.CurrentCamera
local char = LP.Character
if not cam or not char then return end
local hrp = char:FindFirstChild("HumanoidRootPart")
if not hrp then return end
local camPos = cam.CFrame.Position
local charPos = hrp.Position + Vector3.new(0,1.5,0)
local toChar = charPos - camPos
if toChar.Magnitude < 0.3 then return end
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.FilterDescendantsInstances = workspace.CurrentCamera and workspace.CurrentCamera:FindFirstChild("_AdaptAvatarOverlay") and {char, workspace.CurrentCamera:FindFirstChild("_AdaptAvatarOverlay")} or {char}
params.IgnoreWater = true
local hit = {}
local origin = camPos
local remaining = toChar
for _ = 1,12 do
if remaining.Magnitude < 0.2 then break end
local res = workspace:Raycast(origin,remaining,params)
if not res then break end
local part = res.Instance
if part and part:IsA("BasePart") and not part:IsDescendantOf(char) then
hit[part] = true
if noCamCollisionParts[part] == nil then noCamCollisionParts[part] = part.LocalTransparencyModifier end
part.LocalTransparencyModifier = 1
end
origin = res.Position + remaining.Unit * 0.02
remaining = charPos - origin
end
for part,orig in pairs(noCamCollisionParts) do
if not hit[part] then
pcall(function() if part and part.Parent then part.LocalTransparencyModifier = orig end end)
noCamCollisionParts[part] = nil
end
end
end)
end
function disableNoCamCollision()
noCamCollisionEnabled = false
if noCamCollisionConn then noCamCollisionConn:Disconnect();noCamCollisionConn=nil end
for part,orig in pairs(noCamCollisionParts) do
pcall(function() if part and part.Parent then part.LocalTransparencyModifier = orig end end)
end
noCamCollisionParts = {}
end
SKY_PRESETS_LIST = {"Off","Night","Aurora","Sunset","Galaxy","Tech","Sakura","Pink Night",
"Blood Moon","Emerald Dawn","Volcanic","Arctic","Midnight Ocean","Vaporwave","Toxic","Solar Eclipse",
"Hellscape","Heaven","Storm","Sunrise","Deep Space","Lavender Dream","Inferno","Mint Sky"}
SKY_PRESETS = {
["Off"] = {kind = "off"},
["Night"] = {clock=22,brightness=2,ambient={110,100,130},outAmb={120,110,140},sky={stars=4000,moon=18,sun=0,moonTex=true},atm={dens=0.45,color={120,60,180},decay={60,20,100},glare=0.5,haze=1.2}},
["Aurora"] = {clock=14,brightness=3,ambient={150,120,150},outAmb={160,130,150},atm={dens=0.55,color={255,80,200},decay={255,20,150},glare=2.5,haze=3},clouds={cover=0.7,dens=0.7,color={255,240,250}}},
["Sunset"] = {clock=17.2,brightness=2.5,ambient={170,120,100},outAmb={180,130,110},sky={stars=0,sun=25,moon=0},atm={dens=0.5,color={255,130,60},decay={255,80,30},glare=2,haze=2.5},clouds={cover=0.55,dens=0.55,color={255,200,140}}},
["Galaxy"] = {clock=0,brightness=1.5,ambient={70,60,100},outAmb={80,70,110},sky={stars=10000,moon=30,sun=0},atm={dens=0.15,color={40,20,80},decay={20,10,50},glare=0.3,haze=0.5}},
["Tech"] = {clock=21,brightness=2.2,ambient={90,130,170},outAmb={100,140,180},sky={stars=2000,moon=12},atm={dens=0.4,color={0,200,255},decay={150,0,255},glare=2,haze=2},clouds={cover=0.4,dens=0.6,color={100,200,255}}},
["Sakura"] = {clock=11,brightness=3.5,ambient={170,150,160},outAmb={180,160,170},sky={sun=8},atm={dens=0.3,color={255,200,220},decay={255,170,200},glare=1,haze=1.5},clouds={cover=0.6,dens=0.4,color={255,250,252}}},
["Pink Night"] = {clock=23,brightness=2.2,ambient={120,60,110},outAmb={140,70,120},sky={stars=5000,moon=22,sun=0,moonTex=true},atm={dens=0.5,color={255,80,180},decay={140,30,100},glare=0.7,haze=1.4},clouds={cover=0.3,dens=0.5,color={180,90,150}}},
["Blood Moon"] = {clock=22.5,brightness=1.6,ambient={130,40,40},outAmb={150,50,50},sky={stars=1500,moon=28,sun=0,moonTex=true},atm={dens=0.6,color={220,30,30},decay={120,10,10},glare=1.4,haze=2},clouds={cover=0.5,dens=0.7,color={120,30,30}}},
["Emerald Dawn"] = {clock=6.5,brightness=2.8,ambient={130,170,140},outAmb={140,180,150},sky={sun=18,moon=0,stars=0},atm={dens=0.4,color={80,200,140},decay={40,150,90},glare=1.8,haze=2.2},clouds={cover=0.5,dens=0.5,color={200,255,220}}},
["Volcanic"] = {clock=19,brightness=2,ambient={180,80,40},outAmb={200,90,50},sky={stars=200,sun=12,moon=0},atm={dens=0.75,color={255,60,0},decay={180,20,0},glare=3,haze=3.5},clouds={cover=0.8,dens=0.9,color={120,40,20}}},
["Arctic"] = {clock=9,brightness=3.2,ambient={200,220,235},outAmb={210,230,245},sky={sun=10,stars=0,moon=0},atm={dens=0.3,color={180,220,255},decay={140,200,240},glare=1.5,haze=1.8},clouds={cover=0.7,dens=0.6,color={250,253,255}}},
["Midnight Ocean"] = {clock=1.5,brightness=1.7,ambient={60,90,130},outAmb={70,100,140},sky={stars=6000,moon=24,sun=0,moonTex=true},atm={dens=0.5,color={20,60,140},decay={10,30,90},glare=0.6,haze=1.5}},
["Vaporwave"] = {clock=19.5,brightness=2.4,ambient={180,120,200},outAmb={190,130,210},sky={stars=1000,moon=14},atm={dens=0.45,color={255,100,220},decay={120,60,255},glare=2.2,haze=2.4},clouds={cover=0.5,dens=0.55,color={200,150,255}}},
["Toxic"] = {clock=13,brightness=2.5,ambient={140,180,80},outAmb={150,190,90},atm={dens=0.55,color={100,220,40},decay={60,150,20},glare=1.8,haze=2.6},clouds={cover=0.65,dens=0.7,color={180,255,120}}},
["Solar Eclipse"] = {clock=12,brightness=0.9,ambient={50,40,60},outAmb={60,50,70},sky={stars=3500,sun=22,moon=0},atm={dens=0.5,color={255,140,40},decay={30,20,40},glare=2.8,haze=1.8}},
["Hellscape"] = {clock=18,brightness=1.8,ambient={200,60,30},outAmb={220,70,40},sky={stars=100,sun=30,moon=0},atm={dens=0.85,color={255,30,0},decay={120,0,0},glare=3.5,haze=4},clouds={cover=0.95,dens=0.95,color={80,20,10}}},
["Heaven"] = {clock=12,brightness=4,ambient={240,235,210},outAmb={250,245,220},sky={sun=16,moon=0,stars=0},atm={dens=0.25,color={255,250,220},decay={255,240,200},glare=3,haze=1.5},clouds={cover=0.85,dens=0.5,color={255,255,255}}},
["Storm"] = {clock=15,brightness=1.4,ambient={90,90,110},outAmb={100,100,120},sky={stars=0,sun=6,moon=0},atm={dens=0.65,color={80,90,120},decay={40,50,80},glare=0.5,haze=3},clouds={cover=0.95,dens=0.95,color={60,65,80}}},
["Sunrise"] = {clock=6.2,brightness=2.8,ambient={220,180,130},outAmb={230,190,140},sky={sun=22,stars=0,moon=0},atm={dens=0.45,color={255,180,100},decay={255,140,80},glare=2.4,haze=2.2},clouds={cover=0.4,dens=0.4,color={255,220,180}}},
["Deep Space"] = {clock=0,brightness=1,ambient={30,25,50},outAmb={40,35,60},sky={stars=15000,moon=0,sun=0},atm={dens=0.08,color={15,5,40},decay={5,0,20},glare=0.2,haze=0.3}},
["Lavender Dream"] = {clock=18.5,brightness=2.6,ambient={180,160,220},outAmb={190,170,230},sky={stars=800,moon=16,sun=0},atm={dens=0.4,color={200,160,255},decay={160,120,220},glare=1.4,haze=1.8},clouds={cover=0.55,dens=0.5,color={220,200,255}}},
["Inferno"] = {clock=17.5,brightness=2.2,ambient={220,100,40},outAmb={235,110,50},sky={sun=26,moon=0,stars=0},atm={dens=0.6,color={255,90,20},decay={200,40,0},glare=3,haze=3.2},clouds={cover=0.7,dens=0.7,color={200,80,40}}},
["Mint Sky"] = {clock=10,brightness=3.2,ambient={180,230,210},outAmb={190,240,220},sky={sun=10},atm={dens=0.32,color={150,255,210},decay={100,220,180},glare=1.6,haze=1.6},clouds={cover=0.55,dens=0.45,color={240,255,250}}},
}
function _vC3(t) return Color3.fromRGB(t[1], t[2], t[3]) end
function _v4mpClearSky()
for _, v in ipairs(Lighting:GetChildren()) do
if v:GetAttribute("_AdaptDuelsSky") then pcall(function() v:Destroy() end) end
end
local terrain = workspace:FindFirstChildOfClass("Terrain")
if terrain then
for _, v in ipairs(terrain:GetChildren()) do
if v:GetAttribute("_AdaptDuelsSky") then pcall(function() v:Destroy() end) end
end
end
end
function applyCustomSky(mode)
_v4mpClearSky()
local preset = SKY_PRESETS[mode]
if not preset or preset.kind == "off" then
Lighting.FogEnd = 100000; Lighting.FogStart = 0
Lighting.FogColor = Color3.fromRGB(192,192,192)
Lighting.Brightness = 2; Lighting.ClockTime = 14; Lighting.GlobalShadows = true
V.skyTheme = "Off"
return
end
Lighting.FogEnd = 100000; Lighting.FogStart = 0
Lighting.FogColor = Color3.fromRGB(200,200,200)
Lighting.GlobalShadows = true
Lighting.ClockTime = preset.clock or 14
Lighting.Brightness = preset.brightness or 2
if preset.outAmb then Lighting.OutdoorAmbient = _vC3(preset.outAmb) end
if preset.ambient then Lighting.Ambient = _vC3(preset.ambient) end
if preset.sky then
local sky = Instance.new("Sky")
sky:SetAttribute("_AdaptDuelsSky", true)
if preset.sky.stars then sky.StarCount = preset.sky.stars end
if preset.sky.moon then sky.MoonAngularSize = preset.sky.moon end
if preset.sky.sun then sky.SunAngularSize = preset.sky.sun end
if preset.sky.moonTex then sky.MoonTextureId = "rbxasset://sky/moon.jpg" end
sky.Parent = Lighting
end
if preset.atm then
local atm = Instance.new("Atmosphere")
atm:SetAttribute("_AdaptDuelsSky", true)
atm.Density = preset.atm.dens or 0.3
atm.Color = _vC3(preset.atm.color)
atm.Decay = _vC3(preset.atm.decay)
atm.Glare = preset.atm.glare or 1
atm.Haze = preset.atm.haze or 1
atm.Parent = Lighting
end
local terrain = workspace:FindFirstChildOfClass("Terrain")
if preset.clouds and terrain then
local clouds = Instance.new("Clouds")
clouds:SetAttribute("_AdaptDuelsSky", true)
clouds.Cover = preset.clouds.cover or 0.5
clouds.Density = preset.clouds.dens or 0.5
clouds.Color = _vC3(preset.clouds.color)
clouds.Parent = terrain
end
V.skyTheme = mode
end
function enableUltraMode()
V.ultraModeEnabled = true
applyKTMOptimization()
end
function disableUltraMode()
V.ultraModeEnabled = false
end
function enableRemoveAccessories()
V.removeAccessoriesEnabledSep = true
removeAccessoriesEnabled = true
removeAllAccessories()
if V.removeAccConn then V.removeAccConn:Disconnect() end
V.removeAccConn = Players.PlayerAdded:Connect(function(player)
player.CharacterAdded:Connect(function(char)
task.wait(0.5)
if V.removeAccessoriesEnabledSep or removeAccessoriesEnabled then
for _,obj in ipairs(char:GetDescendants()) do processAntiLagDescendant(obj) end
end
end)
end)
if antiLagDescConn then antiLagDescConn:Disconnect() end
antiLagDescConn = Workspace.DescendantAdded:Connect(function(obj)
if antiLagEnabled or V.ultraModeEnabled or removeAccessoriesEnabled or V.removeAccessoriesEnabledSep then
processAntiLagDescendant(obj)
end
end)
end
function disableRemoveAccessories()
V.removeAccessoriesEnabledSep = false
removeAccessoriesEnabled = false
if V.removeAccConn then V.removeAccConn:Disconnect(); V.removeAccConn = nil end
if not antiLagEnabled and not V.ultraModeEnabled and antiLagDescConn then antiLagDescConn:Disconnect(); antiLagDescConn = nil end
end
_nukeOptimizerOn = false
_nukeOptimizerConns = {}
_nukeOptimizerThreads = {}
function enableNukeOptimizer()
if _nukeOptimizerOn then return end
_nukeOptimizerOn = true
nukeOptimiserEnabled = true
V.nukeOptEnabled = true
local MaterialService = game:GetService("MaterialService")
local XMin, XMax = -560, -240
local ClothingClasses = {"Shirt","Pants","ShirtGraphic","Accessory","Hat","HairAccessory","FaceAccessory","NeckAccessory","ShoulderAccessory","FrontAccessory","BackAccessory","WaistAccessory"}
local BASE_NAMES = {"baseplate","spawnlocation","spawn location","spawn"}
function SafeDestroy(obj)
if obj and obj.Name == "Overhead" then return end
pcall(function() obj:Destroy() end)
end
function IsClothing(obj)
for _, className in ipairs(ClothingClasses) do
if obj:IsA(className) then return true end
end
return false
end
function IsCharacterPart(obj)
for _, plr in ipairs(Players:GetPlayers()) do
if plr.Character and obj:IsDescendantOf(plr.Character) then return true end
end
return false
end
function IsOutOfRange(obj)
if obj:IsA("BasePart") then
local x = obj.Position.X
return x < XMin or x > XMax
end
return false
end
function IsBase(obj)
if not obj:IsA("BasePart") then return false end
local nl = obj.Name:lower()
for _, n in ipairs(BASE_NAMES) do
if nl:find(n, 1, true) then return true end
end
return false
end
function IsInBase(obj)
local p = obj.Parent
while p and p ~= workspace do
if IsBase(p) then return true end
p = p.Parent
end
return false
end
function MakeTransparent(obj)
pcall(function()
if IsBase(obj) and not IsCharacterPart(obj) then
obj.Transparency = 1
obj.CastShadow = false
end
end)
end
function StripObject(obj)
pcall(function()
if obj:IsA("Texture") or obj:IsA("Decal") or obj:IsA("SpecialMesh") then
SafeDestroy(obj)
elseif obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam") or obj:IsA("Smoke") or obj:IsA("Fire") or obj:IsA("Sparkles") then
pcall(function() obj.Enabled = false end)
SafeDestroy(obj)
elseif obj:IsA("SurfaceAppearance") then
SafeDestroy(obj)
elseif obj:IsA("BasePart") then
obj.CastShadow = false
obj.Material = Enum.Material.Plastic
obj.MaterialVariant = ""
obj.Reflectance = 0
end
end)
end
function CleanObject(obj)
pcall(function()
if obj:IsA("SurfaceAppearance") then
SafeDestroy(obj)
elseif obj:IsA("Decal") or obj:IsA("Texture") then
if not (obj.Name == "face" and obj.Parent and obj.Parent.Name == "Head") then SafeDestroy(obj) end
elseif obj:IsA("SpecialMesh") then
obj.TextureId = ""
elseif obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam") then
SafeDestroy(obj)
elseif obj:IsA("PointLight") or obj:IsA("SpotLight") or obj:IsA("SurfaceLight") then
SafeDestroy(obj)
elseif obj:IsA("Fire") or obj:IsA("Smoke") or obj:IsA("Sparkles") or obj:IsA("Explosion") then
SafeDestroy(obj)
elseif obj:IsA("Animation") or obj:IsA("AnimationController") then
SafeDestroy(obj)
elseif obj:IsA("BasePart") then
obj.CastShadow = false
obj.Material = Enum.Material.Plastic
obj.MaterialVariant = ""
obj.Reflectance = 0
end
end)
end
function ApplyGreySky()
pcall(function()
for _, obj in ipairs(Lighting:GetChildren()) do
if obj:IsA("Sky") then obj:Destroy() end
end
local sky = Instance.new("Sky")
sky.SkyboxBk = ""; sky.SkyboxDn = ""; sky.SkyboxFt = ""
sky.SkyboxLf = ""; sky.SkyboxRt = ""; sky.SkyboxUp = ""
sky.CelestialBodiesShown = false
sky.Name = "_AdaptDuelsNukeSky"
sky.Parent = Lighting
end)
end
function OptimizeLighting()
pcall(function()
Lighting.GlobalShadows = false
Lighting.FogEnd = 9e9
Lighting.FogStart = 9e9
Lighting.EnvironmentDiffuseScale = 0
Lighting.EnvironmentSpecularScale = 0
Lighting.Brightness = 1.5
Lighting.Ambient = Color3.fromRGB(60,60,60)
for _, v in ipairs(Lighting:GetChildren()) do
if v:IsA("BloomEffect") or v:IsA("BlurEffect") or v:IsA("ColorCorrectionEffect") or v:IsA("SunRaysEffect") or v:IsA("DepthOfFieldEffect") or v:IsA("Atmosphere") or v:IsA("Clouds") then
v:Destroy()
end
end
ApplyGreySky()
end)
end
function ApplyTerrain()
pcall(function()
local terrain = workspace:FindFirstChildOfClass("Terrain")
if terrain then
terrain.Decoration = false
terrain.WaterWaveSize = 0
terrain.WaterWaveSpeed = 0
terrain.WaterReflectance = 0
terrain.WaterTransparency = 1
end
end)
end
function OptimizeCharacter(char)
if not char then return end
task.spawn(function()
task.wait(0.3)
if not _nukeOptimizerOn then return end
for _, obj in ipairs(char:GetDescendants()) do
if IsClothing(obj) then SafeDestroy(obj) else CleanObject(obj) end
end
end)
end
pcall(function()
settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
settings().Rendering.MeshPartDetailLevel = Enum.MeshPartDetailLevel.Level01
end)
pcall(function() if setfpscap then setfpscap(999) end end)
table.insert(_nukeOptimizerThreads, task.spawn(function()
if not game:IsLoaded() then game.Loaded:Wait() end
OptimizeLighting()
ApplyTerrain()
for _, obj in ipairs(workspace:GetDescendants()) do
if not _nukeOptimizerOn then return end
if IsBase(obj) then
MakeTransparent(obj)
elseif IsClothing(obj) then
SafeDestroy(obj)
elseif IsInBase(obj) then
elseif IsCharacterPart(obj) then
elseif IsOutOfRange(obj) then
SafeDestroy(obj)
else
CleanObject(obj)
StripObject(obj)
end
end
for _, obj in ipairs(workspace:GetDescendants()) do MakeTransparent(obj) end
end))
table.insert(_nukeOptimizerConns, workspace.DescendantAdded:Connect(function(obj)
if not _nukeOptimizerOn then return end
task.defer(function()
if not _nukeOptimizerOn then return end
if IsBase(obj) then MakeTransparent(obj); return end
if IsClothing(obj) then
SafeDestroy(obj)
elseif IsInBase(obj) then
elseif IsCharacterPart(obj) then
elseif IsOutOfRange(obj) then
SafeDestroy(obj)
else
CleanObject(obj)
StripObject(obj)
end
end)
end))
table.insert(_nukeOptimizerConns, Lighting.DescendantAdded:Connect(function(obj)
if not _nukeOptimizerOn then return end
if obj:IsA("Atmosphere") or obj:IsA("Clouds") or obj:IsA("PostEffect") then SafeDestroy(obj) end
end))
table.insert(_nukeOptimizerConns, MaterialService.DescendantAdded:Connect(function(obj)
if not _nukeOptimizerOn then return end
SafeDestroy(obj)
end))
for _, plr in ipairs(Players:GetPlayers()) do
OptimizeCharacter(plr.Character)
table.insert(_nukeOptimizerConns, plr.CharacterAdded:Connect(OptimizeCharacter))
end
table.insert(_nukeOptimizerConns, Players.PlayerAdded:Connect(function(plr)
table.insert(_nukeOptimizerConns, plr.CharacterAdded:Connect(OptimizeCharacter))
end))
table.insert(_nukeOptimizerThreads, task.spawn(function()
while _nukeOptimizerOn do
task.wait(15)
pcall(function() collectgarbage("collect") end)
end
end))
end
function disableNukeOptimizer()
_nukeOptimizerOn = false
nukeOptimiserEnabled = false
V.nukeOptEnabled = false
for _, c in ipairs(_nukeOptimizerConns) do pcall(function() c:Disconnect() end) end
_nukeOptimizerConns = {}
_nukeOptimizerThreads = {}
end
function enableCustomFont() customFontVisualEnabled=false; if V then V.customFontEnabled=false end end
function disableCustomFont() customFontVisualEnabled=false; if V then V.customFontEnabled=false end end
__ace_src_enableNoCamCollision = enableNoCamCollision
function enableNoCamCollision()
__ace_src_enableNoCamCollision()
noCamCollisionEnabled = true
end
__ace_src_disableNoCamCollision = disableNoCamCollision
function disableNoCamCollision()
__ace_src_disableNoCamCollision()
noCamCollisionEnabled = false
end
_G.AdaptInstallAvatarChanger = function()
    local XAC = {
        model = nil,
        renderConn = nil,
        fpConn = nil,
        hideConn = nil,
        hideEnforceConn = nil,
        motorPairs = {},
        fpHidden = {},
        hiddenParts = {},
        paused = false,
        lastUserId = nil,
        lastUsername = nil,
    }
    _G.AdaptAvatarChangerState = XAC
    local function getFolder()
        local cam = workspace.CurrentCamera
        if not cam then return nil end
        local folder = cam:FindFirstChild("_AdaptAvatarOverlay")
        if not folder then
            folder = Instance.new("Folder")
            folder.Name = "_AdaptAvatarOverlay"
            folder.Parent = cam
        end
        return folder
    end
    local function stopConn(name)
        local c = XAC[name]
        if c then pcall(function() c:Disconnect() end) end
        XAC[name] = nil
    end
    local function restoreReal()
        for inst, old in pairs(XAC.hiddenParts) do
            if inst and inst.Parent then
                pcall(function()
                    if inst:IsA("BasePart") then
                        inst.LocalTransparencyModifier = old
                    elseif inst:IsA("Decal") or inst:IsA("Texture") then
                        inst.Transparency = old
                    end
                end)
            end
        end
        table.clear(XAC.hiddenParts)
    end
    local function setRealHidden(on)
        stopConn("hideConn")
        stopConn("hideEnforceConn")
        restoreReal()
        if not on then return end
        local function hideOne(inst)
            if inst:IsA("BasePart") then
                if XAC.hiddenParts[inst] == nil then
                    XAC.hiddenParts[inst] = inst.LocalTransparencyModifier
                end
                inst.LocalTransparencyModifier = 1
            elseif inst:IsA("Decal") or inst:IsA("Texture") then
                if XAC.hiddenParts[inst] == nil then
                    XAC.hiddenParts[inst] = inst.Transparency
                end
                inst.Transparency = 1
            end
        end
        local char = LP.Character
        if not char then return end
        for _, inst in ipairs(char:GetDescendants()) do pcall(hideOne, inst) end
        XAC.hideConn = char.DescendantAdded:Connect(function(inst)
            task.defer(function()
                if inst and inst.Parent then pcall(hideOne, inst) end
            end)
        end)
        XAC.hideEnforceConn = RunService.RenderStepped:Connect(function()
            local c = LP.Character
            if not c or not XAC.model then return end
            for _, inst in ipairs(c:GetDescendants()) do pcall(hideOne, inst) end
        end)
    end
    local function restoreOverlay()
        for inst, old in pairs(XAC.fpHidden) do
            if inst and inst.Parent then
                pcall(function()
                    if inst:IsA("BasePart") then
                        inst.LocalTransparencyModifier = old
                    elseif inst:IsA("Decal") or inst:IsA("Texture") then
                        inst.Transparency = old
                    end
                end)
            end
        end
        table.clear(XAC.fpHidden)
    end
    local function hideOverlay()
        if not XAC.model then return end
        for _, inst in ipairs(XAC.model:GetDescendants()) do
            if inst:IsA("BasePart") then
                if XAC.fpHidden[inst] == nil then
                    XAC.fpHidden[inst] = inst.LocalTransparencyModifier
                end
                inst.LocalTransparencyModifier = 1
            elseif inst:IsA("Decal") or inst:IsA("Texture") then
                if XAC.fpHidden[inst] == nil then
                    XAC.fpHidden[inst] = inst.Transparency
                end
                inst.Transparency = 1
            end
        end
    end
    local function startFirstPerson()
        stopConn("fpConn")
        local hidden = false
        XAC.fpConn = RunService.RenderStepped:Connect(function()
            local cam = workspace.CurrentCamera
            local char = LP.Character
            local head = char and char:FindFirstChild("Head")
            if not XAC.model or not cam or not head then return end
            local d = (cam.CFrame.Position - head.Position).Magnitude
            local lockFP = LP.CameraMode == Enum.CameraMode.LockFirstPerson
            if hidden then
                if not lockFP and d > 1.15 then hidden = false end
            else
                if lockFP or d <= 0.95 then hidden = true end
            end
            if hidden then
                hideOverlay()
                for _, inst in ipairs(XAC.model:GetDescendants()) do
                    if inst:IsA("BasePart") then
                        inst.LocalTransparencyModifier = 1
                    elseif inst:IsA("Decal") or inst:IsA("Texture") then
                        inst.Transparency = 1
                    end
                end
            elseif next(XAC.fpHidden) ~= nil then
                restoreOverlay()
            end
        end)
    end
    local function destroyOverlay()
        stopConn("renderConn")
        stopConn("fpConn")
        restoreOverlay()
        if XAC.model then pcall(function() XAC.model:Destroy() end) end
        XAC.model = nil
        XAC.paused = false
    end
    local function prepare(model)
        for _, d in ipairs(model:GetDescendants()) do
            if d:IsA("Script") or d:IsA("LocalScript") then
                d.Disabled = true
            elseif d:IsA("BasePart") then
                d.CanCollide = false
                d.CanTouch = false
                d.CanQuery = false
                d.Massless = true
            end
        end
        local hum = model:FindFirstChildOfClass("Humanoid")
        if hum then
            hum.PlatformStand = true
            hum.AutoRotate = false
            hum.Sit = true
            hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
            hum.NameDisplayDistance = 0
            hum.HealthDisplayDistance = 0
        end
        return model
    end
    local function motorKey(m)
        return m.Name .. "|" ..
            ((m.Part0 and m.Part0.Name) or "nil") .. ">" ..
            ((m.Part1 and m.Part1.Name) or "nil")
    end
    local function buildPairs(srcChar, target)
        table.clear(XAC.motorPairs)
        local a, b = {}, {}
        for _, d in ipairs(srcChar:GetDescendants()) do
            if d:IsA("Motor6D") then a[motorKey(d)] = d end
        end
        for _, d in ipairs(target:GetDescendants()) do
            if d:IsA("Motor6D") then b[motorKey(d)] = d end
        end
        for k, src in pairs(a) do
            if b[k] then table.insert(XAC.motorPairs, {src = src, tgt = b[k]}) end
        end
    end
    local function startMirror()
        stopConn("renderConn")
        XAC.renderConn = RunService.RenderStepped:Connect(function()
            if XAC.paused or not XAC.model then return end
            for _, pair in ipairs(XAC.motorPairs) do
                if pair.src and pair.tgt and pair.src.Parent and pair.tgt.Parent then
                    pair.tgt.Transform = pair.src.Transform
                end
            end
        end)
    end
    local function resolve(value)
        value = tostring(value or ""):gsub("^%s+",""):gsub("%s+$","")
        if value == "" then return false, "ENTER USERNAME / USER ID" end
        local n = tonumber(value)
        if n then
            local uid = math.floor(n)
            local ok, name = pcall(function() return Players:GetNameFromUserIdAsync(uid) end)
            if not ok or not name then return false, "USER NOT FOUND" end
            return true, uid, name
        end
        local ok, uid = pcall(function() return Players:GetUserIdFromNameAsync(value) end)
        if not ok or not uid then return false, "USER NOT FOUND" end
        return true, uid, value
    end
    local function spawnAvatar(uid, username, status)
        status = status or function() end
        status("SPAWNING...")
        destroyOverlay()
        local ok, model = pcall(function()
            return Players:CreateHumanoidModelFromUserIdAsync(uid)
        end)
        if not ok or typeof(model) ~= "Instance" then
            status("FAILED")
            return
        end
        model = prepare(model)
        model.Name = "AdaptAvatarOverlay_" .. tostring(uid)
        local folder = getFolder()
        local char = LP.Character
        local myHRP = char and char:FindFirstChild("HumanoidRootPart")
        local oHRP = model:FindFirstChild("HumanoidRootPart")
        if not folder or not myHRP or not oHRP then
            model:Destroy()
            status("HRP NOT READY")
            return
        end
        model.Parent = folder
        model:PivotTo(myHRP.CFrame)
        local weld = Instance.new("WeldConstraint")
        weld.Part0 = oHRP
        weld.Part1 = myHRP
        weld.Parent = oHRP
        XAC.model = model
        XAC.lastUserId = uid
        XAC.lastUsername = username
        _G.AdaptAvatarChangerCleared = false
        XAC.paused = false
        pcall(function()
            if _G.AdaptApplyHeadless then
                _G.AdaptApplyHeadless(model, _G.AdaptHeadlessEnabled == true)
            end
            if _G.AdaptApplyKorblox then
                _G.AdaptApplyKorblox(model, _G.AdaptKorbloxEnabled == true)
            end
        end)
        setRealHidden(true)
        buildPairs(char, model)
        startMirror()
        startFirstPerson()
        status("ACTIVE - " .. tostring(username))
    end
    _G.AdaptAvatarChangerSpawn = spawnAvatar
    _G.AdaptAvatarChangerRemove = function()
        destroyOverlay()
        setRealHidden(false)
        XAC.lastUserId = nil
        XAC.lastUsername = nil
        _G.AdaptAvatarChangerCleared = true
    end
    _G.AdaptAvatarChangerResolve = resolve
    _G.AdaptOpenAvatarChanger = function()
        local old = PlayerGui:FindFirstChild("AdaptAvatarChangerGallery")
        if old then old:Destroy() end
        local sg = Instance.new("ScreenGui")
        sg.Name = "AdaptAvatarChangerGallery"
        sg.IgnoreGuiInset = true
        sg.ResetOnSpawn = false
        sg.DisplayOrder = 99999
        sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        safeParentGui(sg)
        local shade = Instance.new("TextButton")
        shade.Text = ""
        shade.AutoButtonColor = false
        shade.BackgroundColor3 = Color3.fromRGB(0,0,0)
        shade.BackgroundTransparency = 0.25
        shade.Size = UDim2.fromScale(1,1)
        shade.ZIndex = 1
        shade.Parent = sg
        local panel = Instance.new("Frame")
        panel.AnchorPoint = Vector2.new(0.5,0.5)
        panel.Position = UDim2.fromScale(0.5,0.5)
        panel.Size = UDim2.new(0, 620, 0, 500)
        panel.BackgroundColor3 = Color3.fromRGB(10,10,15)
        panel.BackgroundTransparency = 0.04
        panel.BorderSizePixel = 0
        panel.ZIndex = 2
        panel.Parent = sg
        corner(panel,16)
        stroke(panel,COLORS.strokeSoft,1.2,0.15)
        pcall(function()
            local bg = Main and Main:FindFirstChild("CustomBackground")
            if bg and bg:IsA("ImageLabel") and bg.Visible and bg.Image ~= "" then
                local pbg = bg:Clone()
                pbg.Name = "PanelBackground"
                pbg.Size = UDim2.fromScale(1,1)
                pbg.Position = UDim2.fromScale(0,0)
                pbg.ZIndex = 2
                pbg.ImageTransparency = math.max(bg.ImageTransparency,0.18)
                pbg.Parent = panel
                corner(pbg,16)
            end
        end)
        local title = Instance.new("TextLabel")
        title.BackgroundTransparency = 1
        title.Text = "APEX AVATAR CHANGER"
        title.TextColor3 = COLORS.white
        title.Font = Enum.Font.GothamMedium
        title.TextSize = 19
        title.TextXAlignment = Enum.TextXAlignment.Left
        title.Position = UDim2.new(0,18,0,10)
        title.Size = UDim2.new(1,-70,0,38)
        title.ZIndex = 4
        title.Parent = panel
        local close = Instance.new("TextButton")
        close.Text = "X"
        close.Font = Enum.Font.GothamMedium
        close.TextSize = 11
        close.TextColor3 = COLORS.white
        close.BackgroundColor3 = Color3.fromRGB(16,16,22)
        close.Size = UDim2.fromOffset(34,30)
        close.Position = UDim2.new(1,-46,0,14)
        close.ZIndex = 5
        close.Parent = panel
        corner(close,9)
        stroke(close,COLORS.strokeSoft,1,0.45)
        local input = Instance.new("TextBox")
        input.PlaceholderText = "SEARCH ANY ROBLOX USER..."
        input.ClearTextOnFocus = false
        input.Text = ""
        input.Font = Enum.Font.GothamMedium
        input.TextSize = 11
        input.TextColor3 = COLORS.white
        input.PlaceholderColor3 = Color3.fromRGB(140,140,150)
        input.BackgroundColor3 = Color3.fromRGB(16,16,22)
        input.BackgroundTransparency = 0.06
        input.Position = UDim2.new(0,18,0,58)
        input.Size = UDim2.new(1,-36,0,36)
        input.ZIndex = 4
        input.Parent = panel
        corner(input,9)
        stroke(input,COLORS.strokeSoft,1,0.5)
        local sectionLabel = Instance.new("TextLabel")
        sectionLabel.BackgroundTransparency = 1
        sectionLabel.Text = "FEATURED"
        sectionLabel.TextColor3 = COLORS.white
        sectionLabel.Font = Enum.Font.GothamMedium
        sectionLabel.TextSize = 10
        sectionLabel.TextXAlignment = Enum.TextXAlignment.Left
        sectionLabel.Position = UDim2.new(0,18,0,98)
        sectionLabel.Size = UDim2.new(1,-36,0,20)
        sectionLabel.ZIndex = 4
        sectionLabel.Parent = panel
        local status = Instance.new("TextLabel")
        status.BackgroundTransparency = 1
        status.Text = "LOADING FEATURED..."
        status.TextColor3 = Color3.fromRGB(180,180,190)
        status.Font = Enum.Font.GothamMedium
        status.TextSize = 9
        status.TextXAlignment = Enum.TextXAlignment.Left
        status.Position = UDim2.new(0,18,1,-28)
        status.Size = UDim2.new(1,-36,0,20)
        status.ZIndex = 4
        status.Parent = panel
        status.Size = UDim2.new(1,-190,0,20)
        local removeAvatarBtn = Instance.new("TextButton")
        removeAvatarBtn.Name = "RemoveAvatarButton"
        removeAvatarBtn.Text = "REMOVE AVATAR"
        removeAvatarBtn.Font = Enum.Font.GothamMedium
        removeAvatarBtn.TextSize = 9
        removeAvatarBtn.TextColor3 = Color3.fromRGB(255,255,255)
        removeAvatarBtn.BackgroundColor3 = Color3.fromRGB(170,35,35)
        removeAvatarBtn.BackgroundTransparency = 0
        removeAvatarBtn.BorderSizePixel = 0
        removeAvatarBtn.Position = UDim2.new(1,-168,1,-34)
        removeAvatarBtn.Size = UDim2.new(0,150,0,26)
        removeAvatarBtn.ZIndex = 6
        removeAvatarBtn.Parent = panel
        corner(removeAvatarBtn,8)
        stroke(removeAvatarBtn,Color3.fromRGB(235,75,75),1,0.15)
        removeAvatarBtn.MouseButton1Click:Connect(function()
            if _G.AdaptAvatarChangerRemove then
                pcall(_G.AdaptAvatarChangerRemove)
                status.Text = "AVATAR REMOVED"
            else
                status.Text = "REMOVE FAILED"
            end
        end)
        local scroll = Instance.new("ScrollingFrame")
        scroll.BackgroundTransparency = 1
        scroll.BorderSizePixel = 0
        scroll.Position = UDim2.new(0,12,0,122)
        scroll.Size = UDim2.new(1,-24,1,-160)
        scroll.ScrollBarThickness = 4
        scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
        scroll.CanvasSize = UDim2.new(0,0,0,0)
        scroll.ZIndex = 4
        scroll.Parent = panel
        local grid = Instance.new("UIGridLayout")
        grid.CellSize = UDim2.fromOffset(132,160)
        grid.CellPadding = UDim2.fromOffset(10,10)
        grid.HorizontalAlignment = Enum.HorizontalAlignment.Center
        grid.SortOrder = Enum.SortOrder.LayoutOrder
        grid.Parent = scroll
        local famousSeeds = {
            "Roblox","Builderman","KreekCraft","Flamingo","ItsFunneh",
            "DenisDaily","RussoTalks","MeganPlays","LeahAshe","Thinknoodles",
            "SharkBlox","InquisitorMaster","GamingWithKev","Sketch","Bandites",
            "TanqR","DVPlays","NightFoxx","iamSanna","Temprist",
            "MiniToon","asimo3089","badcc","NewFissy","Coeptus",
            "Wolfpaq","BelowNatural","callmehbob"
        }
        local featuredUsers = {}
        local searchResults = {}
        local searchToken = 0
        local function clearCards()
            for _, child in ipairs(scroll:GetChildren()) do
                if child:IsA("GuiButton") then child:Destroy() end
            end
        end
        local function addCard(userData, order)
            local card = Instance.new("TextButton")
            card.Text = ""
            card.AutoButtonColor = false
            card.BackgroundColor3 = Color3.fromRGB(16,16,22)
            card.BackgroundTransparency = 0.07
            card.BorderSizePixel = 0
            card.LayoutOrder = order
            card.ZIndex = 5
            card.Parent = scroll
            corner(card,11)
            stroke(card,COLORS.strokeSoft,1,0.55)
            local thumb = Instance.new("ImageLabel")
            thumb.BackgroundColor3 = Color3.fromRGB(10,10,14)
            thumb.BackgroundTransparency = 0.08
            thumb.BorderSizePixel = 0
            thumb.Position = UDim2.new(0,8,0,8)
            thumb.Size = UDim2.new(1,-16,0,108)
            thumb.ScaleType = Enum.ScaleType.Crop
            thumb.Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(userData.id) .. "&w=150&h=150"
            thumb.ZIndex = 6
            thumb.Parent = card
            corner(thumb,9)
            if userData.hasVerifiedBadge == true then
                local verified = Instance.new("TextLabel")
                verified.BackgroundColor3 = Color3.fromRGB(255,255,255)
                verified.BackgroundTransparency = 0.08
                verified.Text = "✓"
                verified.TextColor3 = Color3.fromRGB(10,10,15)
                verified.Font = Enum.Font.GothamMedium
                verified.TextSize = 12
                verified.Size = UDim2.fromOffset(20,20)
                verified.Position = UDim2.new(1,-26,0,14)
                verified.ZIndex = 8
                verified.Parent = card
                corner(verified,999)
            end
            local display = Instance.new("TextLabel")
            display.BackgroundTransparency = 1
            display.Text = tostring(userData.displayName or userData.name)
            display.TextColor3 = COLORS.white
            display.Font = Enum.Font.GothamMedium
            display.TextSize = 9
            display.TextWrapped = true
            display.TextXAlignment = Enum.TextXAlignment.Center
            display.Position = UDim2.new(0,5,0,119)
            display.Size = UDim2.new(1,-10,0,17)
            display.ZIndex = 6
            display.Parent = card
            local username = Instance.new("TextLabel")
            username.BackgroundTransparency = 1
            username.Text = "@" .. tostring(userData.name)
            username.TextColor3 = Color3.fromRGB(160,160,175)
            username.Font = Enum.Font.GothamMedium
            username.TextSize = 9
            username.TextXAlignment = Enum.TextXAlignment.Center
            username.Position = UDim2.new(0,5,0,137)
            username.Size = UDim2.new(1,-10,0,15)
            username.ZIndex = 6
            username.Parent = card
            card.MouseButton1Click:Connect(function()
                spawnAvatar(userData.id, userData.name, function(v)
                    status.Text = tostring(v)
                end)
                task.defer(function()
                    if sg and sg.Parent then
                        sg:Destroy()
                    end
                end)
            end)
        end
        local function renderFeatured()
            clearCards()
            sectionLabel.Text = "FEATURED"
            local count = 0
            for _, u in ipairs(featuredUsers) do
                count += 1
                addCard(u, count)
            end
            status.Text = tostring(count) .. " FEATURED AVATARS"
        end
        local function renderSearch()
            clearCards()
            sectionLabel.Text = "SEARCH RESULTS"
            local count = 0
            for _, u in ipairs(searchResults) do
                count += 1
                addCard(u, count)
            end
            status.Text = tostring(count) .. " RESULTS"
        end
        local function searchAnyUser(query)
            query = tostring(query or ""):gsub("^%s+",""):gsub("%s+$","")
            searchToken += 1
            local myToken = searchToken
            if query == "" then
                searchResults = {}
                renderFeatured()
                return
            end
            status.Text = "SEARCHING..."
            sectionLabel.Text = "SEARCH RESULTS"
            task.spawn(function()
                local results = {}
                local okId, uid = pcall(function()
                    return Players:GetUserIdFromNameAsync(query)
                end)
                if myToken ~= searchToken then return end
                if okId and uid and uid > 0 then
                    local okInfo, body = pcall(function()
                        return game:HttpGet("https://users.roblox.com/v1/users/" .. tostring(uid))
                    end)
                    if okInfo and body and body ~= "" then
                        local okJson, data = pcall(function()
                            return HttpService:JSONDecode(body)
                        end)
                        if okJson and type(data) == "table" then
                            table.insert(results, {
                                id = tonumber(data.id) or uid,
                                name = tostring(data.name or query),
                                displayName = tostring(data.displayName or data.name or query),
                                hasVerifiedBadge = data.hasVerifiedBadge == true
                            })
                        end
                    end
                end
                local encoded = HttpService:UrlEncode(query)
                local okSearch, body = pcall(function()
                    return game:HttpGet(
                        "https://users.roblox.com/v1/users/search?keyword=" ..
                        encoded .. "&limit=20"
                    )
                end)
                if myToken ~= searchToken then return end
                if okSearch and body and body ~= "" then
                    local okJson, data = pcall(function()
                        return HttpService:JSONDecode(body)
                    end)
                    if okJson and type(data) == "table" and type(data.data) == "table" then
                        local seen = {}
                        for _, r in ipairs(results) do seen[r.id] = true end
                        for _, item in ipairs(data.data) do
                            local id = tonumber(item.id)
                            if id and not seen[id] then
                                seen[id] = true
                                table.insert(results, {
                                    id = id,
                                    name = tostring(item.name or id),
                                    displayName = tostring(item.displayName or item.name or id),
                                    hasVerifiedBadge = item.hasVerifiedBadge == true
                                })
                            end
                        end
                    end
                end
                if myToken ~= searchToken then return end
                searchResults = results
                renderSearch()
            end)
        end
        input:GetPropertyChangedSignal("Text"):Connect(function()
            local current = input.Text
            task.delay(0.18, function()
                if input.Text == current then
                    searchAnyUser(current)
                end
            end)
        end)
        close.MouseButton1Click:Connect(function()
            sg:Destroy()
        end)
        task.spawn(function()
            local pending = #famousSeeds
            local seen = {}
            if pending == 0 then
                status.Text = "NO FEATURED USERS"
                return
            end
            for _, seedName in ipairs(famousSeeds) do
                task.spawn(function()
                    local okId, uid = pcall(function()
                        return Players:GetUserIdFromNameAsync(seedName)
                    end)
                    if okId and uid and uid > 0 and not seen[uid] then
                        seen[uid] = true
                        local okInfo, body = pcall(function()
                            return game:HttpGet("https://users.roblox.com/v1/users/" .. tostring(uid))
                        end)
                        if okInfo and body and body ~= "" then
                            local okJson, data = pcall(function()
                                return HttpService:JSONDecode(body)
                            end)
                            if okJson and type(data) == "table" then
                                table.insert(featuredUsers, {
                                    id = tonumber(data.id) or uid,
                                    name = tostring(data.name or seedName),
                                    displayName = tostring(data.displayName or data.name or seedName),
                                    hasVerifiedBadge = data.hasVerifiedBadge == true
                                })
                                table.sort(featuredUsers, function(a,b)
                                    return string.lower(a.displayName or a.name)
                                        < string.lower(b.displayName or b.name)
                                end)
                                if input.Text == "" and sg.Parent then
                                    renderFeatured()
                                end
                            end
                        end
                    end
                    pending -= 1
                    if pending <= 0 and input.Text == "" and sg.Parent then
                        renderFeatured()
                    end
                end)
            end
        end)
    end
    LP.CharacterAdded:Connect(function()
        task.wait(0.35)
        if XAC.lastUserId then
            local uid, name = XAC.lastUserId, XAC.lastUsername
            task.defer(function()
                spawnAvatar(uid,name or tostring(uid),function() end)
            end)
        end
    end)
    task.defer(function()
        task.wait(0.5)
        if XAC.lastUserId and LP.Character then
            spawnAvatar(XAC.lastUserId, XAC.lastUsername or tostring(XAC.lastUserId), function() end)
        end
    end)
end
_G.AdaptInstallAvatarChanger()
_G.AdaptInstallAvatarChanger = nil
if _G.AdaptAvatarChangerState then
    _G.AdaptAvatarChangerState.lastUserId = _G.AdaptSavedAvatarChangerUserId
    _G.AdaptAvatarChangerState.lastUsername = (_G.AdaptSavedAvatarChangerUsername ~= "" and _G.AdaptSavedAvatarChangerUsername) or nil
end
do
    local originalApplyHeadless = _G.AdaptApplyHeadless
    local originalApplyKorblox = _G.AdaptApplyKorblox
    local originalApplyCharacterVisuals = _G.AdaptApplyCharacterVisuals
    if originalApplyHeadless then
        _G.AdaptApplyHeadless = function(char, enabled)
            originalApplyHeadless(char, enabled)
            local state = _G.AdaptAvatarChangerState
            local overlay = state and state.model
            if overlay and overlay.Parent and overlay ~= char then
                pcall(function()
                    originalApplyHeadless(overlay, enabled)
                end)
            end
        end
    end
    if originalApplyKorblox then
        _G.AdaptApplyKorblox = function(char, enabled)
            originalApplyKorblox(char, enabled)
            local state = _G.AdaptAvatarChangerState
            local overlay = state and state.model
            if overlay and overlay.Parent and overlay ~= char then
                pcall(function()
                    originalApplyKorblox(overlay, enabled)
                end)
            end
        end
    end
    if originalApplyCharacterVisuals then
        _G.AdaptApplyCharacterVisuals = function(char)
            originalApplyCharacterVisuals(char)
            local state = _G.AdaptAvatarChangerState
            local overlay = state and state.model
            if overlay and overlay.Parent and overlay ~= char then
                pcall(function()
                    if originalApplyHeadless then
                        originalApplyHeadless(overlay, _G.AdaptHeadlessEnabled == true)
                    end
                    if originalApplyKorblox then
                        originalApplyKorblox(overlay, _G.AdaptKorbloxEnabled == true)
                    end
                end)
            end
        end
    end
end
function __AdaptDuelsSetupVisualsUI()
local Utility = pages.VISUALS
local skyThemes = SKY_PRESETS_LIST or {"Off", "Night", "Aurora", "Sunset", "Galaxy", "Tech", "Sakura"}
local skyIndex = 1
for i, name in ipairs(skyThemes) do if name == skyTheme then skyIndex = i break end end
function skyThemeSelectorRow(parent, order)
local row = Instance.new("Frame")
row.Name = "Sky Theme"
row.ZIndex = 4
row.Size = UDim2.new(1,-4,0,52)
row.BackgroundTransparency = 1
row.BorderSizePixel = 0
row.LayoutOrder = order
row.Parent = parent
local label = Instance.new("TextLabel")
label.Name = "Label"
label.ZIndex = 5
label.Position = UDim2.new(0,2,0,0)
label.Size = UDim2.new(1,0,0,16)
label.BackgroundTransparency = 1
label.Text = "Sky Theme"
label.TextColor3 = Color3.fromRGB(255,255,255)
label.TextSize = 12
label.Font = Enum.Font.GothamBlack
label.TextXAlignment = Enum.TextXAlignment.Left
label.Parent = row
local left = Instance.new("TextButton")
left.Name = "SkyLeft"
left.ZIndex = 6
left.Position = UDim2.new(0,0,0,22)
left.Size = UDim2.new(0,44,0,25)
left.BackgroundColor3 = Color3.fromRGB(8,8,12)
left.BackgroundTransparency = 0.5
left.BorderSizePixel = 0
left.Text = "<"
left.TextColor3 = Color3.fromRGB(255,255,255)
left.TextSize = 12
left.Font = Enum.Font.GothamMedium
left.AutoButtonColor = false
left.Parent = row
corner(left,7)
stroke(left,COLORS.strokeSoft,1,0.45)
local value = Instance.new("TextButton")
value.Name = "SkyValue"
value.ZIndex = 6
value.Position = UDim2.new(0,48,0,22)
value.Size = UDim2.new(1,-96,0,28)
value.BackgroundColor3 = Color3.fromRGB(8,8,12)
value.BackgroundTransparency = 0.5
value.BorderSizePixel = 0
value.Text = skyThemes[skyIndex]
value.TextColor3 = Color3.fromRGB(255,255,255)
value.TextSize = 12
value.Font = Enum.Font.GothamMedium
value.AutoButtonColor = false
value.Parent = row
corner(value,7)
stroke(value,COLORS.strokeSoft,1,0.45)
skyValueLabel = value
local right = Instance.new("TextButton")
right.Name = "SkyRight"
right.ZIndex = 6
right.Position = UDim2.new(1,-44,0,22)
right.Size = UDim2.new(0,44,0,25)
right.BackgroundColor3 = Color3.fromRGB(8,8,12)
right.BackgroundTransparency = 0.5
right.BorderSizePixel = 0
right.Text = ">"
right.TextColor3 = Color3.fromRGB(255,255,255)
right.TextSize = 12
right.Font = Enum.Font.GothamMedium
right.AutoButtonColor = false
right.Parent = row
corner(right,7)
stroke(right,COLORS.strokeSoft,1,0.45)
local function setSkyIndex(nextIndex)
if nextIndex < 1 then nextIndex = #skyThemes end
if nextIndex > #skyThemes then nextIndex = 1 end
skyIndex = nextIndex
skyTheme = skyThemes[skyIndex]
if applyCustomSky then applyCustomSky(skyTheme) end
if skyValueLabel then skyValueLabel.Text = skyTheme end
end
left.Activated:Connect(function() setSkyIndex(skyIndex - 1) end)
right.Activated:Connect(function() setSkyIndex(skyIndex + 1) end)
return row
end
section(Utility, "CHARACTER VISUALS", -3)
_, _G.AdaptHeadlessVisual = toggleRow(Utility, "Headless", _G.AdaptHeadlessEnabled, -2)
_G.AdaptHeadlessRow = Utility:FindFirstChild("Headless")
_G.AdaptHeadlessButton = _G.AdaptHeadlessRow and _G.AdaptHeadlessRow:FindFirstChild("ToggleButton")
if _G.AdaptHeadlessButton then
_G.AdaptHeadlessButton.Activated:Connect(function()
_G.AdaptHeadlessEnabled = not _G.AdaptHeadlessEnabled
_G.AdaptApplyHeadless(LP.Character, _G.AdaptHeadlessEnabled)
if _G.AdaptHeadlessVisual then _G.AdaptHeadlessVisual(_G.AdaptHeadlessEnabled) end
do end
end)
end
_, _G.AdaptKorbloxVisual = toggleRow(Utility, "Korblox", _G.AdaptKorbloxEnabled, -1)
_G.AdaptKorbloxRow = Utility:FindFirstChild("Korblox")
_G.AdaptKorbloxButton = _G.AdaptKorbloxRow and _G.AdaptKorbloxRow:FindFirstChild("ToggleButton")
if _G.AdaptKorbloxButton then
_G.AdaptKorbloxButton.Activated:Connect(function()
_G.AdaptKorbloxEnabled = not _G.AdaptKorbloxEnabled
_G.AdaptApplyKorblox(LP.Character, _G.AdaptKorbloxEnabled)
if _G.AdaptKorbloxVisual then _G.AdaptKorbloxVisual(_G.AdaptKorbloxEnabled) end
do end
end)
end
task.defer(function()
task.wait(0.8)
_G.AdaptApplyCharacterVisuals(LP.Character)
if _G.AdaptHeadlessVisual then _G.AdaptHeadlessVisual(_G.AdaptHeadlessEnabled) end
if _G.AdaptKorbloxVisual then _G.AdaptKorbloxVisual(_G.AdaptKorbloxEnabled) end
end)
section(Utility, "ESP", 1)
do
local espRow, setESPVisual = toggleRow(Utility, "ESP", espEnabled, 2)
setPlayerESPVisual = setESPVisual
_aceBtn = espRow and espRow:FindFirstChild("ToggleButton")
if _aceBtn then
_aceBtn.Activated:Connect(function()
espEnabled = not espEnabled
if espEnabled then
if startPlayerESP then startPlayerESP() end
if BoxedESPOptions then BoxedESPOptions.box = false end
else
if stopPlayerESP then stopPlayerESP() end
if BoxedESPOptions then BoxedESPOptions.box = false end
end
if refreshBoxedESP then refreshBoxedESP() end
if setESPVisual then setESPVisual(espEnabled) end
do end
end)
end
end
section(Utility, "SKY THEME", 5)
skyThemeSelectorRow(Utility, 6)
animationPackRow(Utility, 7)
section(Utility, "PERFORMANCE", 8)
do
local row, setVisual = toggleRow(Utility, "Stretch Rez", fpsBoostEnabled, 8)
setFPSBoostVisual = setVisual
_aceBtn = row and row:FindFirstChild("ToggleButton")
if _aceBtn then
_aceBtn.Activated:Connect(function()
fpsBoostEnabled = not fpsBoostEnabled
if fpsBoostEnabled then enableStretchRez() else disableStretchRez() end
if setVisual then setVisual(fpsBoostEnabled) end
do end
end)
end
end
do
local row, setVisual = toggleRow(Utility, "Anti Lag", antiLagVisualEnabled, 10)
setAntiLagVisual = setVisual
_aceBtn = row and row:FindFirstChild("ToggleButton")
if _aceBtn then
_aceBtn.Activated:Connect(function()
if antiLagVisualEnabled then disableAntiLag() else enableAntiLag() end
if setVisual then setVisual(antiLagVisualEnabled) end
do end
end)
end
end
do
local row, setVisual = _G.AdaptActionToggleRow(Utility, "Nuke Optimiser", nukeOptimiserEnabled, 11)
setNukeOptimiserVisual = setVisual
_aceBtn = row and row:FindFirstChild("ToggleButton")
if _aceBtn then
_aceBtn.Activated:Connect(function()
if nukeOptimiserEnabled then disableNukeOptimizer() else enableNukeOptimizer() end
if setVisual then setVisual(nukeOptimiserEnabled) end
do end
end)
end
end
section(Utility, "CAMERA", 12)
do
local row, setVisual = toggleRow(Utility, "FOV", fovEnabled, 13)
setFOVVisual = setVisual
_aceBtn = row and row:FindFirstChild("ToggleButton")
if _aceBtn then
_aceBtn.Activated:Connect(function()
if fovEnabled then disableCustomFov() else enableCustomFov() end
if setVisual then setVisual(fovEnabled) end
do end
end)
end
end
do
local _, box = textboxRow(Utility, "FOV Value", tostring(fovValue), 14)
box.FocusLost:Connect(function()
local v = tonumber(box.Text)
if v and v >= 30 and v <= 120 then
fovValue = v
if fovEnabled and workspace.CurrentCamera then workspace.CurrentCamera.FieldOfView = fovValue end
end
box.Text = tostring(fovValue)
do end
end)
end
do
local row, setVisual = toggleRow(Utility, "No Cam Collision", noCamCollisionEnabled, 15)
setNoCamCollisionVisual = setVisual
_aceBtn = row and row:FindFirstChild("ToggleButton")
if _aceBtn then
_aceBtn.Activated:Connect(function()
if noCamCollisionEnabled then disableNoCamCollision() else enableNoCamCollision() end
if setVisual then setVisual(noCamCollisionEnabled) end
do end
end)
end
end
end
task.wait()
__AdaptDuelsSetupVisualsUI()
function _G.AdaptRestoreFonts()
    if _G.AdaptFontAddedConn then
        pcall(function() _G.AdaptFontAddedConn:Disconnect() end)
        _G.AdaptFontAddedConn = nil
    end
    if _G.AdaptFontBackup then
        for obj, oldFont in pairs(_G.AdaptFontBackup) do
            pcall(function()
                if obj and obj.Parent then obj.Font = oldFont end
            end)
        end
    end
    _G.AdaptFontBackup = {}
end
function _G.AdaptFontEnum(name)
    if name == "Coding Font" then return Enum.Font.GothamMedium end
    if name == "Summer" then return Enum.Font.GothamMedium end
    if name == "Beachy" then return Enum.Font.GothamMedium end
    if name == "Scary" then return Enum.Font.GothamMedium end
    if name == "Bangers" then return Enum.Font.GothamMedium end
    return nil
end
function _G.AdaptApplyFontToObject(obj)
    if not obj then return end
    if not (obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox")) then return end
    if not _G.AdaptFontBackup then _G.AdaptFontBackup = {} end
    if _G.AdaptFontBackup[obj] == nil then
        pcall(function() _G.AdaptFontBackup[obj] = obj.Font end)
    end
    local f = _G.AdaptFontEnum(_G.AdaptCustomFontSelected or "None")
    if f then pcall(function() obj.Font = f end) end
end
function _G.AdaptApplyCustomFont(name)
    _G.AdaptRestoreFonts()
    _G.AdaptCustomFontSelected = name or "None"
    customFontVisualEnabled = _G.AdaptCustomFontSelected ~= "None"
    if customFontVisualEnabled then
        for _, obj in ipairs(PlayerGui:GetDescendants()) do
            _G.AdaptApplyFontToObject(obj)
        end
        _G.AdaptFontAddedConn = PlayerGui.DescendantAdded:Connect(function(obj)
            if (_G.AdaptCustomFontSelected or "None") ~= "None" then
                _G.AdaptApplyFontToObject(obj)
            end
        end)
    end
    pcall(function()
        if saveAdaptConfig then saveAdaptConfig() end
    end)
end
function _G.AdaptInstallFontRow()
    local targetPage = MenuCustomize or pages.MENU
    if not targetPage or not targetPage.Parent then return end
    local old = targetPage:FindFirstChild("Custom Font")
    if old then old:Destroy() end
    local row = Instance.new("Frame")
    row.Name = "Custom Font"
    row.BackgroundColor3 = COLORS.row
    row.BackgroundTransparency = 0.22
    row.Size = UDim2.new(1, -4, 0, 138)
    row.BorderSizePixel = 0
    row.LayoutOrder = 2
    row.ZIndex = 4
    row.Parent = targetPage
    corner(row,10)
    stroke(row,COLORS.strokeSoft,1.15,0.32)
    local title = Instance.new("TextLabel")
    title.Name = "Label"
    title.BackgroundTransparency = 1
    title.Text = "Custom Font"
    title.TextColor3 = COLORS.white
    title.TextSize = 11
    title.Font = Enum.Font.GothamMedium
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Position = UDim2.new(0,12,0,7)
    title.Size = UDim2.new(1,-24,0,20)
    title.ZIndex = 5
    title.Parent = row
    local names = {"None","Coding Font","Summer","Beachy","Scary","Bangers"}
    local function getPreviewFont(name)
        if name == "Coding Font" then return Enum.Font.GothamMedium end
        if name == "Summer" then return Enum.Font.GothamMedium end
        if name == "Beachy" then return Enum.Font.GothamMedium end
        if name == "Scary" then return Enum.Font.GothamMedium end
        if name == "Bangers" then return Enum.Font.GothamMedium end
        return Enum.Font.GothamMedium
    end
    local buttons = {}
    local function refreshSelected()
        for name, btn in pairs(buttons) do
            local selected = name == (_G.AdaptCustomFontSelected or "None")
            btn.BackgroundTransparency = selected and 0.03 or 0.18
            local st = btn:FindFirstChildOfClass("UIStroke")
            if st then
                st.Transparency = selected and 0.05 or 0.5
                st.Thickness = selected and 1.4 or 1
            end
        end
    end
    for i, name in ipairs(names) do
        local col = (i - 1) % 3
        local rowIndex = math.floor((i - 1) / 3)
        local btn = Instance.new("TextButton")
        btn.Name = "Font_" .. name
        btn.BackgroundColor3 = Color3.fromRGB(10,10,14)
        btn.BackgroundTransparency = 0.5
        btn.BorderSizePixel = 0
        btn.Text = "Abc"
        btn.TextColor3 = COLORS.white
        btn.TextSize = 18
        btn.Font = getPreviewFont(name)
        btn.AutoButtonColor = false
        btn.Size = UDim2.new(0, 92, 0, 42)
        btn.Position = UDim2.new(0, 12 + col * 98, 0, 34 + rowIndex * 48)
        btn.ZIndex = 6
        btn.Parent = row
        corner(btn,8)
        stroke(btn,COLORS.strokeSoft,1,0.5)
        local nameLabel = Instance.new("TextLabel")
        nameLabel.BackgroundTransparency = 1
        nameLabel.Text = name
        nameLabel.TextColor3 = COLORS.white
        nameLabel.TextTransparency = 0.22
        nameLabel.TextSize = 8
        nameLabel.Font = Enum.Font.GothamMedium
        nameLabel.Size = UDim2.new(1,0,0,12)
        nameLabel.Position = UDim2.new(0,0,1,-13)
        nameLabel.ZIndex = 7
        nameLabel.Parent = btn
        buttons[name] = btn
        btn.MouseButton1Click:Connect(function()
            pcall(function()
                _G.AdaptApplyCustomFont(name)
            end)
            refreshSelected()
        end)
    end
    refreshSelected()
end
Settings = pages.SETTINGS
aceGuiScaleValue = AdaptAutoMobile and 0.67 or 1.00
aceGuiScaleValue = math.clamp(aceGuiScaleValue, 0.50, 1.50)
_G.AdaptGuiScaleValue = aceGuiScaleValue
aceProgressBarScaleValue = AdaptAutoMobile and 0.83 or 1.00
aceMainScale = Main:FindFirstChild("AdaptMainScale") or Instance.new("UIScale")
aceMainScale.Name = "AdaptMainScale"
aceMainScale.Scale = aceGuiScaleValue
aceMainScale.Parent = Main
local function applyAdaptProgressBarScale()
local sg = PlayerGui:FindFirstChild("StealBarGui")
local bar = sg and sg:FindFirstChild("StealBar")
if not bar then return end
local sc = bar:FindFirstChild("AdaptProgressBarScale") or Instance.new("UIScale")
sc.Name = "AdaptProgressBarScale"
sc.Scale = aceProgressBarScaleValue
sc.Parent = bar
end
_G.__AdaptDuelsSetupSettingsUI = function()
section(MenuCustomize, "MENU CUSTOMIZE", 1)
local bgRow = Instance.new("Frame")
bgRow.Name = "Background Image Picker"
bgRow.BackgroundColor3 = Color3.fromRGB(0,0,0)
bgRow.BackgroundTransparency = 0.3
bgRow.Size = UDim2.new(1,-4,0,52)
bgRow.BorderSizePixel = 0
bgRow.LayoutOrder = 2
bgRow.ZIndex = 4
bgRow.Parent = MenuCustomize
corner(bgRow,11)
stroke(bgRow,Color3.fromRGB(255,255,255),1.25,0.45)
local bgScroll = Instance.new("ScrollingFrame")
bgScroll.Name = "BgScroll"
bgScroll.ZIndex = 5
bgScroll.Size = UDim2.new(1,-56,1,0)
bgScroll.Position = UDim2.new(0.5,0,0,0)
bgScroll.AnchorPoint = Vector2.new(0.5,0)
bgScroll.BackgroundTransparency = 1
bgScroll.BorderSizePixel = 0
bgScroll.ScrollBarThickness = 0
bgScroll.ScrollBarImageTransparency = 1
bgScroll.ScrollingDirection = Enum.ScrollingDirection.X
bgScroll.CanvasSize = UDim2.new(0,0,0,0)
bgScroll.AutomaticCanvasSize = Enum.AutomaticSize.X
bgScroll.Parent = bgRow
local bgList = Instance.new("UIListLayout")
bgList.FillDirection = Enum.FillDirection.Horizontal
bgList.Padding = UDim.new(0,4)
bgList.SortOrder = Enum.SortOrder.LayoutOrder
bgList.VerticalAlignment = Enum.VerticalAlignment.Center
bgList.Parent = bgScroll
local bgPadding = Instance.new("UIPadding")
bgPadding.PaddingLeft = UDim.new(0,4)
bgPadding.PaddingRight = UDim.new(0,4)
bgPadding.Parent = bgScroll
local bgButtons = {}
function updateBackgroundButtons()
for index,button in pairs(bgButtons) do
    local selected = index == currentBackground
    local st = button:FindFirstChildOfClass("UIStroke")
    if st then
        st.Color = selected and Color3.fromRGB(255,255,255) or Color3.fromRGB(80,80,90)
        st.Transparency = selected and 0 or 0.4
        st.Thickness = selected and 1.25 or 1
    end
    if button:IsA("ImageButton") then
        button.ImageTransparency = selected and 0 or 0.22
    end
end
end
function makeNoneButton(index, x, y)
local btn = Instance.new("ImageButton")
btn.Name = "BgThumbNone"
btn.ZIndex = 5
btn.LayoutOrder = 1
btn.Size = UDim2.new(0,42,0,34)
btn.BackgroundColor3 = Color3.fromRGB(0,0,0)
btn.BorderSizePixel = 0
btn.Image = ""
btn.ImageTransparency = 0.22
btn.AutoButtonColor = false
btn.Parent = bgScroll
corner(btn,9)
stroke(btn,Color3.fromRGB(80,80,90),1,0.4)
local noneLabel = Instance.new("TextLabel")
noneLabel.Name = "NoneLabel"
noneLabel.ZIndex = 6
noneLabel.Size = UDim2.new(1,0,1,0)
noneLabel.BackgroundTransparency = 1
noneLabel.Text = "NONE"
noneLabel.TextColor3 = COLORS.white
noneLabel.TextSize = 9
noneLabel.Font = Enum.Font.GothamMedium
noneLabel.Parent = btn
bgButtons[index] = btn
btn.MouseButton1Click:Connect(function()
    applyBackground(index)
    updateBackgroundButtons()
end)
end
function makeImageButton(index, x, y)
local thumb = Instance.new("ImageButton")
thumb.Name = "BgThumb" .. tostring(index)
thumb.ZIndex = 5
thumb.LayoutOrder = index + 1
thumb.Size = UDim2.new(0,42,0,34)
thumb.BackgroundColor3 = Color3.fromRGB(0,0,0)
thumb.BorderSizePixel = 0
thumb.Image = "rbxassetid://" .. tostring(BackgroundIDs[index])
thumb.ImageTransparency = 0.22
thumb.ScaleType = Enum.ScaleType.Crop
thumb.AutoButtonColor = false
thumb.Parent = bgScroll
corner(thumb,9)
stroke(thumb,Color3.fromRGB(80,80,90),1,0.4)
bgButtons[index] = thumb
thumb.MouseButton1Click:Connect(function()
    applyBackground(index)
    updateBackgroundButtons()
end)
end
local bgLeft = Instance.new("TextButton")
bgLeft.Name = "BgArrowLeft"
bgLeft.ZIndex = 8
bgLeft.Position = UDim2.new(0,3,0.5,-17)
bgLeft.Size = UDim2.new(0,22,0,34)
bgLeft.BackgroundColor3 = Color3.fromRGB(18,18,23)
bgLeft.BackgroundTransparency = 0.05
bgLeft.BorderSizePixel = 0
bgLeft.Text = "<"
bgLeft.TextColor3 = COLORS.white
bgLeft.TextSize = 18
bgLeft.Font = Enum.Font.GothamMedium
bgLeft.AutoButtonColor = false
bgLeft.Parent = bgRow
corner(bgLeft,7)
local bgRight = Instance.new("TextButton")
bgRight.Name = "BgArrowRight"
bgRight.ZIndex = 8
bgRight.Position = UDim2.new(1,-25,0.5,-17)
bgRight.Size = UDim2.new(0,22,0,34)
bgRight.BackgroundColor3 = Color3.fromRGB(18,18,23)
bgRight.BackgroundTransparency = 0.05
bgRight.BorderSizePixel = 0
bgRight.Text = ">"
bgRight.TextColor3 = COLORS.white
bgRight.TextSize = 18
bgRight.Font = Enum.Font.GothamMedium
bgRight.AutoButtonColor = false
bgRight.Parent = bgRow
corner(bgRight,7)
bgLeft.MouseButton1Click:Connect(function()
    local pos = bgScroll.CanvasPosition
    TweenService:Create(bgScroll,TweenInfo.new(0.2),{
        CanvasPosition = Vector2.new(math.max(0,pos.X-50),0)
    }):Play()
end)
bgRight.MouseButton1Click:Connect(function()
    local pos = bgScroll.CanvasPosition
    TweenService:Create(bgScroll,TweenInfo.new(0.2),{
        CanvasPosition = Vector2.new(pos.X+50,0)
    }):Play()
end)
function stepperRow(parent, labelText, defaultValue, order, callback, minValue, maxValue)
local row = Instance.new("Frame")
row.Name = labelText
row.BackgroundColor3 = COLORS.row
row.BackgroundTransparency = 0.22
row.Size = UDim2.new(1, -4, 0, 42)
row.BorderSizePixel = 0
row.LayoutOrder = order
row.ZIndex = 4
row.Parent = parent
corner(row, 10)
stroke(row, COLORS.strokeSoft, 1.15, 0.32)
local label = Instance.new("TextLabel")
label.Name = "Label"
label.BackgroundTransparency = 1
label.Text = labelText
label.TextColor3 = Color3.fromRGB(245, 245, 255)
label.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
label.TextStrokeTransparency = 1
label.TextSize = 11
label.Font = Enum.Font.GothamMedium
label.TextXAlignment = Enum.TextXAlignment.Left
label.Position = UDim2.new(0, 12, 0, 0)
label.Size = UDim2.new(1, -155, 1, 0)
label.ZIndex = 5
label.Parent = row
local value = defaultValue
local minus = Instance.new("TextButton")
minus.Name = "Minus"
minus.BackgroundColor3 = Color3.fromRGB(8, 8, 12)
minus.BackgroundTransparency = 0.1
minus.BorderSizePixel = 0
minus.Text = "-"
minus.TextColor3 = Color3.fromRGB(245, 245, 255)
minus.TextSize = 14
minus.Font = Enum.Font.GothamMedium
minus.AutoButtonColor = false
minus.Size = UDim2.new(0, 28, 0, 26)
minus.Position = UDim2.new(1, -118, 0.5, -13)
minus.ZIndex = 6
minus.Parent = row
corner(minus, 7)
stroke(minus, COLORS.strokeSoft, 1, 0.5)
local valueBox = Instance.new("TextLabel")
valueBox.Name = "Value"
valueBox.BackgroundColor3 = Color3.fromRGB(8, 8, 12)
valueBox.BackgroundTransparency = 0.05
valueBox.BorderSizePixel = 0
valueBox.Text = string.format("%.2f", value)
valueBox.TextColor3 = Color3.fromRGB(245, 245, 255)
valueBox.TextSize = 13
valueBox.Font = Enum.Font.GothamMedium
valueBox.TextXAlignment = Enum.TextXAlignment.Center
valueBox.Size = UDim2.new(0, 48, 0, 26)
valueBox.Position = UDim2.new(1, -84, 0.5, -13)
valueBox.ZIndex = 6
valueBox.Parent = row
corner(valueBox, 7)
stroke(valueBox, COLORS.strokeSoft, 1, 0.5)
local plus = Instance.new("TextButton")
plus.Name = "Plus"
plus.BackgroundColor3 = Color3.fromRGB(8, 8, 12)
plus.BackgroundTransparency = 0.1
plus.BorderSizePixel = 0
plus.Text = "+"
plus.TextColor3 = Color3.fromRGB(245, 245, 255)
plus.TextSize = 14
plus.Font = Enum.Font.GothamMedium
plus.AutoButtonColor = false
plus.Size = UDim2.new(0, 28, 0, 26)
plus.Position = UDim2.new(1, -30, 0.5, -13)
plus.ZIndex = 6
plus.Parent = row
corner(plus, 7)
stroke(plus, COLORS.strokeSoft, 1, 0.5)
local function setValue(nextValue)
value = math.clamp(math.floor((nextValue * 100) + 0.5) / 100, minValue or 0.50, maxValue or 1.50)
valueBox.Text = string.format("%.2f", value)
if callback then callback(value) end
end
minus.MouseButton1Click:Connect(function()
setValue(value - 0.05)
end)
plus.MouseButton1Click:Connect(function()
setValue(value + 0.05)
end)
return row
end
makeNoneButton(0, 8, 8)
for index = 1, #BackgroundIDs do
local slot = index
local column = slot % 5
local rowIndex = math.floor(slot / 5)
makeImageButton(index, 8 + (column * 61), 8 + (rowIndex * 48))
end
updateBackgroundButtons()
do
local colorRow = Instance.new("Frame")
colorRow.Name = "ColorThemePicker"
colorRow.BackgroundColor3 = COLORS.row
colorRow.BackgroundTransparency = 0.3
colorRow.BorderSizePixel = 0
colorRow.Size = UDim2.new(1, -4, 0, 34)
colorRow.LayoutOrder = 3
colorRow.ZIndex = 4
colorRow.Parent = MenuCustomize
corner(colorRow, 9)
stroke(colorRow, COLORS.strokeSoft, 1.15, 0.38)
local colorOrder = {"PURPLE","BLUE","RED","PINK","YELLOW","GREY","WHITE","FOREST"}
local activeButton
local function applyThemeColor()
local tint = _G.AdaptThemeColors[_G.AdaptThemeName] or _G.AdaptThemeColors.WHITE
BgImage.ImageColor3 = tint
if _G.AdaptBorderGradient and _G.AdaptBorderSequence then _G.AdaptBorderGradient.Color = _G.AdaptBorderSequence(tint) end
if AdaptLogoAsset then
AdaptLogoAsset.ImageColor3 = tint
end
if TitleSweepText then TitleSweepText.TextColor3 = tint end
if _G.AdaptIntroTitleSweep and _G.AdaptIntroTitleSweep.Parent then
_G.AdaptIntroTitleSweep.TextColor3 = tint
end
THEME_ACCENT = tint
THEME_ACCENT_DIM = Color3.new(tint.R * 0.62, tint.G * 0.62, tint.B * 0.62)
if PlayerESP and PlayerESP.playerData then
for _, data in pairs(PlayerESP.playerData) do
if data.highlight then
data.highlight.FillColor = tint
data.highlight.OutlineColor = tint
end
if data.billboard then
for _, obj in ipairs(data.billboard:GetDescendants()) do
if obj:IsA("TextLabel") then
obj.TextColor3 = tint
end
end
end
end
end
if BoxedESPData then
for _, data in pairs(BoxedESPData) do
if data.box then data.box.Color = tint end
if data.tracer then data.tracer.Color = tint end
end
end
if _G.AdaptApplyMobileButtonImage then
pcall(_G.AdaptApplyMobileButtonImage)
end
if _G.AdaptApplyStealUIImage then
pcall(_G.AdaptApplyStealUIImage)
end
do end
end
for i, colorName in ipairs(colorOrder) do
local btn = Instance.new("TextButton")
btn.Name = colorName
btn.Size = UDim2.new(0, 30, 0, 14)
btn.Position = UDim2.new(0, 8 + ((i - 1) * 36), 0.5, -7)
btn.BackgroundColor3 = _G.AdaptThemeColors[colorName]
btn.BorderSizePixel = 0
btn.Text = ""
btn.AutoButtonColor = false
btn.ZIndex = 6
btn.Parent = colorRow
corner(btn, 4)
local border = stroke(btn, COLORS.white, 1, 0.5)
if colorName == _G.AdaptThemeName then
activeButton = btn
border.Transparency = 0
border.Thickness = 2
end
btn.MouseButton1Click:Connect(function()
if activeButton then
local oldBorder = activeButton:FindFirstChildOfClass("UIStroke")
if oldBorder then
oldBorder.Transparency = 0.5
oldBorder.Thickness = 1
end
end
activeButton = btn
_G.AdaptThemeName = colorName
local newBorder = btn:FindFirstChildOfClass("UIStroke")
if newBorder then
newBorder.Transparency = 0
newBorder.Thickness = 2
end
applyThemeColor()
if _G.AdaptApplyMobileButtonImage then pcall(_G.AdaptApplyMobileButtonImage) end
end)
end
end
stepperRow(Settings, "GUI Scale", aceGuiScaleValue, 6, function(v)
aceGuiScaleValue = v
aceMainScale.Scale = v
do end
end)
section(MenuCustomize, "STEAL UI", 20)
stepperRow(MenuCustomize, "Progress Bar Size", aceProgressBarScaleValue, 7, function(v)
aceProgressBarScaleValue = v
applyAdaptProgressBarScale()
do end
end)
speedKeybindRow(Settings, "Toggle UI", "ToggleUI", 8)
section(Settings, "MOBILE BUTTONS", 4)
do
local row, setVisual = _G.AdaptActionToggleRow(Settings, "Lock GUI", _G.AdaptGuiLocked == true, 9)
setLockGuiVisual = setVisual
local btn = row and row:FindFirstChild("ToggleButton")
if btn then
btn.Activated:Connect(function()
_G.AdaptGuiLocked = not (_G.AdaptGuiLocked == true)
if setVisual then setVisual(_G.AdaptGuiLocked == true) end
if AdaptUpdateGuiLockVisual then AdaptUpdateGuiLockVisual() end
do end
end)
end
end
do
local row, setVisual = _G.AdaptActionToggleRow(Settings, "Hide Mobile Buttons", _G.AdaptHideMobileButtons == true, 10)
setHideMobileButtonsVisual = setVisual
local btn = row and row:FindFirstChild("ToggleButton")
if btn then
btn.Activated:Connect(function()
_G.AdaptHideMobileButtons = not (_G.AdaptHideMobileButtons == true)
if setVisual then setVisual(_G.AdaptHideMobileButtons == true) end
if _G.AdaptApplyMobileButtonsHidden then _G.AdaptApplyMobileButtonsHidden() end
do end
end)
end
end
stepperRow(Settings, "Mobile Buttons Size", tonumber(_G.AdaptMobileButtonScale) or 1.00, 11, function(v)
_G.AdaptMobileButtonScale = math.clamp(tonumber(v) or 0.35, 0.30, 1.35)
if _G.AdaptApplyMobileButtonSize then _G.AdaptApplyMobileButtonSize() end
do end
end, 0.30, 1.35)
do
local row = baseRow(Settings, "Mobile Button Shape", 12)
local shapeButton = Instance.new("TextButton")
shapeButton.Name = "MobileButtonShapeSelector"
shapeButton.BackgroundColor3 = Color3.fromRGB(8, 8, 12)
shapeButton.BackgroundTransparency = 0.05
shapeButton.BorderSizePixel = 0
shapeButton.TextColor3 = Color3.fromRGB(245, 245, 255)
shapeButton.TextSize = 10
shapeButton.Font = Enum.Font.GothamMedium
shapeButton.AutoButtonColor = false
shapeButton.Size = UDim2.new(0, 112, 0, 27)
shapeButton.Position = UDim2.new(1, -122, 0.5, -13)
shapeButton.ZIndex = 7
shapeButton.Parent = row
corner(shapeButton, 7)
stroke(shapeButton, COLORS.strokeSoft, 1, 0.45)
local shapeOrder = {"CIRCLE", "ROUNDED", "SQUARE"}
local shapeDisplay = {CIRCLE = "CIRCLE", ROUNDED = "ROUNDED", SQUARE = "SQUARE"}
local function refreshShapeText()
shapeButton.Text = shapeDisplay[_G.AdaptMobileButtonShape] or "ROUNDED"
end
shapeButton.MouseButton1Click:Connect(function()
local currentIndex = 1
for i, shape in ipairs(shapeOrder) do
if shape == _G.AdaptMobileButtonShape then currentIndex = i break end
end
currentIndex = (currentIndex % #shapeOrder) + 1
_G.AdaptMobileButtonShape = shapeOrder[currentIndex]
refreshShapeText()
if _G.AdaptApplyMobileButtonShape then _G.AdaptApplyMobileButtonShape() end
do end
end)
refreshShapeText()
end
do
function createHorizontalImagePicker(parent, name, layoutOrder, selectedGetter, selectedSetter, assetIds)
assetIds = assetIds or BackgroundIDs
local pickerRow = Instance.new("Frame")
pickerRow.Name = name
pickerRow.ZIndex = 4
pickerRow.Size = UDim2.new(1,-4,0,52)
pickerRow.BackgroundColor3 = Color3.fromRGB(0,0,0)
pickerRow.BackgroundTransparency = 0.3
pickerRow.BorderSizePixel = 0
pickerRow.LayoutOrder = layoutOrder
pickerRow.Parent = parent
corner(pickerRow,11)
stroke(pickerRow,Color3.fromRGB(255,255,255),1.25,0.45)
local scroll = Instance.new("ScrollingFrame")
scroll.Name = "PickerScroll"
scroll.ZIndex = 5
scroll.Size = UDim2.new(1,-56,1,0)
scroll.Position = UDim2.new(0.5,0,0,0)
scroll.AnchorPoint = Vector2.new(0.5,0)
scroll.BackgroundTransparency = 1
scroll.BorderSizePixel = 0
scroll.ScrollBarThickness = 0
scroll.ScrollBarImageTransparency = 1
scroll.ScrollingDirection = Enum.ScrollingDirection.X
scroll.CanvasSize = UDim2.new(0,0,0,0)
scroll.AutomaticCanvasSize = Enum.AutomaticSize.X
scroll.Parent = pickerRow
local list = Instance.new("UIListLayout")
list.FillDirection = Enum.FillDirection.Horizontal
list.Padding = UDim.new(0,4)
list.SortOrder = Enum.SortOrder.LayoutOrder
list.VerticalAlignment = Enum.VerticalAlignment.Center
list.Parent = scroll
local pad = Instance.new("UIPadding")
pad.PaddingLeft = UDim.new(0,4)
pad.PaddingRight = UDim.new(0,4)
pad.Parent = scroll
local buttons = {}
local function selectedIndex()
    local current = tostring(selectedGetter() or "")
    local id = current:match("(%d+)")
    if not id then return 0 end
    for i,assetId in ipairs(assetIds) do
        if tostring(assetId) == tostring(id) then return i end
    end
    return 0
end
local function updateButtons()
    local selected = selectedIndex()
    for index,thumb in pairs(buttons) do
        local on = index == selected
        local st = thumb:FindFirstChildOfClass("UIStroke")
        if st then
            st.Color = on and Color3.fromRGB(255,255,255) or Color3.fromRGB(80,80,90)
            st.Transparency = on and 0 or 0.4
            st.Thickness = on and 1.25 or 1
        end
        thumb.ImageTransparency = on and 0 or 0.22
    end
end
local function choose(index)
    selectedSetter(index == 0 and "" or ("rbxassetid://" .. tostring(assetIds[index])))
    updateButtons()
end
local function makeThumb(index,assetId)
    local thumb = Instance.new("ImageButton")
    thumb.Name = "Thumb" .. tostring(index)
    thumb.ZIndex = 5
    thumb.LayoutOrder = index + 1
    thumb.Size = UDim2.new(0,42,0,34)
    thumb.BackgroundColor3 = Color3.fromRGB(0,0,0)
    thumb.BorderSizePixel = 0
    thumb.Image = assetId and ("rbxassetid://" .. tostring(assetId)) or ""
    thumb.ImageTransparency = 0.22
    thumb.ScaleType = Enum.ScaleType.Crop
    thumb.AutoButtonColor = false
    thumb.Parent = scroll
    corner(thumb,9)
    stroke(thumb,Color3.fromRGB(80,80,90),1,0.4)
    if index == 0 then
        local none = Instance.new("TextLabel")
        none.Name = "NoneLabel"
        none.ZIndex = 6
        none.Size = UDim2.new(1,0,1,0)
        none.BackgroundTransparency = 1
        none.Text = "NONE"
        none.TextColor3 = COLORS.white
        none.TextSize = 9
        none.Font = Enum.Font.GothamMedium
        none.Parent = thumb
    end
    buttons[index] = thumb
    thumb.MouseButton1Click:Connect(function() choose(index) end)
end
makeThumb(0,nil)
for i,id in ipairs(assetIds) do
    makeThumb(i,id)
end
local left = Instance.new("TextButton")
left.ZIndex = 8
left.Position = UDim2.new(0,3,0.5,-17)
left.Size = UDim2.new(0,22,0,34)
left.BackgroundColor3 = Color3.fromRGB(18,18,23)
left.BackgroundTransparency = 0.05
left.BorderSizePixel = 0
left.Text = "<"
left.TextColor3 = COLORS.white
left.TextSize = 18
left.Font = Enum.Font.GothamMedium
left.AutoButtonColor = false
left.Parent = pickerRow
corner(left,7)
local right = Instance.new("TextButton")
right.ZIndex = 8
right.Position = UDim2.new(1,-25,0.5,-17)
right.Size = UDim2.new(0,22,0,34)
right.BackgroundColor3 = Color3.fromRGB(18,18,23)
right.BackgroundTransparency = 0.05
right.BorderSizePixel = 0
right.Text = ">"
right.TextColor3 = COLORS.white
right.TextSize = 18
right.Font = Enum.Font.GothamMedium
right.AutoButtonColor = false
right.Parent = pickerRow
corner(right,7)
left.MouseButton1Click:Connect(function()
    local pos = scroll.CanvasPosition
    TweenService:Create(scroll,TweenInfo.new(0.2),{
        CanvasPosition = Vector2.new(math.max(0,pos.X-50),0)
    }):Play()
end)
right.MouseButton1Click:Connect(function()
    local pos = scroll.CanvasPosition
    TweenService:Create(scroll,TweenInfo.new(0.2),{
        CanvasPosition = Vector2.new(pos.X+50,0)
    }):Play()
end)
updateButtons()
return pickerRow
end
section(Settings, "STEAL UI BACKGROUND IMAGE", 48)
createHorizontalImagePicker(MenuCustomize, "Steal UI Image", 49,
function()
return _G.AdaptStealUIImage
end,
function(value)
_G.AdaptStealUIImage = value
if _G.AdaptApplyStealUIImage then
_G.AdaptApplyStealUIImage()
end
do end
end)
do
local mobilePickerGap = Instance.new("Frame")
mobilePickerGap.Name = "MobilePickerGap"
mobilePickerGap.BackgroundTransparency = 1
mobilePickerGap.BorderSizePixel = 0
mobilePickerGap.Size = UDim2.new(1, 0, 0, 7)
mobilePickerGap.LayoutOrder = 13
mobilePickerGap.Parent = MenuCustomize
end
createHorizontalImagePicker(MenuCustomize, "Mobile Button Image Picker", 14,
function() return _G.AdaptMobileButtonImage end,
function(value)
_G.AdaptMobileButtonImage = value
if _G.AdaptApplyMobileButtonImage then _G.AdaptApplyMobileButtonImage() end
end,
ButtonImageIDs)
end
do
local row = baseRow(Settings, "Reset Mobile Buttons", 15)
local button = Instance.new("TextButton")
button.Name = "ResetMobileButtons"
button.BackgroundColor3 = Color3.fromRGB(232, 232, 238)
button.BackgroundTransparency = 0
button.BorderSizePixel = 0
button.Text = "RESET"
button.TextColor3 = Color3.fromRGB(0, 0, 0)
button.TextSize = 11
button.Font = Enum.Font.GothamMedium
button.AutoButtonColor = false
button.Size = UDim2.new(0, 78, 0, 26)
button.Position = UDim2.new(1, -88, 0.5, -13)
button.ZIndex = 7
button.Parent = row
corner(button, 8)
stroke(button, Color3.fromRGB(255, 255, 255), 1, 0.18)
button.Activated:Connect(function()
if _G.AdaptResetMobileButtons then
_G.AdaptResetMobileButtons()
else
_G.AdaptMobileButtonScale = AdaptAutoMobile and 0.90 or 1.00
_G.AdaptHideMobileButtons = false
if _G.AdaptApplyMobileButtonsHidden then _G.AdaptApplyMobileButtonsHidden() end
if _G.AdaptApplyMobileButtonSize then _G.AdaptApplyMobileButtonSize() end
do end
end
end)
end
section(Settings, "INTRO", 50)
do
local row, setVisual = toggleRow(Settings, "Intro", _introEnabled, 51)
setIntroVisual = setVisual
local btn = row and row:FindFirstChild("ToggleButton")
if btn then
btn.Activated:Connect(function()
_introEnabled = not _introEnabled
if not _introEnabled then stopIntroPlayback(); stopIntroPreview() end
if setIntroVisual then setIntroVisual(_introEnabled) end
do end
end)
end
if setIntroVisual then setIntroVisual(_introEnabled) end
end
do
local row = Instance.new("Frame")
row.Name = "Intro Song"
row.BackgroundColor3 = COLORS.row
row.BackgroundTransparency = 0.22
row.Size = UDim2.new(1, -4, 0, 42)
row.BorderSizePixel = 0
row.LayoutOrder = 52
row.ZIndex = 4
row.Parent = Settings
corner(row, 10)
stroke(row, COLORS.strokeSoft, 1.15, 0.32)
local label = Instance.new("TextLabel")
label.Name = "Label"
label.BackgroundTransparency = 1
label.Text = "Intro Song"
label.TextColor3 = Color3.fromRGB(245,245,255)
label.TextStrokeColor3 = Color3.fromRGB(0,0,0)
label.TextStrokeTransparency = 0.25
label.TextSize = 11
label.Font = Enum.Font.GothamMedium
label.TextXAlignment = Enum.TextXAlignment.Left
label.Position = UDim2.new(0, 12, 0, 0)
label.Size = UDim2.new(1, -145, 1, 0)
label.ZIndex = 5
label.Parent = row
local btn = Instance.new("TextButton")
btn.Name = "Intro Song Button"
btn.BackgroundColor3 = Color3.fromRGB(232,232,238)
btn.BackgroundTransparency = 0
btn.BorderSizePixel = 0
btn.Text = getIntroSongName()
btn.TextColor3 = Color3.fromRGB(0,0,0)
btn.TextSize = 12
btn.Font = Enum.Font.GothamBlack
btn.AutoButtonColor = false
btn.Size = UDim2.new(0, 118, 0, 28)
btn.Position = UDim2.new(1, -128, 0.5, -14)
btn.ZIndex = 6
btn.Parent = row
corner(btn, 8)
stroke(btn, Color3.fromRGB(255,255,255), 1, 0.15)
setIntroSongVisual = function()
    if btn and btn.Parent then
        btn.Text = getIntroSongName()
        btn.TextColor3 = Color3.fromRGB(0,0,0)
    end
end
btn.MouseButton1Click:Connect(function()
    selectedIntroMusic = (tonumber(selectedIntroMusic) or 1) + 1
    if selectedIntroMusic > #ADAPT_INTRO_MUSIC_OPTIONS then
        selectedIntroMusic = 1
    end
    if setIntroSongVisual then setIntroSongVisual() end
    previewIntroMusic(selectedIntroMusic)
    if saveAdaptConfig then pcall(saveAdaptConfig) end
end)
end
section(Settings, "SETTINGS", 999)
local resetHolder = Instance.new("Frame")
resetHolder.Name = "Reset All Settings Holder"
resetHolder.BackgroundTransparency = 1
resetHolder.BorderSizePixel = 0
resetHolder.Size = UDim2.new(1,-4,0,34)
resetHolder.LayoutOrder = 1000
resetHolder.ZIndex = 5
resetHolder.Parent = Settings
local resetBtn = Instance.new("TextButton")
resetBtn.Name = "Reset All Settings"
resetBtn.BackgroundColor3 = COLORS.row
resetBtn.BackgroundTransparency = 0.3
resetBtn.BorderSizePixel = 0
resetBtn.Text = "RESET ALL SETTINGS"
resetBtn.TextColor3 = COLORS.white
resetBtn.TextStrokeTransparency = 1
resetBtn.TextSize = 12
resetBtn.Font = Enum.Font.GothamMedium
resetBtn.AutoButtonColor = false
resetBtn.Size = UDim2.new(1,0,1,0)
resetBtn.Position = UDim2.new(0,0,0,0)
resetBtn.ZIndex = 6
resetBtn.Parent = resetHolder
corner(resetBtn,9)
local resetStroke = Instance.new("UIStroke")
resetStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
resetStroke.Color = Color3.fromRGB(255, 255, 255)
resetStroke.Thickness = 1
resetStroke.Transparency = 0.12
resetStroke.Parent = resetBtn
local resetDefaultBg = COLORS.row
local resetHoverBg = COLORS.row
local resetConfirmBg = COLORS.row
local resetDoneBg = COLORS.row
local resetDefaultText = COLORS.white
local resetConfirmText = COLORS.white
local resetDoneText = COLORS.white
local confirmState = false
local confirmTimer = nil
function setResetDefaultTheme()
confirmState = false
resetBtn.Text = "RESET ALL SETTINGS"
resetBtn.TextColor3 = resetDefaultText
tween(resetBtn, {BackgroundColor3 = resetDefaultBg}, 0.18)
tween(resetStroke, {Color = Color3.fromRGB(255, 255, 255), Transparency = 0.12, Thickness = 1}, 0.18)
end
function setResetConfirmTheme()
resetBtn.Text = "CLICK AGAIN TO CONFIRM"
resetBtn.TextColor3 = resetConfirmText
tween(resetBtn, {BackgroundColor3 = resetConfirmBg}, 0.18)
tween(resetStroke, {Color = resetConfirmText, Transparency = 0.02, Thickness = 1.4}, 0.18)
end
function setResetDoneTheme()
resetBtn.Text = "DONE - REJOINING..."
resetBtn.TextColor3 = resetDoneText
tween(resetBtn, {BackgroundColor3 = resetDoneBg}, 0.18)
tween(resetStroke, {Color = resetDoneText, Transparency = 0.02, Thickness = 1.4}, 0.18)
end
resetBtn.Text = "RESET ALL SETTINGS"
resetBtn.MouseEnter:Connect(function()
if not confirmState then
tween(resetBtn, {BackgroundColor3 = resetHoverBg}, 0.12)
end
end)
local saveHolder = Instance.new("Frame")
saveHolder.Name = "Save Config Holder"
saveHolder.BackgroundTransparency = 1
saveHolder.BorderSizePixel = 0
saveHolder.Size = UDim2.new(1,-4,0,34)
saveHolder.LayoutOrder = 1001
saveHolder.ZIndex = 5
saveHolder.Parent = Settings
local saveBtn = Instance.new("TextButton")
saveBtn.Name = "Save Config"
saveBtn.BackgroundColor3 = COLORS.row
saveBtn.BackgroundTransparency = 0.3
saveBtn.BorderSizePixel = 0
saveBtn.Text = "SAVE SETTINGS"
saveBtn.TextColor3 = resetDefaultText
saveBtn.TextStrokeTransparency = 1
saveBtn.TextSize = 12
saveBtn.Font = Enum.Font.GothamMedium
saveBtn.AutoButtonColor = false
saveBtn.Size = UDim2.new(1,0,1,0)
saveBtn.Position = UDim2.new(0,0,0,0)
saveBtn.ZIndex = 6
saveBtn.Parent = saveHolder
corner(saveBtn,9)
local saveStroke = Instance.new("UIStroke")
saveStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
saveStroke.Color = Color3.fromRGB(255, 255, 255)
saveStroke.Thickness = 1
saveStroke.Transparency = 0.12
saveStroke.Parent = saveBtn
saveBtn.MouseEnter:Connect(function()
tween(saveBtn, {BackgroundColor3 = COLORS.row}, 0.12)
end)
saveBtn.MouseLeave:Connect(function()
tween(saveBtn, {BackgroundColor3 = COLORS.row}, 0.12)
end)
saveBtn.MouseButton1Click:Connect(function()
if _G.AdaptManualSaveConfig then
local ok = pcall(_G.AdaptManualSaveConfig)
if ok then
saveBtn.Text = "SAVED"
saveBtn.TextColor3 = resetDoneText
tween(saveBtn, {BackgroundColor3 = resetDoneBg}, 0.18)
tween(saveStroke, {Color = resetDoneText, Transparency = 0.02, Thickness = 1.4}, 0.18)
task.delay(0.8, function()
if saveBtn and saveBtn.Parent then
saveBtn.Text = "SAVE SETTINGS"
saveBtn.TextColor3 = resetDefaultText
tween(saveBtn, {BackgroundColor3 = COLORS.row}, 0.18)
tween(saveStroke, {Color = Color3.fromRGB(255,255,255), Transparency = 0.12, Thickness = 1}, 0.18)
end
end)
else
saveBtn.Text = "SAVE FAILED"
task.delay(0.8, function()
if saveBtn and saveBtn.Parent then
saveBtn.Text = "SAVE SETTINGS"
saveBtn.TextColor3 = resetDefaultText
end
end)
end
end
end)
resetBtn.MouseLeave:Connect(function()
if not confirmState then
tween(resetBtn, {BackgroundColor3 = resetDefaultBg}, 0.12)
end
end)
resetBtn.MouseButton1Click:Connect(function()
if not confirmState then
confirmState = true
setResetConfirmTheme()
if confirmTimer then task.cancel(confirmTimer) end
confirmTimer = task.delay(3, function()
setResetDefaultTheme()
end)
return
end
if confirmTimer then
task.cancel(confirmTimer)
confirmTimer = nil
end
resetBtn.Text = "RESETTING..."
pcall(function()
local files = {
CONFIG_FILE,
KEYBINDS_CONFIG_FILE,
"AdaptDuels_MainGUI_Config.json",
"AdaptDuelsConfig.json",
"AdaptDuels_Settings.json",
"AdaptDuels_Keybinds.json",
"AdaptDuels_GUI.json",
}
for _, fname in ipairs(files) do
pcall(function()
if fname and isfile and isfile(fname) and delfile then
delfile(fname)
end
end)
end
end)
pcall(function()
aceGuiScaleValue = AdaptAutoMobile and 0.67 or 1.00
aceProgressBarScaleValue = AdaptAutoMobile and 0.83 or 1.00
NS = 59.5; CS = 28.8; LAGGER_SPEED = 29; LAGGER_CARRY_SPEED = 15
currentSpeedMode = "Normal"
autoCarrySpeedEnabled = false
autoTPHeight = 20
autoStealEnabled = false; selectedStealMode = "Auto Steal V3"; autoStealRadius = 63
_G.AdaptStealRadii = {Normal = 62, Semi = 9}
selectedAnimationPack = "OFF"; selectedAimbotMode = "Normal"
AIMBOT_SPEED = 58; LAGGER_AIMBOT_SPEED = 40
_G.AdaptAntiBypassAimbotSpeed = 58; _G.AdaptAntiBypassLaggerAimbotSpeed = 40; ANTI_DESYNC_AIMBOT_SPEED = 58
autoSwingEnabled = false; mirrorTPDownEnabled = false; antiDesyncAutoSwingEnabled = false
_G.AdaptNormalAimbotOn = false; _G.AdaptAntiBypassAimbotOn = false; _G.AdaptAntiDesyncAimbotOn = false
antiRagdollEnabled = false; infJumpEnabled = false; autoTPEnabled = false
batCounterEnabled = false; medCounterEnabled = false; antiKickEnabled = false; autoResetOnMedEnabled = false
espEnabled = false; showTracerEnabled = false; ragdollCountdownEnabled = false
fpsBoostEnabled = false; antiLagVisualEnabled = false; nukeOptimiserEnabled = false
fovEnabled = false; fovValue = 70; noCamCollisionEnabled = false; _G.AdaptNoPlayerCollisionEnabled = false
skyTheme = "Off"; currentBackground = 0
selectedIntroMusic = 1; _introEnabled = true
if setIntroVisual then setIntroVisual(_introEnabled) end
if setIntroSongVisual then setIntroSongVisual() end
stopIntroPlayback(); stopIntroPreview()
autoLeftEnabled = false; autoRightEnabled = false
_G.AdaptGuiLocked = false; _G.AdaptHideMobileButtons = false; _G.AdaptMobileButtonScale = AdaptAutoMobile and 0.90 or 1.00; _G.AdaptMobileButtonShape = "ROUNDED"
_G.AdaptMobileButtonImage = ""
_G.AdaptStealUIImage = ""
aceMainScale.Scale = aceGuiScaleValue
applyAdaptProgressBarScale()
applyBackground(0)
updateBackgroundButtons()
applyDefaultAdaptKeybinds()
refreshAllSpeedKeybinds()
refreshTPDownKeybind()
if stopAutoTP then stopAutoTP() end
if stopAntiRagdoll then stopAntiRagdoll() end
if normalSpeedBox then normalSpeedBox.Text = tostring(NS) end
if carrySpeedBox then carrySpeedBox.Text = tostring(CS) end
if laggerSpeedBox then laggerSpeedBox.Text = tostring(LAGGER_SPEED) end
if laggerCarrySpeedBox then laggerCarrySpeedBox.Text = tostring(LAGGER_CARRY_SPEED) end
if autoTPHeightBox then autoTPHeightBox.Text = tostring(autoTPHeight) end
if radiusBox then radiusBox.Text = tostring(autoStealRadius) end
if _G.AdaptRefreshAimbotSpeedBoxes then _G.AdaptRefreshAimbotSpeedBoxes() end
if type(applyCustomSky) == "function" then applyCustomSky("Off") end
if skyValueLabel then skyValueLabel.Text = "Off" end
if _G.AdaptResetMobileButtons then _G.AdaptResetMobileButtons() end
pcall(function() if _G.AdaptApplyMobileButtonImage then _G.AdaptApplyMobileButtonImage() end end)
pcall(function() if _G.AdaptApplyStealUIImage then _G.AdaptApplyStealUIImage() end end)
if _G.AdaptDuelsApplySavedGameplayStates then _G.AdaptDuelsApplySavedGameplayStates() end
do end
end)
task.wait(0.35)
setResetDoneTheme()
task.wait(0.6)
pcall(function()
local TeleportService = game:GetService("TeleportService")
TeleportService:Teleport(game.PlaceId, Players.LocalPlayer)
end)
end)
end
task.wait()
_G.__AdaptDuelsSetupSettingsUI()
pcall(function() _G.AdaptInstallFontRow() end)
if (_G.AdaptCustomFontSelected or "None") ~= "None" then
    task.defer(function()
        task.wait(0.2)
        pcall(function() _G.AdaptApplyCustomFont(_G.AdaptCustomFontSelected) end)
    end)
end
if AdaptUpdateGuiLockVisual then AdaptUpdateGuiLockVisual() end
if _G.AdaptApplyMobileButtonsHidden then _G.AdaptApplyMobileButtonsHidden() end
task.defer(function()
task.wait(0.05)
pcall(function()
    local function hideAll(page)
        if not page then return end
        for _,o in ipairs(page:GetChildren()) do
            if not o:IsA("UIListLayout") and not o:IsA("UIPadding") then
                o.Visible = false
            end
        end
    end
    local function showObj(o, order, labelText)
        if not o then return end
        o.Visible = true
        if order then o.LayoutOrder = order end
        if labelText then
            if o:IsA("TextLabel") then o.Text = labelText end
            local lbl = o:FindFirstChild("Label")
            if lbl then lbl.Text = labelText end
        end
    end
    local function byName(page, name)
        return page and page:FindFirstChild(name)
    end
    local function showNamed(page, name, order, labelText)
        showObj(byName(page,name), order, labelText)
    end
    if _G.AdaptDropModeMainRow then
        _G.AdaptDropModeMainRow.Parent = Movement
        _G.AdaptDropModeMainRow.LayoutOrder = 10
    end
    if _G.AdaptDropSelector then
        _G.AdaptDropSelector.Parent = Movement
        _G.AdaptDropSelector.LayoutOrder = 10.1
    end
    if not byName(Movement,"DROP BRAINROT") then section(Movement,"DROP BRAINROT",9) end
    if not byName(Movement,"TP Down") then
        local r,setV = _G.AdaptActionToggleRow(Movement,"TP Down",false,12)
        local b = r and r:FindFirstChild("ToggleButton")
        if b then
            b.Activated:Connect(function()
                if runTPFloor then pcall(runTPFloor) end
                if setV then
                    setV(true)
                    task.delay(0.12,function() pcall(setV,false) end)
                end
            end)
        end
    end
    if not byName(Movement,"Unwalk") then
        local r,setV = toggleRow(Movement,"Unwalk",unwalkEnabled,18)
        local b = r and r:FindFirstChild("ToggleButton")
        if b then
            b.Activated:Connect(function()
                unwalkEnabled = not unwalkEnabled
                if unwalkEnabled then
                    if enableUnwalk then pcall(enableUnwalk) end
                else
                    if disableUnwalk then pcall(disableUnwalk) end
                end
                if setV then setV(unwalkEnabled) end
            end)
        end
    end
    hideAll(Movement)
    showNamed(Movement,"NORMAL SPEED",0,"SPEED CONFIGURATION")
    showNamed(Movement,"Normal Speed",1)
    showNamed(Movement,"Carry Speed",2)
    showNamed(Movement,"Auto Carry Speed",3,"Auto Carry")
    local modeCount = 0
    for _,o in ipairs(Movement:GetChildren()) do
        if o.Name == "Mode" then
            modeCount = modeCount + 1
            showObj(o, modeCount == 1 and 4 or 8)
        end
    end
    showNamed(Movement,"LAGGER SPEED",5,"LAGGER CONFIGURATION")
    showNamed(Movement,"Lagger Speed",6,"Lagger Normal Speed")
    showNamed(Movement,"Lagger Carry Speed",7)
    showNamed(Movement,"DROP BRAINROT",9)
    showNamed(Movement,"Drop",10)
    if _G.AdaptDropSelector then _G.AdaptDropSelector.Visible = _G.AdaptDropExpanded == true end
    showNamed(Movement,"TELEPORT",11,"TP DOWN")
    showNamed(Movement,"TP Down",12)
    showNamed(Movement,"Auto TP Down",13)
    showNamed(Movement,"Auto TP Height",14)
    showNamed(Movement,"JUMP",15)
    showNamed(Movement,"Infinite Jump",16)
    if _G.AdaptInfJumpSelector then _G.AdaptInfJumpSelector.LayoutOrder=16.1 end
    showNamed(Movement,"Anti Ragdoll",17)
    if _G.AdaptAntiRagdollSelector then
        _G.AdaptAntiRagdollSelector.Visible = false
        _G.AdaptAntiRagdollSelector.Size = UDim2.new(1,-4,0,0)
    end
    if _G.AdaptAntiRagdollArrow then
        _G.AdaptAntiRagdollArrow.Visible = false
    end
    showNamed(Movement,"Unwalk",18)
    showNamed(Movement,"HELPERS",19)
    showNamed(Movement,"Lag/Bypass",20)
    showNamed(Movement,"Anti Die",21)
    if not byName(Combat,"SEMI Range") then
        local r,b = textboxRow(Combat,"SEMI Range",tostring((_G.AdaptStealRadii and _G.AdaptStealRadii.Semi) or 9),3)
        b.FocusLost:Connect(function()
            _G.AdaptStealRadii = _G.AdaptStealRadii or {}
            local n = tonumber(b.Text)
            if n then _G.AdaptStealRadii.Semi = math.clamp(n,1,500) end
            b.Text = tostring(_G.AdaptStealRadii.Semi or 9)
            if _G.AdaptSemiAutoStealSetRadius then
                pcall(_G.AdaptSemiAutoStealSetRadius,_G.AdaptStealRadii.Semi or 9)
            end
        end)
    end
    if not byName(Combat,"BAT AIMBOT") then section(Combat,"BAT AIMBOT",5) end
    if aimbotMainRow then
        aimbotMainRow.LayoutOrder = 6
        local l = aimbotMainRow:FindFirstChild("Label")
        if l then l.Text = "Bat Aimbot" end
    end
    if aimbotSpeedRow then
        aimbotSpeedRow.LayoutOrder = 7
        local l = aimbotSpeedRow:FindFirstChild("Label")
        if l then l.Text = "Auto Bat Speed" end
    end
    if _G.AdaptNormalAutoSwingRow then _G.AdaptNormalAutoSwingRow.LayoutOrder = 8 end
    if _G.AdaptMirrorTPDownRow then
        _G.AdaptMirrorTPDownRow.LayoutOrder = 9
        local l = _G.AdaptMirrorTPDownRow:FindFirstChild("Label")
        if l then l.Text = "Mirror TP" end
    end
    if not byName(Combat,"TP Bat") then
        local r,setV = _G.AdaptActionToggleRow(Combat,"TP Bat",_G.AdaptAntiDesyncAimbotOn==true,11)
        local b = r and r:FindFirstChild("ToggleButton")
        if b then
            b.Activated:Connect(function()
                if _G.AdaptToggleAntiDesyncAimbot then pcall(_G.AdaptToggleAntiDesyncAimbot) end
                if setV then setV(_G.AdaptAntiDesyncAimbotOn==true) end
            end)
        end
    end
    if not byName(Combat,"AUTO PATH") then section(Combat,"AUTO PATH",12) end
    if not byName(Combat,"Auto Left") then
        local r,setV = _G.AdaptActionToggleRow(Combat,"Auto Left",autoLeftEnabled,13)
        local b=r and r:FindFirstChild("ToggleButton")
        if b then b.Activated:Connect(function()
            if _G.AdaptSetAutoLeft then _G.AdaptSetAutoLeft(not autoLeftEnabled) end
            if setV then setV(autoLeftEnabled) end
        end) end
    end
    if not byName(Combat,"Auto Right") then
        local r,setV = _G.AdaptActionToggleRow(Combat,"Auto Right",autoRightEnabled,14)
        local b=r and r:FindFirstChild("ToggleButton")
        if b then b.Activated:Connect(function()
            if _G.AdaptSetAutoRight then _G.AdaptSetAutoRight(not autoRightEnabled) end
            if setV then setV(autoRightEnabled) end
        end) end
    end
    if not byName(Combat,"BODY LOCK") then section(Combat,"BODY LOCK",19) end
    hideAll(Combat)
    showNamed(Combat,"AUTO STEAL",1,"STEAL CONFIGURATION")
    showNamed(Combat,"Radius",2)
    showNamed(Combat,"SEMI Range",3)
    showNamed(Combat,"Auto Steal",4)
    if _G.AdaptStealSelector then _G.AdaptStealSelector.LayoutOrder=4.1 end
    showNamed(Combat,"BAT AIMBOT",5)
    showObj(aimbotMainRow,6)
    if aimbotSelector then aimbotSelector.LayoutOrder=6.1 end
    showObj(aimbotSpeedRow,7)
    showObj(_G.AdaptNormalAutoSwingRow,8)
    showObj(_G.AdaptMirrorTPDownRow,9)
    showNamed(Combat,"TP BAT",10)
    showNamed(Combat,"TP Bat",11)
    showNamed(Combat,"AUTO PATH",12)
    showNamed(Combat,"Auto Left",13)
    showNamed(Combat,"Auto Right",14)
    showNamed(Combat,"COUNTERS",15)
    showNamed(Combat,"Bat Counter",16)
    showNamed(Combat,"Med Counter",17,"Medusa Counter")
    showNamed(Combat,"Auto Reset On Med Fling",18,"Reset After Med")
    showNamed(Combat,"Auto Instant Reset",18.5,"Insta Reset On Death")
    showNamed(Combat,"BODY LOCK",19)
    showNamed(Combat,"Body Lock",20)
    if _G.AdaptBodyLockSettings then
        _G.AdaptBodyLockSettings.LayoutOrder=21
        local l=_G.AdaptBodyLockSettings:FindFirstChild("Label")
        if l then l.Text="Lock Radius" end
    end
    hideAll(Keybinds)
    showNamed(Keybinds,"MOVEMENT KEYBINDS",1)
    showNamed(Keybinds,"Speed Key",2)
    showNamed(Keybinds,"Lagger Mode Key",3)
    showNamed(Keybinds,"Drop Brainrot",4,"Drop Key")
    showNamed(Keybinds,"TP Down",5,"TP Down Key")
    showNamed(Keybinds,"COMBAT KEYBINDS",6)
    showNamed(Keybinds,"Normal Aimbot",7,"Bat Aimbot Key")
    showNamed(Keybinds,"TP BAT",8,"TP Bat Key")
    showNamed(Keybinds,"Auto Left",9,"Auto Left Key")
    showNamed(Keybinds,"Auto Right",10,"Auto Right Key")
    showNamed(Keybinds,"Instant Reset",11,"Insta Reset Key")
    if not byName(Keybinds,"INTERFACE KEYBINDS") then section(Keybinds,"INTERFACE KEYBINDS",12) end
    showNamed(Keybinds,"INTERFACE KEYBINDS",12)
    local uiToggleRow = byName(Settings,"Toggle UI")
    if uiToggleRow then
        uiToggleRow.Parent = Keybinds
        uiToggleRow.LayoutOrder = 13
        uiToggleRow.Visible = true
        local l=uiToggleRow:FindFirstChild("Label")
        if l then l.Text="UI Toggle Key" end
    end
    local bgPicker = byName(MenuCustomize,"Background Image Picker")
    local btnPicker = byName(MenuCustomize,"Mobile Button Image Picker")
    local colorPicker = byName(MenuCustomize,"ColorThemePicker")
    local barSize = byName(MenuCustomize,"Progress Bar Size")
    if bgPicker then bgPicker.Parent=Settings end
    if btnPicker then btnPicker.Parent=Settings end
    if colorPicker then colorPicker.Parent=Settings end
    if barSize then barSize.Parent=Settings end
    hideAll(MenuCustomize)
    local controllerBindButtons = {}
    local function ctrlBind(label, order)
        local r=baseRow(MenuCustomize,label,order)
        local b=Instance.new("TextButton")
        b.Name="ControllerKeybindButton"
        b.BackgroundColor3=Color3.fromRGB(8,8,12)
        b.BackgroundTransparency=0.18
        b.BorderSizePixel=0
        b.Text="NONE"
        b.TextColor3=COLORS.white
        b.TextSize=12
        b.Font=Enum.Font.GothamMedium
        b.AutoButtonColor=false
        b.Size=UDim2.new(0,56,0,22)
        b.Position=UDim2.new(1,-64,0.5,-11)
        b.ZIndex=8
        b.Parent=r
        corner(b,7)
        stroke(b,COLORS.strokeSoft,1,0.45)
        local clear=Instance.new("TextButton")
        clear.Name="ClearControllerKeybindButton"
        clear.BackgroundColor3=Color3.fromRGB(8,8,12)
        clear.BackgroundTransparency=0.08
        clear.BorderSizePixel=0
        clear.Text=""
        clear.AutoButtonColor=false
        clear.Size=UDim2.new(0,18,0,18)
        clear.Position=UDim2.new(1,-86,0.5,-9)
        clear.ZIndex=9
        clear.Parent=r
        corner(clear,999)
        stroke(clear,COLORS.strokeSoft,1,0.45)
        clear.MouseButton1Click:Connect(function()
            b.Text="NONE"
        end)
        table.insert(controllerBindButtons,b)
        return r,b
    end
    local resetCtrl=baseRow(MenuCustomize,"RESET ALL CONTROLLER",1)
    resetCtrl:FindFirstChild("Label").Text="RESET ALL CONTROLLER"
    local resetCtrlClick=Instance.new("TextButton")
    resetCtrlClick.Size=UDim2.new(1,0,1,0)
    resetCtrlClick.BackgroundTransparency=1
    resetCtrlClick.Text=""
    resetCtrlClick.ZIndex=20
    resetCtrlClick.Parent=resetCtrl
    resetCtrlClick.MouseButton1Click:Connect(function()
        for _,b in ipairs(controllerBindButtons) do b.Text="NONE" end
    end)
    section(MenuCustomize,"MOVEMENT CONTROLLER",2)
    ctrlBind("Speed Key",3); ctrlBind("Lagger Mode Key",4); ctrlBind("Drop Key",5); ctrlBind("TP Down Key",6)
    section(MenuCustomize,"COMBAT CONTROLLER",7)
    ctrlBind("Bat Aimbot Key",8); ctrlBind("TP Bat Key",9); ctrlBind("Auto Left Key",10); ctrlBind("Auto Right Key",11); ctrlBind("Insta Reset Key",12)
    section(MenuCustomize,"INTERFACE CONTROLLER",13)
    ctrlBind("UI Toggle Key",14)
    if not byName(Utility,"Animation Pack") then
        animationPackRow(Utility,7)
    end
    if not byName(Utility,"Show Tracer") then
        local r,setV=toggleRow(Utility,"Show Tracer",showTracerEnabled,3)
        local b=r and r:FindFirstChild("ToggleButton")
        if b then b.Activated:Connect(function()
            showTracerEnabled=not showTracerEnabled
            if BoxedESPOptions then BoxedESPOptions.tracer=showTracerEnabled end
            if refreshBoxedESP then pcall(refreshBoxedESP) end
            if setV then setV(showTracerEnabled) end
        end) end
        setTracerESPVisual=setV
    end
    if not byName(Utility,"Ragdoll Countdown") then
        local r,setV=toggleRow(Utility,"Ragdoll Countdown",ragdollCountdownEnabled,4)
        local b=r and r:FindFirstChild("ToggleButton")
        if b then b.Activated:Connect(function()
            ragdollCountdownEnabled=not ragdollCountdownEnabled
            if ragdollCountdownEnabled then pcall(hookRagdollCountdown,LP.Character) else pcall(stopRagdollCountdown) end
            if setV then setV(ragdollCountdownEnabled) end
        end) end
        setRagdollCountdownVisual=setV
    end
    if not byName(Utility,"Try Hard Animation") then
        local r,setV=toggleRow(Utility,"Try Hard Animation",hitHarderAnimEnabled,8)
        local b=r and r:FindFirstChild("ToggleButton")
        if b then b.Activated:Connect(function()
            hitHarderAnimEnabled=not hitHarderAnimEnabled
            if hitHarderAnimEnabled then pcall(enableHitHarderAnim) else pcall(disableHitHarderAnim) end
            if setV then setV(hitHarderAnimEnabled) end
        end) end
    end
    hideAll(Utility)
    showNamed(Utility,"ESP",1,"PLAYERS")
    for _,o in ipairs(Utility:GetChildren()) do
        if o.Name=="ESP" then o.Visible=true end
    end
    showNamed(Utility,"Show Tracer",3)
    showNamed(Utility,"Ragdoll Countdown",4)
    if not byName(Utility,"VISUAL") then section(Utility,"VISUAL",5) end
    showNamed(Utility,"VISUAL",5)
    showNamed(Utility,"Sky Theme",6,"Custom Sky")
    showNamed(Utility,"Animation Pack",7,"Anim Pack")
    showNamed(Utility,"Try Hard Animation",8)
    showNamed(Utility,"PERFORMANCE",9)
    showNamed(Utility,"Stretch Rez",10,"Stretch Res")
    showNamed(Utility,"Anti Lag",11,"Anti-Lag")
    showNamed(Utility,"FOV",12,"FOV Change")
    showNamed(Utility,"FOV Value",13)
    if not byName(Settings,"Circle Buttons") then
        local r,setV=_G.AdaptActionToggleRow(Settings,"Circle Buttons",_G.AdaptMobileButtonShape=="CIRCLE",2)
        local b=r and r:FindFirstChild("ToggleButton")
        if b then b.Activated:Connect(function()
            _G.AdaptMobileButtonShape=(_G.AdaptMobileButtonShape=="CIRCLE") and "ROUNDED" or "CIRCLE"
            if _G.AdaptApplyMobileButtonShape then _G.AdaptApplyMobileButtonShape() end
            if setV then setV(_G.AdaptMobileButtonShape=="CIRCLE") end
        end) end
    end
    if not byName(Settings,"Move Buttons") then
        local r,setV=_G.AdaptActionToggleRow(Settings,"Move Buttons",_G.AdaptGuiLocked~=true,5)
        local b=r and r:FindFirstChild("ToggleButton")
        if b then b.Activated:Connect(function()
            _G.AdaptGuiLocked=not (_G.AdaptGuiLocked==true)
            if setV then setV(_G.AdaptGuiLocked~=true) end
        end) end
    end
    if not byName(Settings,"Intro Song") then
        toggleRow(Settings,"Intro Song",false,8)
    end
    if not byName(Settings,"Background Color") then
        toggleRow(Settings,"Background Color",false,15)
    end
    hideAll(Settings)
    showNamed(Settings,"MOBILE BUTTONS",1)
    showNamed(Settings,"Circle Buttons",2)
    showNamed(Settings,"Hide Mobile Buttons",3,"Hide Mob Buttons")
    showNamed(Settings,"Mobile Buttons Size",4,"Button Size %")
    showNamed(Settings,"Move Buttons",5)
    showNamed(Settings,"Reset Mobile Buttons",6,"Reset Buttons")
    if not byName(Settings,"INTERFACE") then section(Settings,"INTERFACE",7) end
    showNamed(Settings,"INTERFACE",7)
    showNamed(Settings,"Intro Song",8)
    showNamed(Settings,"Intro",9)
    if not byName(Settings,"BACKGROUND") then section(Settings,"BACKGROUND",10) end
    showNamed(Settings,"BACKGROUND",10)
    if bgPicker then showObj(bgPicker,11) end
    if not byName(Settings,"BUTTONS IMAGE") then section(Settings,"BUTTONS IMAGE",12) end
    showNamed(Settings,"BUTTONS IMAGE",12)
    if btnPicker then showObj(btnPicker,13) end
    if colorPicker then showObj(colorPicker,14) end
    showNamed(Settings,"Background Color",15)
    if not byName(Settings,"UI SCALE") then section(Settings,"UI SCALE",16) end
    showNamed(Settings,"UI SCALE",16)
    showNamed(Settings,"GUI Scale",17,"UI Scale")
    if barSize then
        showObj(barSize,18,"Steal Bar Size")
    end
    showNamed(Settings,"Save Config Holder",19)
    showNamed(Settings,"Reset All Settings Holder",20)
end)
end)
UserInputService.InputBegan:Connect(function(input, gameProcessed)
local isControllerInput = tostring(input.UserInputType):find("Gamepad") ~= nil
if gameProcessed and input.UserInputType == Enum.UserInputType.Keyboard and not listeningForSpeedKey and not listeningForTPDownKey then return end
if UserInputService:GetFocusedTextBox() then return end
if input.UserInputType ~= Enum.UserInputType.Keyboard and not isControllerInput then return end
if input.KeyCode == Enum.KeyCode.Unknown then return end
if speedKeybinds.ToggleUI and input.KeyCode == speedKeybinds.ToggleUI then
if Main.Visible then
Main.Visible = false
MiniFrame.Visible = true
else
Main.Visible = true
MiniFrame.Visible = false
Main.Size = FULL_MAIN_SIZE
end
do end
return
end
if listeningForSpeedKey then
if tick() - (keybindListenStartedAt or 0) < 0.18 then return end
local targetKey = listeningForSpeedKey
if input.KeyCode == Enum.KeyCode.Escape then
listeningForSpeedKey = nil
refreshAllSpeedKeybinds()
return
end
if input.KeyCode == Enum.KeyCode.Backspace or input.KeyCode == Enum.KeyCode.Delete then
speedKeybinds[targetKey] = nil
else
for otherKeyId, boundKey in pairs(speedKeybinds) do
if otherKeyId ~= targetKey and boundKey == input.KeyCode then
speedKeybinds[otherKeyId] = nil
end
end
if tpDownKeybind == input.KeyCode then
tpDownKeybind = nil
refreshTPDownKeybind()
end
speedKeybinds[targetKey] = input.KeyCode
end
listeningForSpeedKey = nil
refreshAllSpeedKeybinds()
do end
return
end
if listeningForTPDownKey then
if tick() - (keybindListenStartedAt or 0) < 0.18 then return end
if input.KeyCode == Enum.KeyCode.Escape then
listeningForTPDownKey = false
refreshTPDownKeybind()
return
end
if input.KeyCode == Enum.KeyCode.Backspace or input.KeyCode == Enum.KeyCode.Delete then
tpDownKeybind = nil
else
for keyId, boundKey in pairs(speedKeybinds) do
if boundKey == input.KeyCode then
speedKeybinds[keyId] = nil
end
end
tpDownKeybind = input.KeyCode
end
listeningForTPDownKey = false
refreshAllSpeedKeybinds()
refreshTPDownKeybind()
do end
return
end
if speedKeybinds.SpeedToggle and input.KeyCode == speedKeybinds.SpeedToggle then
toggleCarryMode()
return
end
if speedKeybinds.LaggerToggle and input.KeyCode == speedKeybinds.LaggerToggle then
toggleLaggerMode()
return
end
if speedKeybinds.Aimbot and input.KeyCode == speedKeybinds.Aimbot then
if _G.AdaptSafeModeIsLocked and _G.AdaptSafeModeIsLocked() then
if _G.AdaptSafeModeForceStop then _G.AdaptSafeModeForceStop("SAFE MODE LOCK") end
return
end
if _G.AdaptToggleSelectedAimbot then
_G.AdaptToggleSelectedAimbot()
elseif selectedAimbotMode == "Anti Bypass" and _G.AdaptStartAntiBypassAimbot and _G.AdaptStopAntiBypassAimbot then
if _G.AdaptAntiBypassAimbotOn then _G.AdaptStopAntiBypassAimbot() else _G.AdaptStartAntiBypassAimbot() end
elseif _G.AdaptStartNormalAimbot and _G.AdaptStopNormalAimbot then
if _G.AdaptNormalAimbotOn then _G.AdaptStopNormalAimbot() else _G.AdaptStartNormalAimbot() end
end
if _G.AdaptRefreshAimbotVisual then _G.AdaptRefreshAimbotVisual() end
return
end
if speedKeybinds.AntiDesyncAimbot and input.KeyCode == speedKeybinds.AntiDesyncAimbot then
if _G.AdaptSafeModeIsLocked and _G.AdaptSafeModeIsLocked() then
if _G.AdaptSafeModeForceStop then _G.AdaptSafeModeForceStop("SAFE MODE LOCK") end
return
end
if _G.AdaptToggleAntiDesyncAimbot then
_G.AdaptToggleAntiDesyncAimbot()
elseif _G.AdaptStartAntiDesyncAimbot and _G.AdaptStopAntiDesyncAimbot then
if _G.AdaptAntiDesyncAimbotOn then _G.AdaptStopAntiDesyncAimbot() else _G.AdaptStartAntiDesyncAimbot() end
end
return
end
if speedKeybinds.DropBrainrot and input.KeyCode == speedKeybinds.DropBrainrot then
runDropBrainrot()
return
end
if speedKeybinds.AutoLeft and input.KeyCode == speedKeybinds.AutoLeft then
if _G.AdaptSetAutoLeft then _G.AdaptSetAutoLeft(not autoLeftEnabled) end
return
end
if speedKeybinds.AutoRight and input.KeyCode == speedKeybinds.AutoRight then
if _G.AdaptSetAutoRight then _G.AdaptSetAutoRight(not autoRightEnabled) end
return
end
if tpDownKeybind and input.KeyCode == tpDownKeybind then
runTPFloor()
return
end
end)
task.defer(function()
task.wait(0.15)
pcall(function()
for _, pageName in ipairs({"MOVEMENT","COMBAT"}) do
local page = pages[pageName]
if page then
for _, holder in ipairs(page:GetDescendants()) do
if holder:IsA("Frame") and holder:FindFirstChild("SelectedSlide") then
holder.Size = UDim2.new(1,-4,0,34)
holder.BackgroundColor3 = Color3.fromRGB(0,0,0)
holder.BackgroundTransparency = 0.3
local slide = holder:FindFirstChild("SelectedSlide")
if slide then
slide.Size = UDim2.new(0.5,-4,1,-8)
slide.BackgroundColor3 = Color3.fromRGB(255,255,255)
slide.BackgroundTransparency = 0.85
local s = slide:FindFirstChildOfClass("UIStroke")
if s then
s.Color = Color3.fromRGB(255,255,255)
s.Thickness = 1
s.Transparency = 0.2
end
end
for _, child in ipairs(holder:GetChildren()) do
if child:IsA("TextLabel") or child:IsA("TextButton") then
child.Font = Enum.Font.GothamMedium
child.TextSize = 12
end
end
end
end
for _, obj in ipairs(page:GetDescendants()) do
if obj:IsA("TextButton") and obj.Name == "ArrowButton" then
obj.Position = UDim2.new(1,-108,0.5,-13)
obj.Size = UDim2.new(0,38,0,26)
obj.BackgroundColor3 = Color3.fromRGB(8,8,12)
obj.BackgroundTransparency = 0.18
obj.Text = "▼"
obj.TextColor3 = Color3.fromRGB(255,255,255)
obj.TextSize = 22
obj.Font = Enum.Font.GothamBlack
local c = obj:FindFirstChildOfClass("UICorner")
if c then c.CornerRadius = UDim.new(0,7) end
end
end
end
end
end)
end)
setTab("MOVEMENT")
_G.__AdaptDuelsSetupStealBar = function()
local RunService   = game:GetService("RunService")
local UIS = UserInputService
local TS = TweenService
local Stats        = game:GetService("Stats")
local existingStealBar = LP:FindFirstChild("PlayerGui") and LP.PlayerGui:FindFirstChild("StealBarGui")
if existingStealBar then existingStealBar:Destroy() end
local gui = Instance.new("ScreenGui")
gui.Name = "StealBarGui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
safeParentGui(gui)
function drag(frame)
local dragging, dragStart, startPos = false, nil, nil
local dragObj = nil
frame.InputBegan:Connect(function(input)
if _G.AdaptGuiLocked == true then return end
if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
dragging = true
dragObj = input
dragStart = input.Position
startPos = frame.Position
input.Changed:Connect(function()
if input.UserInputState == Enum.UserInputState.End then dragging = false end
end)
end
end)
UIS.InputChanged:Connect(function(input)
if input.UserInputType == Enum.UserInputType.Touch and input ~= dragObj then return end
if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
local delta = input.Position - dragStart
frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
end
end)
end
local pbFrame = Instance.new("Frame", gui)
pbFrame.Name = "StealBar"
pbFrame.Size = UDim2.new(0, 324, 0, 56)
pbFrame.Position = UDim2.new(0.5, -162, 1, -70)
pbFrame.BackgroundColor3 = Color3.fromRGB(10, 10, 10)
pbFrame.BorderSizePixel = 0
pbFrame.Active = true
pbFrame.ClipsDescendants = true
local stealWhiteGlow = Instance.new("Frame")
stealWhiteGlow.Name = "StealWhiteGlow"
stealWhiteGlow.Size = UDim2.new(1, 0, 1, 0)
stealWhiteGlow.Position = UDim2.new(0, 0, 0, 0)
stealWhiteGlow.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
stealWhiteGlow.BackgroundTransparency = 1
stealWhiteGlow.BorderSizePixel = 0
stealWhiteGlow.ZIndex = 1
stealWhiteGlow.Parent = pbFrame
Instance.new("UICorner", stealWhiteGlow).CornerRadius = UDim.new(0, 15)
local stealWhiteGradient = Instance.new("UIGradient")
stealWhiteGradient.Rotation = 90
stealWhiteGradient.Transparency = NumberSequence.new({
    NumberSequenceKeypoint.new(0, 0.55),
    NumberSequenceKeypoint.new(0.45, 0.15),
    NumberSequenceKeypoint.new(1, 0.65)
})
stealWhiteGradient.Parent = stealWhiteGlow
local stealBgImage = Instance.new("ImageLabel")
stealBgImage.Name = "StealUIBackground"
stealBgImage.BackgroundTransparency = 1
stealBgImage.Size = UDim2.new(1, 0, 1, 0)
stealBgImage.Position = UDim2.new(0, 0, 0, 0)
stealBgImage.ScaleType = Enum.ScaleType.Crop
stealBgImage.ImageTransparency = 0.28
stealBgImage.ZIndex = 0
stealBgImage.Parent = pbFrame
Instance.new("UICorner", stealBgImage).CornerRadius = UDim.new(0, 15)
local function normalizeStealUIImage(value)
value = tostring(value or "")
if value == "" then return "" end
if value:match("^rbxassetid://%d+$") then return value end
local id = value:match("(%d+)")
return id and ("rbxassetid://" .. id) or ""
end
function _G.AdaptApplyStealUIImage()
local image = normalizeStealUIImage(_G.AdaptStealUIImage)
stealBgImage.Image = image
stealBgImage.ImageColor3 = _G.AdaptThemeColors[_G.AdaptThemeName] or _G.AdaptThemeColors.WHITE
stealBgImage.Visible = image ~= ""
pbFrame.BackgroundTransparency = image ~= "" and 0.18 or 0
end
_G.AdaptApplyStealUIImage()
Instance.new("UICorner", pbFrame).CornerRadius = UDim.new(0, 15)
local pbSt = Instance.new("UIStroke", pbFrame)
pbSt.Color = Color3.fromRGB(55, 55, 55)
pbSt.Thickness = 1
drag(pbFrame)
local pbScale = Instance.new("UIScale")
pbScale.Name = "AdaptProgressBarScale"
pbScale.Scale = aceProgressBarScaleValue or 1
pbScale.Parent = pbFrame
local stealLbl = Instance.new("TextLabel", pbFrame)
stealLbl.Size = UDim2.new(0, 70, 0, 20)
stealLbl.Position = UDim2.new(0, 10, 0, 4)
stealLbl.BackgroundTransparency = 1
stealLbl.Text = ""
stealLbl.Visible = false
stealLbl.TextColor3 = Color3.fromRGB(220, 220, 220)
stealLbl.Font = Enum.Font.GothamBlack
stealLbl.TextSize = 12
stealLbl.TextXAlignment = Enum.TextXAlignment.Left
local pingBarLbl = Instance.new("TextLabel", pbFrame)
pingBarLbl.Size = UDim2.new(0, 150, 0, 14)
pingBarLbl.Position = UDim2.new(0, 10, 0, 23)
pingBarLbl.BackgroundTransparency = 1
pingBarLbl.Text = "0 FPS | 0ms"
pingBarLbl.TextColor3 = Color3.fromRGB(100, 100, 100)
pingBarLbl.Font = Enum.Font.GothamBold
pingBarLbl.TextSize = 11
pingBarLbl.TextXAlignment = Enum.TextXAlignment.Left
local discordStealLbl = Instance.new("TextLabel", pbFrame)
discordStealLbl.Name = "Discord"
discordStealLbl.Size = UDim2.new(0, 140, 0, 14)
discordStealLbl.Position = UDim2.new(1, -150, 0, 23)
discordStealLbl.BackgroundTransparency = 1
discordStealLbl.Text = "discord.gg/FZQ4RgFYw"
discordStealLbl.TextColor3 = Color3.fromRGB(140, 140, 140)
discordStealLbl.Font = Enum.Font.GothamBold
discordStealLbl.TextSize = 10
discordStealLbl.TextXAlignment = Enum.TextXAlignment.Right

local progressRadLbl = Instance.new("TextLabel", pbFrame)
progressRadLbl.Size = UDim2.new(0, 190, 0, 14)
progressRadLbl.Position = UDim2.new(1, -200, 0, 5)
progressRadLbl.BackgroundTransparency = 1
progressRadLbl.Text = string.format("Radius: %s", tostring(autoStealRadius))
progressRadLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
progressRadLbl.Font = Enum.Font.GothamBold
progressRadLbl.TextSize = 13
progressRadLbl.TextXAlignment = Enum.TextXAlignment.Right
local pbg = Instance.new("Frame", pbFrame)
pbg.Size = UDim2.new(1, -18, 0, 12)
pbg.Position = UDim2.new(0, 9, 1, -17)
pbg.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
pbg.BackgroundTransparency = 0.85
pbg.BorderSizePixel = 0
pbg.ClipsDescendants = true
Instance.new("UICorner", pbg).CornerRadius = UDim.new(1, 0)
local pbgStroke = Instance.new("UIStroke", pbg)
pbgStroke.Color = Color3.fromRGB(255, 255, 255)
pbgStroke.Transparency = 0.65
pbgStroke.Thickness = 1
local progressFill = Instance.new("Frame", pbg)
progressFill.Name = "Fill"
progressFill.Size = UDim2.new(0, 0, 1, 0)
progressFill.BackgroundColor3 = Color3.fromRGB(235, 235, 235)
progressFill.BackgroundTransparency = 0.12
progressFill.BorderSizePixel = 0
Instance.new("UICorner", progressFill).CornerRadius = UDim.new(1, 0)
local progressFillGrad = Instance.new("UIGradient", progressFill)
progressFillGrad.Rotation = 90
progressFillGrad.Transparency = NumberSequence.new({
NumberSequenceKeypoint.new(0, 0.05),
NumberSequenceKeypoint.new(0.45, 0.35),
NumberSequenceKeypoint.new(1, 0.05),
})
local progressShine = Instance.new("Frame", progressFill)
progressShine.Size = UDim2.new(1, 0, 0, 3)
progressShine.Position = UDim2.new(0, 0, 0, 1)
progressShine.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
progressShine.BackgroundTransparency = 0.35
progressShine.BorderSizePixel = 0
Instance.new("UICorner", progressShine).CornerRadius = UDim.new(1, 0)
local progressPct = Instance.new("TextLabel", pbFrame)
progressPct.Size = UDim2.new(0, 64, 0, 18)
progressPct.Position = UDim2.new(0, 10, 0, 3)
progressPct.BackgroundTransparency = 1
progressPct.Text = "0%"
progressPct.TextColor3 = Color3.fromRGB(255, 255, 255)
progressPct.Font = Enum.Font.GothamBlack
progressPct.TextSize = 14
progressPct.TextXAlignment = Enum.TextXAlignment.Left
local barState = "IDLE"
function setBarState(state)
barState = state
if state == "STEALING" then
TS:Create(stealLbl, TweenInfo.new(0.18), {TextColor3 = Color3.fromRGB(255, 255, 255)}):Play()
TS:Create(pbSt, TweenInfo.new(0.22), {
    Color = Color3.fromRGB(255, 255, 255),
    Transparency = 0.05,
    Thickness = 1.6
}):Play()
TS:Create(stealWhiteGlow, TweenInfo.new(0.28, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
    BackgroundTransparency = 0.72
}):Play()
TS:Create(progressRadLbl, TweenInfo.new(0.2), {TextColor3 = Color3.fromRGB(230, 230, 230)}):Play()
TS:Create(progressPct, TweenInfo.new(0.2), {TextColor3 = Color3.fromRGB(255, 255, 255)}):Play()
elseif state == "READY" then
TS:Create(stealLbl, TweenInfo.new(0.2), {TextColor3 = Color3.fromRGB(255, 255, 255)}):Play()
TS:Create(pbSt, TweenInfo.new(0.25), {
    Color = Color3.fromRGB(90, 90, 90),
    Transparency = 0,
    Thickness = 1
}):Play()
TS:Create(stealWhiteGlow, TweenInfo.new(0.3), {BackgroundTransparency = 1}):Play()
TS:Create(progressRadLbl, TweenInfo.new(0.2), {TextColor3 = Color3.fromRGB(120, 120, 120)}):Play()
else
TS:Create(stealLbl, TweenInfo.new(0.2), {TextColor3 = Color3.fromRGB(150, 150, 150)}):Play()
TS:Create(pbSt, TweenInfo.new(0.25), {
    Color = Color3.fromRGB(55, 55, 55),
    Transparency = 0,
    Thickness = 1
}):Play()
TS:Create(stealWhiteGlow, TweenInfo.new(0.3), {BackgroundTransparency = 1}):Play()
TS:Create(progressRadLbl, TweenInfo.new(0.2), {TextColor3 = Color3.fromRGB(100, 100, 100)}):Play()
TS:Create(progressPct, TweenInfo.new(0.2), {TextColor3 = Color3.fromRGB(255, 255, 255)}):Play()
end
end
task.spawn(function()
local lastFrame = tick()
local fpsSamples = {}
local fpsAvg = 60
RunService.RenderStepped:Connect(function()
local now = tick()
local dt = now - lastFrame
lastFrame = now
if dt > 0 then
table.insert(fpsSamples, 1 / dt)
if #fpsSamples > 30 then table.remove(fpsSamples, 1) end
local sum = 0
for _, v in ipairs(fpsSamples) do sum = sum + v end
fpsAvg = sum / #fpsSamples
end
end)
while pbFrame and pbFrame.Parent do
local ping = 0
pcall(function()
local stat = Stats.Network.ServerStatsItem["Data Ping"]
if stat then ping = tonumber(stat:GetValue()) or 0 end
end)
pingBarLbl.Text = string.format("%d FPS | %dms", math.floor(fpsAvg + 0.5), math.floor(ping + 0.5))
pingBarLbl.TextColor3 = Color3.fromRGB(255,255,255)
progressRadLbl.Text = string.format("Radius: %s", tostring(autoStealRadius))
task.wait(0.5)
end
end)
local StealBar = {}
function StealBar.SetProgress(p)
p = math.clamp(p, 0, 1)
progressFill.Size = UDim2.new(p, 0, 1, 0)
progressPct.Text = math.floor(p * 100 + 0.5) .. "%"
if barState == "STEALING" then
    stealWhiteGlow.BackgroundTransparency = 0.84 - (p * 0.26)
    progressFill.BackgroundTransparency = 0.18 - (p * 0.12)
    pbSt.Transparency = math.max(0.02, 0.18 - (p * 0.16))
end
end
function StealBar.Reset()
StealBar.SetProgress(0)
setBarState("IDLE")
end
function StealBar.SetState(state)
setBarState(state)
end
setBarState("IDLE")
_G.StealBar = StealBar
end
_G.__AdaptDuelsSetupStealBar()
if _G.AdaptAutoStealSync then task.defer(_G.AdaptAutoStealSync) end
_G.__AdaptDuelsSetupMinimizeToggle = function()
_G.__AdaptDuelsMinimized = false
Close.MouseButton1Click:Connect(function()
_G.__AdaptDuelsMinimized = not _G.__AdaptDuelsMinimized
if _G.__AdaptDuelsMinimized then
Main.Visible = false
MiniFrame.Visible = true
else
Main.Visible = true
MiniFrame.Visible = false
Main.Size = FULL_MAIN_SIZE
end
do end
end)
end
_G.__AdaptDuelsSetupMinimizeToggle()
_G.__AdaptDuelsRunIntro = function()
    local introGuiParent = Gui and Gui.Parent or PlayerGui
    local origSize = FULL_MAIN_SIZE or Main.Size
    local wasMinimizedBeforeIntro = (_G.__AdaptDuelsMinimized == true)
    if not _introEnabled then
        stopIntroPlayback()
        stopIntroPreview()
        Main.Size = origSize
        Main.Visible = not wasMinimizedBeforeIntro
        MiniFrame.Visible = wasMinimizedBeforeIntro
        return
    end
    playIntroMusic()
    Main.Visible = false
    MiniFrame.Visible = false
    task.spawn(function()
        local TweenService = game:GetService("TweenService")
        local RunService = game:GetService("RunService")
        local DARKER_BG = Color3.fromRGB(5,5,8)
        local TRAIL_COLOR = Color3.fromRGB(205,215,235)
        local function new(class, props)
            local inst = Instance.new(class)
            for k,v in pairs(props or {}) do
                if k ~= "Parent" then inst[k] = v end
            end
            if props and props.Parent then inst.Parent = props.Parent end
            return inst
        end
        local function introTween(obj, duration, props, style, dir)
            local t = TweenService:Create(
                obj,
                TweenInfo.new(duration, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out),
                props
            )
            t:Play()
            return t
        end
        local oldIntro = introGuiParent:FindFirstChild("AdaptChainIntro")
        if oldIntro then oldIntro:Destroy() end
        local introGui = new("ScreenGui", {
            Name = "ApexChainIntro",
            IgnoreGuiInset = true,
            ResetOnSpawn = false,
            DisplayOrder = 1000,
            ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
            Parent = introGuiParent,
        })
        local intro = new("Frame", {
            Name = "ApexIntro",
            ZIndex = 1000,
            Size = UDim2.new(1,0,1,0),
            BackgroundColor3 = DARKER_BG,
            BackgroundTransparency = 0.5,
            BorderSizePixel = 0,
            Parent = introGui,
        })
        local chainStage = new("Frame", {
            Name = "ChainSpearStage",
            ZIndex = 1000,
            AnchorPoint = Vector2.new(0.5,0.5),
            Position = UDim2.new(0.5,0,0.5,0),
            Size = UDim2.new(0.64,0,0.64,0),
            BackgroundTransparency = 1,
            Parent = intro,
        })
        new("UIAspectRatioConstraint",{Parent=chainStage})
        new("UISizeConstraint",{
            MinSize=Vector2.new(200,200),
            MaxSize=Vector2.new(280,280),
            Parent=chainStage
        })
        local rotorData = {
            {rot=-1094.822,trans=0.998},
            {rot=-1095.4,trans=0.998},
            {rot=-1095.978,trans=0.996},
            {rot=-1096.515,trans=0.995},
            {rot=-1097.052,trans=0.993},
            {rot=-1097.548,trans=0.991},
            {rot=-1098.004,trans=0.988},
            {rot=-1098.419,trans=0.985},
            {rot=-1098.794,trans=0.982},
            {rot=-1099.128,trans=0.978},
            {rot=-1099.421,trans=0.973},
        }
        for i,data in ipairs(rotorData) do
            local rotor = new("Frame", {
                Name="ChainSpearRotor"..i,
                ZIndex=1000,
                AnchorPoint=Vector2.new(0.5,0.5),
                Position=UDim2.new(0.5,0,0.5,0),
                Size=UDim2.new(1,0,1,0),
                BackgroundTransparency=1,
                Rotation=data.rot,
                Parent=chainStage,
            })
            new("ImageLabel", {
                Name="ChainSpearTrail"..i,
                ZIndex=1000,
                AnchorPoint=Vector2.new(0.73,0.02),
                Position=UDim2.new(0.5,0,0.5,0),
                Size=UDim2.new(0.553,0,0.829,0),
                BackgroundTransparency=1,
                Image="rbxassetid://118963313877514",
                ImageColor3=TRAIL_COLOR,
                ImageTransparency=data.trans,
                ScaleType=Enum.ScaleType.Fit,
                Parent=rotor,
            })
        end
        local introLogo = new("ImageLabel", {
            Name="IntroBanner",
            ZIndex=1002,
            AnchorPoint=Vector2.new(0.5,0.5),
            Position=UDim2.new(0.5,0,0.50,0),
            Size=UDim2.new(0.34,0,0,70),
            BackgroundTransparency=1,
            Image=_APEX_LARGE_ASSET,
            ImageTransparency=0,
            ScaleType=Enum.ScaleType.Fit,
            Parent=intro,
        })
        local tapAnywhere = new("TextLabel", {
            Name="TapAnywhere",
            ZIndex=1003,
            AnchorPoint=Vector2.new(0.5,0.5),
            Position=UDim2.new(0.5,0,0.50,48),
            Size=UDim2.new(0.7,0,0,20),
            BackgroundTransparency=1,
            Text="TAP ANYWHERE TO SKIP",
            TextColor3=Color3.fromRGB(255,255,255),
            TextStrokeColor3=Color3.fromRGB(0,0,0),
            TextStrokeTransparency=0.2,
            TextSize=11,
            Font=Enum.Font.GothamBlack,
            Parent=intro,
        })
        local discordInvite = new("TextLabel", {
            Name="DiscordInvite",
            ZIndex=1003,
            AnchorPoint=Vector2.new(0.5,0.5),
            Position=UDim2.new(0.5,0,0.50,68),
            Size=UDim2.new(0.7,0,0,18),
            BackgroundTransparency=1,
            Text="discord.gg/FZQ4RgFYw",
            TextColor3=Color3.fromRGB(255,255,255),
            TextStrokeColor3=Color3.fromRGB(0,0,0),
            TextStrokeTransparency=0.25,
            TextSize=10,
            Font=Enum.Font.GothamBlack,
            Parent=intro,
        })
        local tapCatcher = new("TextButton", {
            Name="TapCatcher",
            ZIndex=1004,
            Size=UDim2.new(1,0,1,0),
            BackgroundTransparency=1,
            Text="",
            AutoButtonColor=false,
            Parent=intro,
        })
        local skipped = false
        local function finishIntro()
            if skipped then return end
            skipped = true
            stopIntroPlayback()
            stopIntroPreview()
            introTween(intro,0.3,{BackgroundTransparency=1})
            for _,obj in ipairs(chainStage:GetDescendants()) do
                if obj:IsA("ImageLabel") then
                    introTween(obj,0.25,{ImageTransparency=1})
                end
            end
            introTween(introLogo,0.25,{ImageTransparency=1})
            introTween(tapAnywhere,0.25,{TextTransparency=1,TextStrokeTransparency=1})
            introTween(discordInvite,0.25,{TextTransparency=1,TextStrokeTransparency=1})
            task.delay(0.35,function()
                if introGui then introGui:Destroy() end
                Main.Size = origSize
                Main.Visible = not wasMinimizedBeforeIntro
                MiniFrame.Visible = wasMinimizedBeforeIntro
            end)
        end
        tapCatcher.MouseButton1Click:Connect(finishIntro)
        task.wait(0.15)
        if skipped then return end
        for i,rotor in ipairs(chainStage:GetChildren()) do
            if rotor:IsA("Frame") and rotor.Name:match("ChainSpearRotor") then
                local trail = rotor:FindFirstChildWhichIsA("ImageLabel")
                if trail then
                    task.delay((i-1)*0.035,function()
                        if skipped or not trail.Parent then return end
                        introTween(trail,0.45,{ImageTransparency=0.12})
                    end)
                end
                task.spawn(function()
                    local speed = 0.38 + (i*0.045)
                    while not skipped and rotor.Parent do
                        rotor.Rotation = rotor.Rotation + speed
                        RunService.Heartbeat:Wait()
                    end
                end)
            end
        end
        task.spawn(function()
            while not skipped and tapAnywhere.Parent do
                introTween(tapAnywhere,0.65,{TextTransparency=0.48})
                task.wait(0.65)
                if skipped then break end
                introTween(tapAnywhere,0.65,{TextTransparency=0})
                task.wait(0.65)
            end
        end)
        task.wait(12.0)
        if not skipped then finishIntro() end
    end)
end
_G.__AdaptDuelsRunIntro()
_G.AdaptDuelsForceSyncLoadedButtons = function()
pcall(function()
if setAutoTPVisual then setAutoTPVisual(autoTPEnabled) end
if autoTPEnabled then startAutoTP() else stopAutoTP() end
end)
pcall(function()
if setInfJumpVisual then setInfJumpVisual(infJumpEnabled) end
if setInfJumpInternal then setInfJumpInternal(infJumpEnabled) end
end)
pcall(function()
if setAntiRagdollVisual then setAntiRagdollVisual(antiRagdollEnabled) end
setAntiRagdoll(antiRagdollEnabled)
end)
pcall(function()
if _G.AdaptSetAutoLeft then _G.AdaptSetAutoLeft(autoLeftEnabled, true) end
if _G.AdaptSetAutoRight then _G.AdaptSetAutoRight(autoRightEnabled, true) end
end)
pcall(function()
if setAutoStealVisual then setAutoStealVisual(autoStealEnabled) end
if _G.AdaptAutoStealSync then _G.AdaptAutoStealSync() end
end)
pcall(function()
if _G.AdaptNormalAutoSwingSetVisual then _G.AdaptNormalAutoSwingSetVisual(autoSwingEnabled) end
if _G.AdaptMirrorTPDownSetVisual then _G.AdaptMirrorTPDownSetVisual(mirrorTPDownEnabled) end
if _G.AdaptAntiDesyncAutoSwingSetVisual then _G.AdaptAntiDesyncAutoSwingSetVisual(antiDesyncAutoSwingEnabled) end
if _G.AdaptAntiDesyncSetVisual then _G.AdaptAntiDesyncSetVisual(_G.AdaptAntiDesyncAimbotOn == true) end
if _G.AdaptAntiDesyncAimbotOn and _G.AdaptStartAntiDesyncAimbot then
_G.AdaptStartAntiDesyncAimbot()
elseif _G.AdaptStopAntiDesyncAimbot then
_G.AdaptStopAntiDesyncAimbot()
end
end)
pcall(function()
if selectedAimbotMode == "Anti Bypass" then
if _G.AdaptNormalAimbotStop then _G.AdaptNormalAimbotStop() end
if _G.AdaptAntiBypassAimbotOn and _G.AdaptAntiBypassStart then
_G.AdaptAntiBypassStart()
elseif _G.AdaptAntiBypassStop then
_G.AdaptAntiBypassStop()
end
else
if _G.AdaptAntiBypassStop then _G.AdaptAntiBypassStop() end
if _G.AdaptNormalAimbotOn and _G.AdaptNormalAimbotStart then
_G.AdaptNormalAimbotStart()
elseif _G.AdaptNormalAimbotStop then
_G.AdaptNormalAimbotStop()
end
end
if _G.AdaptRefreshAimbotVisual then _G.AdaptRefreshAimbotVisual() end
end)
pcall(function()
if setBatCounterVisual then setBatCounterVisual(batCounterEnabled) end
if setMedCounterVisual then setMedCounterVisual(medCounterEnabled) end
if setSafeModeVisual then setSafeModeVisual(antiKickEnabled) end
if batCounterEnabled then
if _G.AdaptStartBatCounter then _G.AdaptStartBatCounter() end
else
if _G.AdaptStopBatCounter then _G.AdaptStopBatCounter() end
end
if medCounterEnabled then
if _G.AdaptStartMedCounter then _G.AdaptStartMedCounter(LP.Character) end
else
if _G.AdaptStopMedCounter then _G.AdaptStopMedCounter() end
end
if _G.AdaptSetNoPlayerCollisionVisual then _G.AdaptSetNoPlayerCollisionVisual(_G.AdaptNoPlayerCollisionEnabled) end
if _G.AdaptNoPlayerCollisionEnabled then
if enableNoPlayerCollision then enableNoPlayerCollision() end
else
if disableNoPlayerCollision then disableNoPlayerCollision() end
end
if _G.AdaptSetAutoResetOnMed then
_G.AdaptSetAutoResetOnMed(autoResetOnMedEnabled, true)
else
if setAutoResetOnMedVisual then setAutoResetOnMedVisual(autoResetOnMedEnabled) end
end
end)
pcall(function()
if setPlayerESPVisual then setPlayerESPVisual(espEnabled) end
if espEnabled then if startPlayerESP then startPlayerESP() end; if BoxedESPOptions then BoxedESPOptions.box = false end else if stopPlayerESP then stopPlayerESP() end; if BoxedESPOptions then BoxedESPOptions.box = false end end
if setTracerESPVisual then setTracerESPVisual(showTracerEnabled) end
if BoxedESPOptions then BoxedESPOptions.tracer = false end
if refreshBoxedESP then refreshBoxedESP() end
if setRagdollCountdownVisual then setRagdollCountdownVisual(ragdollCountdownEnabled) end
if ragdollCountdownEnabled then hookRagdollCountdown(LP.Character) else stopRagdollCountdown() end
if setFPSBoostVisual then setFPSBoostVisual(fpsBoostEnabled) end
if fpsBoostEnabled then enableStretchRez() else disableStretchRez() end
if setAntiLagVisual then setAntiLagVisual(antiLagVisualEnabled) end
if antiLagVisualEnabled then enableAntiLag() else disableAntiLag() end
if setNukeOptimiserVisual then setNukeOptimiserVisual(nukeOptimiserEnabled) end
if nukeOptimiserEnabled then enableNukeOptimizer() else disableNukeOptimizer() end
if setFOVVisual then setFOVVisual(fovEnabled) end
if fovEnabled then enableCustomFov() else disableCustomFov() end
if setNoCamCollisionVisual then setNoCamCollisionVisual(noCamCollisionEnabled) end
if noCamCollisionEnabled then enableNoCamCollision() else disableNoCamCollision() end
if type(applyCustomSky) == "function" then
applyCustomSky((skyTheme and skyTheme ~= "") and skyTheme or "Off")
end
if skyValueLabel then skyValueLabel.Text = skyTheme or "Off" end
end)
do end
end
task.defer(function()
task.wait(0.35)
if type(applyCustomSky) == "function" then
pcall(function() applyCustomSky((skyTheme and skyTheme ~= "") and skyTheme or "Off") end)
end
if skyValueLabel then skyValueLabel.Text = skyTheme or "Off" end
end)
task.defer(_G.AdaptDuelsForceSyncLoadedButtons)
task.delay(1, function()
if _G.AdaptDuelsForceSyncLoadedButtons then _G.AdaptDuelsForceSyncLoadedButtons() end
end)
task.defer(function()
task.wait(0.2)
if _G.AdaptSyncToggleVisuals then _G.AdaptSyncToggleVisuals() end
end)
customFontVisualEnabled = false
if V then V.customFontEnabled = false end
function enableCustomFont() customFontVisualEnabled=false; if V then V.customFontEnabled=false end end
function disableCustomFont() customFontVisualEnabled=false; if V then V.customFontEnabled=false end end
_G.AdaptDuelsApplySavedGameplayStates = function()
pcall(function()
if setAutoTPVisual then setAutoTPVisual(autoTPEnabled == true) end
if autoTPEnabled then startAutoTP() else stopAutoTP() end
end)
pcall(function()
if setInfJumpVisual then setInfJumpVisual(infJumpEnabled == true) end
if setInfJumpInternal then setInfJumpInternal(infJumpEnabled == true) end
end)
pcall(function()
if setAntiRagdollVisual then setAntiRagdollVisual(antiRagdollEnabled == true) end
if setAntiRagdoll then setAntiRagdoll(antiRagdollEnabled == true) end
end)
pcall(function()
if _G.AdaptAntiVoidVisual then _G.AdaptAntiVoidVisual(_G.AdaptAntiVoidEnabled == true) end
_G.AdaptAntiVoidSet(_G.AdaptAntiVoidEnabled == true)
end)
pcall(function()
if _G.AdaptAntiResetVisual then _G.AdaptAntiResetVisual(_G.AdaptAntiResetEnabled == true) end
_G.AdaptSetAntiReset(_G.AdaptAntiResetEnabled == true)
end)
pcall(function()
if setAutoStealVisual then setAutoStealVisual(autoStealEnabled == true) end
if _G.AdaptAutoStealSync then _G.AdaptAutoStealSync() end
end)
pcall(function()
if setBatCounterVisual then setBatCounterVisual(batCounterEnabled == true) end
if batCounterEnabled and _G.AdaptStartBatCounter then _G.AdaptStartBatCounter() elseif _G.AdaptStopBatCounter then _G.AdaptStopBatCounter() end
end)
pcall(function()
if setMedCounterVisual then setMedCounterVisual(medCounterEnabled == true) end
if medCounterEnabled and _G.AdaptStartMedCounter then _G.AdaptStartMedCounter(LP.Character) elseif _G.AdaptStopMedCounter then _G.AdaptStopMedCounter() end
end)
pcall(function()
if _G.AdaptSetNoPlayerCollisionVisual then _G.AdaptSetNoPlayerCollisionVisual(_G.AdaptNoPlayerCollisionEnabled == true) end
if _G.AdaptNoPlayerCollisionEnabled then enableNoPlayerCollision() else disableNoPlayerCollision() end
end)
pcall(function()
if setSafeModeVisual then setSafeModeVisual(antiKickEnabled == true) end
end)
pcall(function()
if _G.AdaptSetAutoResetOnMed then _G.AdaptSetAutoResetOnMed(autoResetOnMedEnabled == true, true) end
end)
pcall(function()
if setPlayerESPVisual then setPlayerESPVisual(espEnabled == true) end
if espEnabled then if startPlayerESP then startPlayerESP() end else if stopPlayerESP then stopPlayerESP() end end
end)
pcall(function()
if setTracerESPVisual then setTracerESPVisual(showTracerEnabled == true) end
if BoxedESPOptions then BoxedESPOptions.tracer = showTracerEnabled == true end
if refreshBoxedESP then refreshBoxedESP() end
end)
pcall(function()
if setRagdollCountdownVisual then setRagdollCountdownVisual(ragdollCountdownEnabled == true) end
if ragdollCountdownEnabled then hookRagdollCountdown(LP.Character) else stopRagdollCountdown() end
end)
pcall(function()
if setFPSBoostVisual then setFPSBoostVisual(fpsBoostEnabled == true) end
if fpsBoostEnabled then enableStretchRez() else disableStretchRez() end
end)
pcall(function()
if setAntiLagVisual then setAntiLagVisual(antiLagVisualEnabled == true) end
if antiLagVisualEnabled then enableAntiLag() else disableAntiLag() end
end)
pcall(function()
if setNukeOptimiserVisual then setNukeOptimiserVisual(nukeOptimiserEnabled == true) end
if nukeOptimiserEnabled then enableNukeOptimizer() else disableNukeOptimizer() end
end)
pcall(function()
if setFOVVisual then setFOVVisual(fovEnabled == true) end
if fovEnabled then enableCustomFov() else disableCustomFov() end
end)
pcall(function()
if setNoCamCollisionVisual then setNoCamCollisionVisual(noCamCollisionEnabled == true) end
if noCamCollisionEnabled then enableNoCamCollision() else disableNoCamCollision() end
end)
pcall(function()
if type(applyCustomSky) == "function" then applyCustomSky((skyTheme and skyTheme ~= "") and skyTheme or "Off") end
if skyValueLabel then skyValueLabel.Text = skyTheme or "Off" end
end)
pcall(function()
if syncAnimationPackIndex then syncAnimationPackIndex() end
if refreshAnimationPackRow then refreshAnimationPackRow() end
if applySavedAnimationPackToCharacter then applySavedAnimationPackToCharacter(LP.Character) end
end)
end
task.defer(function()
task.wait(0.25)
if _G.AdaptDuelsApplySavedGameplayStates then _G.AdaptDuelsApplySavedGameplayStates() end
end)
task.delay(1.25, function()
if _G.AdaptDuelsApplySavedGameplayStates then _G.AdaptDuelsApplySavedGameplayStates() end
end)
task.delay(3, function()
if antiLagVisualEnabled and type(applyKTMOptimization) == "function" then pcall(applyKTMOptimization) end
if nukeOptimiserEnabled and type(applyKTMOptimization) == "function" then pcall(applyKTMOptimization) end
end)
_G.AdaptAutoTPRestoreWanted = _G.AdaptAutoTPRestoreWanted or false
_G.AdaptAutoTPRestoreBlockedUntil = _G.AdaptAutoTPRestoreBlockedUntil or 0
function aceAnyAimbotActive()
return (_G.AdaptNormalAimbotOn == true) or (_G.AdaptAntiBypassAimbotOn == true) or (_G.AdaptAntiDesyncAimbotOn == true) or (_G.AdaptAntiDesyncAimbotOn == true)
end
_G.AdaptStopAutoTPForAction = function()
if autoTPEnabled then
_G.AdaptAutoTPRestoreWanted = true
_G.AdaptAutoTPRestoreBlockedUntil = tick() + 0.35
stopAutoTP()
if setAutoTPVisual then setAutoTPVisual(false) end
end
end
function aceTryRestoreAutoTP()
if not _G.AdaptAutoTPRestoreWanted then return end
if tick() < (_G.AdaptAutoTPRestoreBlockedUntil or 0) then return end
if aceAnyAimbotActive() then return end
if dropBrainrotActive then return end
_G.AdaptAutoTPRestoreWanted = false
startAutoTP()
if setAutoTPVisual then setAutoTPVisual(true) end
do end
end
RunService.Heartbeat:Connect(aceTryRestoreAutoTP)
_G._oldAdaptStopNormalAimbot = _G.AdaptStopNormalAimbot
_G.AdaptStopNormalAimbot = function(...)
local r = {_G._oldAdaptStopNormalAimbot(...)}
_G.AdaptAutoTPRestoreBlockedUntil = tick() + 0.05
task.delay(0.08, aceTryRestoreAutoTP)
return unpack(r)
end
_G.AdaptNormalAimbotStop = _G.AdaptStopNormalAimbot
_G._oldAdaptStopAntiBypassAimbot = _G.AdaptStopAntiBypassAimbot
_G.AdaptStopAntiBypassAimbot = function(...)
local r = {_G._oldAdaptStopAntiBypassAimbot(...)}
_G.AdaptAutoTPRestoreBlockedUntil = tick() + 0.05
task.delay(0.08, aceTryRestoreAutoTP)
return unpack(r)
end
_G.AdaptAntiBypassStop = _G.AdaptStopAntiBypassAimbot
_G._oldAdaptStopAntiDesyncAimbot = _G.AdaptStopAntiDesyncAimbot
_G.AdaptStopAntiDesyncAimbot = function(...)
local r = {_G._oldAdaptStopAntiDesyncAimbot(...)}
_G.AdaptAutoTPRestoreBlockedUntil = tick() + 0.05
task.delay(0.08, aceTryRestoreAutoTP)
return unpack(r)
end
task.spawn(function()
local wasDropping = false
while task.wait(0.05) do
if dropBrainrotActive then
wasDropping = true
elseif wasDropping then
wasDropping = false
_G.AdaptAutoTPRestoreBlockedUntil = tick() + 0.05
task.delay(0.08, aceTryRestoreAutoTP)
end
end
end)
function aceRepairKeybinds()
for keyId, defaultKey in pairs(DEFAULT_SPEED_KEYBINDS) do
if speedKeybinds[keyId] == nil or speedKeybinds[keyId] == Enum.KeyCode.Unknown then
speedKeybinds[keyId] = defaultKey
end
end
if speedKeybinds.AntiDesyncAimbot == nil then
speedKeybinds.AntiDesyncAimbot = Enum.KeyCode.V
end
if tpDownKeybind == Enum.KeyCode.Unknown then tpDownKeybind = DEFAULT_TP_DOWN_KEYBIND end
if refreshAllSpeedKeybinds then refreshAllSpeedKeybinds() end
if refreshTPDownKeybind then refreshTPDownKeybind() end
end
_G._oldSaveAdaptConfigStable = saveAdaptConfig
saveAdaptConfig = function()
aceRepairKeybinds()
return _G._oldSaveAdaptConfigStable()
end
aceRepairKeybinds()
task.defer(function()
task.wait(0.2)
aceRepairKeybinds()
do end
end)
task.defer(function()
task.wait(0.35)
local TS = game:GetService("TweenService")
for _, oldName in ipairs({"AdaptMobileButtons", "AdaptMobileButtons"}) do
local old = PlayerGui:FindFirstChild(oldName)
if old then old:Destroy() end
end
local mobileGui = Instance.new("ScreenGui")
mobileGui.Name = "AdaptMobileButtons"
mobileGui.ResetOnSpawn = false
mobileGui.IgnoreGuiInset = true
mobileGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
mobileGui.DisplayOrder = 1000
safeParentGui(mobileGui)
mobileGui.Enabled = not (_G.AdaptHideMobileButtons == true)
_G.AdaptMobileButtonRefs = {}
local mobileButtons = _G.AdaptMobileButtonRefs
function _G.AdaptApplyMobileButtonsHidden()
local shouldHide = (_G.AdaptHideMobileButtons == true)
local g = nil
pcall(function()
    g = PlayerGui:FindFirstChild("AdaptMobileButtons")
end)
if not g then
    pcall(function()
        local cg = game:GetService("CoreGui")
        g = cg and cg:FindFirstChild("AdaptMobileButtons")
    end)
end
if not g and gethui then
    pcall(function()
        local hui = gethui()
        g = hui and hui:FindFirstChild("AdaptMobileButtons")
    end)
end
if not g and mobileGui and mobileGui.Parent then
    g = mobileGui
end
if g then
    g.Enabled = not shouldHide
end
if setHideMobileButtonsVisual then
    pcall(setHideMobileButtonsVisual, shouldHide)
end
end
local function normalizeMobileImage(value)
value = tostring(value or ""):gsub("^%s+", ""):gsub("%s+$", "")
if value == "" then return "" end
local id = value:match("^(%d+)$")
if id then return "rbxassetid://" .. id end
local embedded = value:match("[?&]id=(%d+)") or value:match("/(%d+)[/%?]?")
if embedded then return "rbxassetid://" .. embedded end
return value
end
function _G.AdaptApplyMobileButtonImage()
local image = normalizeMobileImage(_G.AdaptMobileButtonImage)
for _, entry in pairs(mobileButtons) do
local btn = entry and entry.btn
local img = btn and btn:FindFirstChild("MobileBackgroundImage")
if img then
img.Image = image
img.ImageColor3 = _G.AdaptThemeColors[_G.AdaptThemeName] or _G.AdaptThemeColors.WHITE
img.Visible = image ~= ""
end
end
end
function _G.AdaptApplyMobileButtonShape()
local shape = tostring(_G.AdaptMobileButtonShape or "ROUNDED"):upper()
if shape ~= "CIRCLE" and shape ~= "SQUARE" and shape ~= "ROUNDED" then shape = "ROUNDED" end
_G.AdaptMobileButtonShape = shape
for key, entry in pairs(mobileButtons) do
local btn = entry and entry.btn
local holder = entry and entry.holder
if btn and holder then
local isSquare = shape == "SQUARE"
holder.Size = UDim2.new(0,58,0,58)
btn.Font = Enum.Font.GothamMedium
btn.TextSize = 10
local textOverlay = btn:FindFirstChild("MobileButtonText")
if textOverlay then
textOverlay.Font = btn.Font
textOverlay.TextSize = btn.TextSize
end
local radius = UDim.new(0,10)
if shape == "CIRCLE" then radius = UDim.new(1,0) end
if isSquare then radius = UDim.new(0,10) end
local c = btn:FindFirstChildOfClass("UICorner")
if c then c.CornerRadius = radius end
local img = btn:FindFirstChild("MobileBackgroundImage")
local ic = img and img:FindFirstChildOfClass("UICorner")
if ic then ic.CornerRadius = radius end
local glow = holder:FindFirstChild("Glow")
local gc = glow and glow:FindFirstChildOfClass("UICorner")
if gc then gc.CornerRadius = radius end
local dot = btn:FindFirstChild("Dot")
if isSquare then
if not dot then
 dot = Instance.new("Frame")
 dot.Name = "Dot"
 dot.Size = UDim2.new(0, 6, 0, 6)
 dot.Position = UDim2.new(1, -12, 0, 7)
 dot.BackgroundColor3 = Color3.fromRGB(80,80,95)
 dot.BorderSizePixel = 0
 dot.ZIndex = btn.ZIndex + 2
 dot.Parent = btn
 Instance.new("UICorner", dot).CornerRadius = UDim.new(1,0)
end
dot.Visible = true
else
if dot then dot.Visible = false end
end
end
end
end
function _G.AdaptApplyMobileButtonSize()
_G.AdaptMobileButtonScale = math.clamp(tonumber(_G.AdaptMobileButtonScale) or 1.00, 0.30, 1.35)
for _, entry in pairs(mobileButtons) do
local holder = entry and entry.holder
if holder then
local sc = holder:FindFirstChild("MobileButtonScale") or Instance.new("UIScale")
sc.Name = "MobileButtonScale"
sc.Scale = _G.AdaptMobileButtonScale
sc.Parent = holder
end
end
pcall(function()
local gui = PlayerGui:FindFirstChild("AdaptDuelsAdaptReconstruct") or PlayerGui:FindFirstChild("AdaptHubPolished") or PlayerGui:FindFirstChild("CyberHub")
local root = gui or PlayerGui
for _, obj in ipairs(root:GetDescendants()) do
if obj.Name == "Mobile Buttons Size" then
local valueBox = obj:FindFirstChild("Value")
if valueBox and valueBox:IsA("TextLabel") then
valueBox.Text = string.format("%.2f", _G.AdaptMobileButtonScale)
end
end
end
end)
end
local function setActive(btn, state)
if not btn then return end
local pressed = btn:GetAttribute("AdaptMobilePressed") == true
state = (state == true) or pressed
local visualState = state and "on" or "off"
if btn:GetAttribute("AdaptMobileVisualState") == visualState then return end
btn:SetAttribute("AdaptMobileVisualState", visualState)
local holder = btn.Parent
local glow = holder and holder:FindFirstChild("Glow")
local st = btn:FindFirstChildOfClass("UIStroke")
local textOverlay = btn:FindFirstChild("MobileButtonText")
local noneBg = btn:FindFirstChild("ButtonNoneBackground")
local noneGrad = noneBg and noneBg:FindFirstChild("ButtonNoneGradient")
local dot = btn:FindFirstChild("Dot")
if noneGrad then noneGrad.Enabled = not state end
if noneBg then
TS:Create(noneBg,TweenInfo.new(0.18),{
BackgroundColor3 = state and Color3.fromRGB(220,220,220) or Color3.fromRGB(255,255,255)
}):Play()
end
if textOverlay then
TS:Create(textOverlay, TweenInfo.new(0.18), {
TextColor3 = state and Color3.fromRGB(0,0,0) or Color3.fromRGB(255,255,255),
}):Play()
end
if st then
TS:Create(st, TweenInfo.new(0.18), {
Color = Color3.fromRGB(255,255,255),
Thickness = 1.1,
Transparency = state and 0.35 or 0.55,
}):Play()
end
if dot and dot.Visible then
TS:Create(dot, TweenInfo.new(0.16), {
BackgroundColor3 = state and Color3.fromRGB(0,0,0) or Color3.fromRGB(80,80,95),
}):Play()
end
if glow then
glow.Visible = false
glow.BackgroundTransparency = 1
local gs = glow:FindFirstChildOfClass("UIStroke")
if gs then gs.Transparency = 1 end
end
end
local function pulse(btn)
if not btn then return end
btn:SetAttribute("AdaptMobilePressed", true)
setActive(btn, true)
task.delay(0.18, function()
if btn and btn.Parent then
btn:SetAttribute("AdaptMobilePressed", false)
setActive(btn, false)
end
end)
end
local function makeButton(key, label, pos, onPress, customSize)
local holder = Instance.new("Frame")
holder.Name = "MBH_" .. key
holder.Size = customSize or UDim2.new(0,58,0,58)
holder.Position = pos
holder.BackgroundTransparency = 1
holder.BorderSizePixel = 0
holder.ZIndex = 1000
holder.Active = true
holder.Parent = mobileGui
local glow = Instance.new("Frame", holder)
glow.Name = "Glow"
glow.Size = UDim2.new(1, 4, 1, 4)
glow.Position = UDim2.new(0, -2, 0, -2)
glow.BackgroundColor3 = Color3.fromRGB(255,255,255)
glow.BackgroundTransparency = 1
glow.BorderSizePixel = 0
glow.ZIndex = 1000
Instance.new("UICorner", glow).CornerRadius = UDim.new(0, 13)
local glowStroke = Instance.new("UIStroke", glow)
glowStroke.Color = Color3.fromRGB(255,255,255)
glowStroke.Thickness = 0.8
glowStroke.Transparency = 1
glowStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
local btn = Instance.new("TextButton", holder)
btn.Name = "MB_" .. key
btn.Size = UDim2.new(1, 0, 1, 0)
btn.Position = UDim2.new(0, 0, 0, 0)
btn.BackgroundColor3 = Color3.fromRGB(255,255,255)
btn.BackgroundTransparency = 1
btn.BorderSizePixel = 0
btn.Text = label
btn.TextColor3 = Color3.fromRGB(255,255,255)
btn.Font = Enum.Font.GothamMedium
btn.TextSize = 11
btn.TextWrapped = true
btn.AutoButtonColor = false
btn.ZIndex = 1002
btn.Active = true
Instance.new("UICorner", btn).CornerRadius = UDim.new(0,10)
local noneBg = Instance.new("ImageLabel", btn)
noneBg.Name = "ButtonNoneBackground"
noneBg.Size = UDim2.new(1,0,1,0)
noneBg.Position = UDim2.new(0,0,0,0)
noneBg.BackgroundColor3 = Color3.fromRGB(255,255,255)
noneBg.BorderSizePixel = 0
noneBg.ZIndex = btn.ZIndex
noneBg.Parent = btn
Instance.new("UICorner", noneBg).CornerRadius = UDim.new(0,10)
local noneGrad = Instance.new("UIGradient", noneBg)
noneGrad.Name = "ButtonNoneGradient"
noneGrad.Rotation = 25
noneGrad.Color = ColorSequence.new({
ColorSequenceKeypoint.new(0,Color3.fromRGB(22,22,25)),
ColorSequenceKeypoint.new(0.18,Color3.fromRGB(2,2,3)),
ColorSequenceKeypoint.new(0.82,Color3.fromRGB(2,2,3)),
ColorSequenceKeypoint.new(1,Color3.fromRGB(22,22,25))
})
local bgImage = Instance.new("ImageLabel", btn)
bgImage.Name = "MobileBackgroundImage"
bgImage.BackgroundTransparency = 1
bgImage.BorderSizePixel = 0
bgImage.Size = UDim2.new(1, 0, 1, 0)
bgImage.Position = UDim2.new(0, 0, 0, 0)
bgImage.Image = normalizeMobileImage(_G.AdaptMobileButtonImage)
bgImage.ImageColor3 = _G.AdaptThemeColors[_G.AdaptThemeName] or _G.AdaptThemeColors.WHITE
bgImage.ImageTransparency = 0.18
bgImage.ScaleType = Enum.ScaleType.Crop
bgImage.Visible = bgImage.Image ~= ""
bgImage.ZIndex = btn.ZIndex
local bgCorner = Instance.new("UICorner", bgImage)
bgCorner.CornerRadius = UDim.new(0,10)
local textOverlay = Instance.new("TextLabel", btn)
textOverlay.Name = "MobileButtonText"
textOverlay.BackgroundTransparency = 1
textOverlay.Size = UDim2.new(1, -8, 1, -8)
textOverlay.Position = UDim2.new(0, 4, 0, 4)
textOverlay.Text = label
textOverlay.TextColor3 = Color3.fromRGB(255,255,255)
textOverlay.TextStrokeColor3 = Color3.fromRGB(0,0,0)
textOverlay.TextStrokeTransparency = 1
textOverlay.Font = Enum.Font.GothamBlack
textOverlay.TextSize = 11
textOverlay.TextWrapped = true
textOverlay.TextXAlignment = Enum.TextXAlignment.Center
textOverlay.TextYAlignment = Enum.TextYAlignment.Center
textOverlay.ZIndex = btn.ZIndex + 1
local mobileTextStroke = Instance.new("UIStroke", textOverlay)
mobileTextStroke.Thickness = 1.4
mobileTextStroke.Transparency = 0
btn.TextTransparency = 1
local stroke = Instance.new("UIStroke", btn)
stroke.Color = Color3.fromRGB(255,255,255)
stroke.Thickness = 1.1
stroke.Transparency = 0.55
stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
local pressing, dragging = false, false
local pressInput = nil
local pressPos, holderStart = nil, nil
btn.InputBegan:Connect(function(i)
if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
pressing = true
pressInput = i
dragging = false
pressPos = i.Position
holderStart = holder.Position
btn:SetAttribute("AdaptMobilePressed", true)
setActive(btn, true)
pcall(function()
TS:Create(btn, TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
Position = UDim2.new(0, 0, 0, 4),
Size = UDim2.new(1, 0, 1, -4)
}):Play()
end)
end
end)
btn.InputEnded:Connect(function(i)
if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
if i.UserInputType == Enum.UserInputType.Touch and pressInput and i ~= pressInput then return end
if pressing and not dragging then pcall(onPress, btn) end
if dragging then do end end
pressing = false
pressInput = nil
dragging = false
btn:SetAttribute("AdaptMobilePressed", false)
pcall(function()
TS:Create(btn, TweenInfo.new(0.10, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
Position = UDim2.new(0, 0, 0, 0),
Size = UDim2.new(1, 0, 1, 0)
}):Play()
end)
task.delay(0.08, function()
if btn and btn.Parent then
local keepOn = false
if key == "autoLeft" then keepOn = autoLeftEnabled == true
elseif key == "autoRight" then keepOn = autoRightEnabled == true
elseif key == "aimbot" then keepOn = (_G.AdaptNormalAimbotOn == true) or (_G.AdaptAntiBypassAimbotOn == true)
elseif key == "antiDesync" then keepOn = _G.AdaptAntiDesyncAimbotOn == true
elseif key == "carry" then keepOn = currentSpeedMode == "Carry"
elseif key == "laggerNormal" then keepOn = currentSpeedMode == "Lagger"
elseif key == "laggerCarry" then keepOn = currentSpeedMode == "Lagger Carry"
end
setActive(btn, keepOn)
end
end)
end
end)
UserInputService.InputChanged:Connect(function(i)
if _G.AdaptGuiLocked == true or not pressing then return end
if i.UserInputType == Enum.UserInputType.Touch then
if i ~= pressInput then return end
elseif i.UserInputType ~= Enum.UserInputType.MouseMovement then return end
local delta = i.Position - pressPos
if not dragging and (math.abs(delta.X) > 6 or math.abs(delta.Y) > 6) then dragging = true end
if dragging then
holder.Position = UDim2.new(holderStart.X.Scale, holderStart.X.Offset + delta.X, holderStart.Y.Scale, holderStart.Y.Offset + delta.Y)
end
end)
mobileButtons[key] = {holder = holder, btn = btn, setActive = function(state) setActive(btn, state) end}
return btn
end
local AdaptResetCooldown = false
local AdaptResetThread = nil
local AdaptResetCharacter = nil
local AdaptResetSuccessful = false
local AdaptStopResetSequence = false
local AdaptCameraLocked = false
local AdaptLockedCameraCFrame = nil
local AdaptResetMaxDuration = 0.05
function _G.AdaptInstantReset()
if AdaptResetCooldown then return end
AdaptResetCooldown = true
AdaptResetSuccessful = false
AdaptStopResetSequence = false
AdaptCameraLocked = false
local character = LP.Character
if not character then
AdaptResetCooldown = false
return
end
local humanoid = character:FindFirstChildOfClass("Humanoid")
if not humanoid then
AdaptResetCooldown = false
return
end
local camera = workspace.CurrentCamera
if camera then
AdaptLockedCameraCFrame = camera.CFrame
AdaptCameraLocked = true
camera.CFrame = AdaptLockedCameraCFrame
end
AdaptResetCharacter = character
local isRespawning = false
AdaptResetThread = task.spawn(function()
local attempts = 0
local maxAttempts = 40
local originalHipHeight = humanoid.HipHeight
while character and character.Parent and humanoid and humanoid.Health > 0 and not isRespawning and not AdaptStopResetSequence do
if LP.Character ~= character then
isRespawning = true
break
end
pcall(function()
humanoid.HipHeight = 1e30
humanoid.AutoRotate = true
local rootPart = character:FindFirstChild("HumanoidRootPart")
if rootPart then
rootPart.CanCollide = false
end
for _, part in ipairs(character:GetChildren()) do
if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
part.CanCollide = false
end
end
end)
if not character or not character.Parent or not humanoid or humanoid.Health <= 0 or LP.Character ~= character then
AdaptResetSuccessful = true
break
end
attempts += 1
if attempts >= maxAttempts then break end
task.wait(AdaptResetMaxDuration)
end
if not AdaptResetSuccessful and character and character.Parent and humanoid and humanoid.Health > 0 and not isRespawning then
pcall(function()
humanoid.Health = 0
end)
task.wait(0.1)
if not character.Parent or humanoid.Health <= 0 then
AdaptResetSuccessful = true
end
end
if not AdaptResetSuccessful and character and character.Parent and humanoid then
pcall(function()
humanoid.HipHeight = originalHipHeight
local rootPart = character:FindFirstChild("HumanoidRootPart")
if rootPart then
rootPart.CanCollide = true
end
for _, part in ipairs(character:GetChildren()) do
if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
part.CanCollide = true
end
end
end)
end
AdaptCameraLocked = false
AdaptResetCooldown = false
AdaptResetThread = nil
AdaptResetCharacter = nil
AdaptStopResetSequence = false
end)
end
function _G.AdaptStopInstantReset()
AdaptStopResetSequence = true
if AdaptResetThread then
pcall(task.cancel, AdaptResetThread)
AdaptResetThread = nil
end
AdaptResetCooldown = false
AdaptResetCharacter = nil
AdaptCameraLocked = false
end
LP.CharacterAdded:Connect(function()
_G.AdaptStopInstantReset()
AdaptResetSuccessful = false
AdaptStopResetSequence = false
AdaptCameraLocked = false
end)
RunService.RenderStepped:Connect(function()
if AdaptCameraLocked and AdaptLockedCameraCFrame and workspace.CurrentCamera then
workspace.CurrentCamera.CFrame = AdaptLockedCameraCFrame
end
end)
local defaults = {
drop         = UDim2.new(1,-132,0.5,-161),
autoRight    = UDim2.new(1,-66, 0.5,-161),
aimbot       = UDim2.new(1,-132,0.5,-95),
autoLeft     = UDim2.new(1,-66, 0.5,-95),
tp           = UDim2.new(1,-132,0.5,-29),
laggerNormal = UDim2.new(1,-66, 0.5,-29),
antiDesync   = UDim2.new(1,-132,0.5,37),
carry        = UDim2.new(1,-66, 0.5,37),
instaReset   = UDim2.new(1,-132,0.5,103),
}
function _G.AdaptResetMobileButtons()
_G.AdaptMobileButtonScale = AdaptAutoMobile and 0.90 or 1.00
_G.AdaptMobileButtonImage = ""
_G.AdaptHideMobileButtons = false
_G.AdaptMobileButtonShape = "ROUNDED"
for key, defaultPos in pairs(defaults) do
local entry = mobileButtons[key]
local holder = entry and entry.holder
if holder then
holder.Position = defaultPos
end
end
_G.AdaptApplyMobileButtonSize()
_G.AdaptApplyMobileButtonsHidden()
_G.AdaptApplyMobileButtonShape()
_G.AdaptApplyMobileButtonImage()
_G.AdaptApplyMobileButtonShape()
do end
end
makeButton("drop", "DROP\nBRAINROT", defaults.drop, function(btn)
if runDropBrainrot then runDropBrainrot() elseif runDrop then runDrop() end
pulse(btn)
end)
local instantResetBtn = makeButton("instaReset", "INSTANT RESET", defaults.instaReset, function(btn)
if _G.AdaptInstantReset then
_G.AdaptInstantReset()
end
pulse(btn)
end, UDim2.new(0,124,0,58))
if instantResetBtn then
instantResetBtn.Name = "Instant Reset"
instantResetBtn.Visible = true
local instantHolder = instantResetBtn.Parent
if instantHolder then
instantHolder.Name = "Instant Reset Holder"
instantHolder.Visible = true
instantHolder.Size = UDim2.new(0,124,0,58)
instantHolder.Position = defaults.instaReset
instantHolder.ZIndex = 1000
end
end
makeButton("autoLeft", "AUTO LEFT", defaults.autoLeft, function()
if _G.AdaptSetAutoLeft then _G.AdaptSetAutoLeft(not autoLeftEnabled) end
end)
makeButton("aimbot", "BAT AIMBOT", defaults.aimbot, function(btn)
if _G.AdaptSafeModeIsLocked and _G.AdaptSafeModeIsLocked() then return end
selectedAimbotMode = "Normal"
if _G.AdaptToggleSelectedAimbot then _G.AdaptToggleSelectedAimbot() end
task.delay(0.03, function()
setActive(btn, _G.AdaptNormalAimbotOn == true)
end)
end)
makeButton("autoRight", "AUTO RIGHT", defaults.autoRight, function()
if _G.AdaptSetAutoRight then _G.AdaptSetAutoRight(not autoRightEnabled) end
end)
makeButton("laggerNormal", "LAGGER MODE", defaults.laggerNormal, function(btn)
if setSpeedMode then
if currentSpeedMode == "Lagger" or currentSpeedMode == "Lagger Carry" then
setSpeedMode("Normal")
else
setSpeedMode("Lagger")
end
end
task.delay(0.03,function()
setActive(btn,currentSpeedMode=="Lagger" or currentSpeedMode=="Lagger Carry")
end)
end)
makeButton("antiDesync", "TP BAT", defaults.antiDesync, function(btn)
if _G.AdaptSafeModeIsLocked and _G.AdaptSafeModeIsLocked() then return end
if _G.AdaptToggleAntiDesyncAimbot then
_G.AdaptToggleAntiDesyncAimbot()
end
task.delay(0.03, function()
setActive(btn, _G.AdaptAntiDesyncAimbotOn == true)
end)
end)
makeButton("tp", "TP DOWN", defaults.tp, function(btn)
if runTPFloor then runTPFloor() end
pulse(btn)
end)
makeButton("carry", "CARRY SPEED", defaults.carry, function()
if setSpeedMode then
setSpeedMode(currentSpeedMode == "Carry" and "Normal" or "Carry")
end
end)
task.defer(function()
task.wait(0.15)
local entry = mobileButtons and mobileButtons.instaReset
local holder = entry and entry.holder
if holder then
holder.Visible = true
holder.Size = UDim2.new(0,124,0,58)
holder.Position = defaults.instaReset
holder.ZIndex = 1000
end
local btn = entry and entry.btn
if btn then
btn.Visible = true
btn.Name = "Instant Reset"
end
end)
_G.AdaptApplyMobileButtonSize()
_G.AdaptApplyMobileButtonsHidden()
task.defer(function()
    task.wait(0.15)
    if mobileGui then
        mobileGui.Enabled = not (_G.AdaptHideMobileButtons == true)
    end
    pcall(_G.AdaptApplyMobileButtonsHidden)
end)
RunService.Heartbeat:Connect(function()
if mobileButtons.autoLeft then mobileButtons.autoLeft.setActive(autoLeftEnabled == true) end
if mobileButtons.autoRight then mobileButtons.autoRight.setActive(autoRightEnabled == true) end
if mobileButtons.aimbot then mobileButtons.aimbot.setActive(_G.AdaptNormalAimbotOn == true) end
if mobileButtons.antiDesync then mobileButtons.antiDesync.setActive(_G.AdaptAntiDesyncAimbotOn == true) end
if mobileButtons.carry then mobileButtons.carry.setActive(currentSpeedMode == "Carry") end
if mobileButtons.laggerNormal then mobileButtons.laggerNormal.setActive(currentSpeedMode == "Lagger" or currentSpeedMode == "Lagger Carry") end
end)
end)
task.defer(function()
task.wait(1)
pcall(function()
_G.AdaptApplyMovingEdgeLights(PlayerGui)
end)
end)
pcall(function()
if hookfunction and newcclosure then
local _xKickRemote = nil
local _xOldFire
_xOldFire = hookfunction(Instance.new("RemoteEvent").FireServer, newcclosure(function(self, ...)
if not _xKickRemote and typeof(self) == "Instance" and self:IsA("RemoteEvent") and self.Name:sub(1,3) == "RE/" then
_xKickRemote = self
end
return _xOldFire(self, ...)
end))
end
end)
do
local function ensureCorner(obj, radius)
    if not obj or not (obj:IsA("Frame") or obj:IsA("TextButton") or obj:IsA("ImageButton")) then return end
    local c = obj:FindFirstChildOfClass("UICorner")
    if not c then
        c = Instance.new("UICorner")
        c.Parent = obj
    end
    c.CornerRadius = UDim.new(0, radius or 10)
end
local function ensureButtonStroke(obj)
    if not obj or not (obj:IsA("TextButton") or obj:IsA("ImageButton")) then return end
    local s = obj:FindFirstChildOfClass("UIStroke")
    if not s then
        s = Instance.new("UIStroke")
        s.Parent = obj
    end
    s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    s.Thickness = 1
    s.Transparency = 0.45
    s.Color = COLORS.stroke
end
local function bindHover(obj, normalTransparency)
    if not obj or obj:GetAttribute("ApexHoverBound") then return end
    if not (obj:IsA("GuiButton") or obj:IsA("Frame")) then return end
    if obj:IsA("Frame") and obj.Parent and pages and pages[obj.Parent.Name] ~= obj.Parent then return end
    if obj.BackgroundTransparency >= 0.99 then return end
    obj:SetAttribute("ApexHoverBound", true)
    normalTransparency = normalTransparency or 0.5
    obj.BackgroundTransparency = normalTransparency
    obj.MouseEnter:Connect(function()
        tween(obj, {BackgroundTransparency = 0.35}, 0.14)
    end)
    obj.MouseLeave:Connect(function()
        tween(obj, {BackgroundTransparency = normalTransparency}, 0.14)
    end)
    if obj:IsA("GuiButton") then
        obj.MouseButton1Down:Connect(function()
            tween(obj, {BackgroundTransparency = 0.35}, 0.18)
        end)
        obj.MouseButton1Up:Connect(function()
            local inside = false
            pcall(function()
                local m = UserInputService:GetMouseLocation()
                local p = obj.AbsolutePosition
                local s = obj.AbsoluteSize
                inside = m.X >= p.X and m.X <= p.X + s.X and m.Y >= p.Y and m.Y <= p.Y + s.Y
            end)
            tween(obj, {BackgroundTransparency = inside and 0.35 or normalTransparency}, 0.18)
        end)
    end
end
local function styleObject(obj)
    if not obj or not obj.Parent then return end
    if obj:IsA("Frame") then
        ensureCorner(obj, 10)
    elseif obj:IsA("TextLabel") and obj.Parent and obj.Parent:IsA("Frame") then
        local isRowLabel = false
        if pages then
            for _, page in pairs(pages) do
                if obj.Parent.Parent == page then
                    isRowLabel = true
                    break
                end
            end
        end
        if isRowLabel then
            obj.Font = Enum.Font.GothamMedium
            obj.TextSize = 12
        end
    elseif obj:IsA("TextButton") or obj:IsA("ImageButton") then
        ensureCorner(obj, 10)
        ensureButtonStroke(obj)
        if obj:IsA("TextButton") then
            obj.Font = Enum.Font.GothamBold
            obj.TextSize = 11
        end
        if obj.Parent ~= Tabs then
            bindHover(obj, 0.5)
        end
    end
    if pages then
        for _, page in pairs(pages) do
            if obj.Parent == page and obj:IsA("Frame") then
                local rowStroke = obj:FindFirstChildOfClass("UIStroke")
                if not rowStroke then
                    rowStroke = Instance.new("UIStroke")
                    rowStroke.Parent = obj
                end
                rowStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
                rowStroke.Thickness = 1
                rowStroke.Transparency = 0.45
                rowStroke.Color = COLORS.stroke
                if obj.BackgroundTransparency < 0.99 then
                    bindHover(obj, 0.5)
                end
            end
        end
    end
    if obj:IsA("TextButton") and obj.Parent == Tabs then
        local on = obj.Name == activeTab
        obj.Font = _G.AdaptTechFont
        obj.TextSize = 11
        obj.BackgroundColor3 = COLORS.accent
        obj.BackgroundTransparency = on and 0.1 or 1
        local s = obj:FindFirstChildOfClass("UIStroke")
        if s then
            s.Color = on and COLORS.accent or COLORS.stroke
            s.Thickness = 1
            s.Transparency = 0.45
        end
        obj.TextColor3 = on and COLORS.white or COLORS.textDim
    end
end
for _, obj in ipairs(Main:GetDescendants()) do
    styleObject(obj)
end
styleObject(Main)
Main.DescendantAdded:Connect(function(obj)
    task.defer(function()
        if obj and obj.Parent then
            styleObject(obj)
        end
    end)
end)
end
