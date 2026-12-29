-- ZEZ Blox Fruits Script (Instant Boot + Hamo PlayerESP Unlimited Range + No Fruit FastAttack + Sliders + Per-Slider Restart + Ultra-Lite + Tiny Icon + Walk on Water ON + YAS/NO Unload)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")

local player = Players.LocalPlayer
local camera = Workspace.CurrentCamera

local vim = nil
pcall(function() vim = game:GetService("VirtualInputManager") end)

local MAX_BOAT_SPEED, ICON_SIZE = 600, 44
local scriptUnloaded, connections = false, {}
local function trackConn(c) connections[#connections + 1] = c; return c end

local state = {
fastAttack = false, autoProximity = true, multiTarget = true, autoFace = false,
walkOnWater = true, boatSpeedEnabled = false, boatSpeed = 120, AntiLagUsed = false,
attackDelay = 0.06, attackRange = 75, maxTargets = 12, activeTab = "PVP",
silentAim = true, camAimbot = false, pvpTeamCheck = false, espPlayers = false,
pvpMaxDist = 250, pvpSmoothness = 0.25, pvpTargetPart = "Head"
}

local lastAttack, lastPvpScan, lastBoatScan, lastEspScan = 0, 0, 0, 0
local targetIndex, currentPvpTarget, cachedBoatSeat = 0, nil, nil

local FRUIT_KEYWORDS = {
"bomb", "spike", "chop", "spring", "kil", "spin", "bird", "smoke", "flame",
"ice", "sand", "dark", "diamond", "light", "rubber", "barrier", "magma",
"quake", "buddha", "love", "spider", "sound", "phoenix", "portal", "rumble",
"pain", "blizzard", "gravity", "mammoth", "trex", "dough", "shadow", "venom",
"control", "gas", "spirit", "leopard", "kitsune", "yeti", "dragon"
}

local function isFruitTool(tool)
if not tool or not tool:IsA("Tool") then return false end
if tool:GetAttribute("FruitName") ~= nil or tool:GetAttribute("IsFruit") == true then
return true
end
local lower = string.lower(tool.Name)
if string.find(lower, "fruit", 1, true) then
return true
end
for _, fname in ipairs(FRUIT_KEYWORDS) do
if string.find(lower, fname, 1, true)
and not string.find(lower, "talon", 1, true)
and not string.find(lower, "storm", 1, true) then
return true
end
end
return false
end

local function getGuiParent()
if type(gethui) == "function" then
local ok, h = pcall(gethui)
if ok and h then return h end
end
return player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui", 5)
end

local parentGui = getGuiParent()

pcall(function()
for _, n in ipairs({ "ZezFastAttackGui", "KingFastAttackGui" }) do
if parentGui then
local g = parentGui:FindFirstChild(n)
if g then g:Destroy() end
end
local pg = player:FindFirstChildOfClass("PlayerGui")
if pg then
local g = pg:FindFirstChild(n)
if g then g:Destroy() end
end
end
local plat = Workspace:FindFirstChild("KingWaterPlatform")
if plat then plat:Destroy() end
end)

local screenGui = Instance.new("ScreenGui")
screenGui.Name, screenGui.ResetOnSpawn, screenGui.IgnoreGuiInset, screenGui.DisplayOrder = "ZezFastAttackGui", false, true, 999999
screenGui.Parent = parentGui

local function round(i, r) local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r); c.Parent = i end
local function stroke(i, col, th, tr)
local s = Instance.new("UIStroke"); s.Color, s.Thickness, s.Transparency = col, th, tr or 0
s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; s.Parent = i
end
local function bindClick(btn, fn)
local busy = false
local function fire()
if scriptUnloaded or busy then return end
busy = true; pcall(fn); task.defer(function() busy = false end)
end
btn.MouseButton1Click:Connect(fire)
end

-- أيقونة ZEZ
local zezButton = Instance.new("TextButton")
zezButton.Size, zezButton.Position = UDim2.fromOffset(ICON_SIZE, ICON_SIZE), UDim2.fromOffset(16, 140)
zezButton.BackgroundColor3, zezButton.TextColor3 = Color3.fromRGB(28, 6, 10), Color3.fromRGB(255, 32, 48)
zezButton.Font, zezButton.TextSize, zezButton.Text, zezButton.BorderSizePixel = Enum.Font.SourceSansBold, 14, "ZEZ", 0
zezButton.Parent = screenGui; round(zezButton, 7); stroke(zezButton, Color3.fromRGB(255, 32, 48), 1.6, 0.05)

-- القائمة الرئيسية
local mainFrame = Instance.new("Frame")
mainFrame.Size, mainFrame.Position = UDim2.fromOffset(320, 384), UDim2.fromOffset(72, 140)
mainFrame.BackgroundColor3, mainFrame.BorderSizePixel, mainFrame.Active = Color3.fromRGB(12, 12, 12), 0, true
mainFrame.Parent = screenGui; round(mainFrame, 10); stroke(mainFrame, Color3.fromRGB(90, 20, 28), 1.2)

local function positionMainNearIcon()
local vp = (camera and camera.ViewportSize) or Vector2.new(1280, 720)
local p, s = zezButton.AbsolutePosition, zezButton.AbsoluteSize
local x = p.X + s.X + 10
if x + 320 > vp.X - 8 then x = math.max(8, p.X - 330) end
mainFrame.Position = UDim2.fromOffset(x, math.clamp(p.Y, 8, math.max(8, vp.Y - 392)))
end
task.defer(positionMainNearIcon)

-- زر X + تأكيد YAS / NO
local unloadBtn = Instance.new("TextButton")
unloadBtn.Size, unloadBtn.Position = UDim2.fromOffset(28, 28), UDim2.new(1, -36, 0, 8)
unloadBtn.BackgroundColor3, unloadBtn.TextColor3 = Color3.fromRGB(90, 16, 24), Color3.fromRGB(255, 130, 140)
unloadBtn.Font, unloadBtn.TextSize, unloadBtn.Text, unloadBtn.BorderSizePixel = Enum.Font.SourceSansBold, 18, "X", 0
unloadBtn.Parent = mainFrame; round(unloadBtn, 7)

local confirmFrame = Instance.new("Frame")
confirmFrame.Size, confirmFrame.AnchorPoint, confirmFrame.Position = UDim2.fromOffset(236, 132), Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
confirmFrame.BackgroundColor3, confirmFrame.BorderSizePixel, confirmFrame.Active, confirmFrame.Visible = Color3.fromRGB(22, 12, 14), 0, true, false
confirmFrame.Parent = mainFrame; round(confirmFrame, 10); stroke(confirmFrame, Color3.fromRGB(200, 40, 60), 1.5)

local confirmTitle = Instance.new("TextLabel")
confirmTitle.Size, confirmTitle.Position, confirmTitle.BackgroundTransparency = UDim2.new(1, -16, 0, 48), UDim2.fromOffset(8, 10), 1
confirmTitle.Text, confirmTitle.TextColor3, confirmTitle.TextWrapped = "Remove script & disable all?", Color3.fromRGB(245, 245, 245), true
confirmTitle.Font, confirmTitle.TextSize = Enum.Font.SourceSansBold, 16; confirmTitle.Parent = confirmFrame

local function makeConfirmBtn(txt, xScale, col, txtCol, fn)
local b = Instance.new("TextButton")
b.Size, b.Position = UDim2.new(0.42, 0, 0, 38), UDim2.new(xScale, 0, 1, -50)
b.BackgroundColor3, b.TextColor3, b.Text, b.BorderSizePixel = col, txtCol, txt, 0
b.Font, b.TextSize = Enum.Font.SourceSansBold, 16; b.Parent = confirmFrame; round(b, 8); bindClick(b, fn)
end

-- التبويبات والصفحات
local tabs, pages = {}, {}
local tabNames = { "THE SEA", "FAST ATTACK", "PVP", "Quality" }
for idx, name in ipairs(tabNames) do
local b = Instance.new("TextButton")
b.Size, b.Position = UDim2.new(0.25, -6, 0, 30), UDim2.new((idx - 1) * 0.25, 6, 0, 42)
b.Font, b.TextSize, b.Text, b.BorderSizePixel = Enum.Font.SourceSansBold, 12, name, 0
b.Parent = mainFrame; round(b, 7); tabs[name] = b
local p = Instance.new("Frame")
p.Size, p.Position, p.BackgroundTransparency = UDim2.new(1, -24, 1, -84), UDim2.fromOffset(12, 78), 1
p.Parent = mainFrame; pages[name] = p
end

local function styleToggle(btn, active, txt)
btn.Text = txt .. (active and ": ON" or ": OFF")
btn.TextColor3 = active and Color3.fromRGB(90, 255, 140) or Color3.fromRGB(255, 90, 90)
btn.BackgroundColor3 = active and Color3.fromRGB(20, 42, 28) or Color3.fromRGB(28, 28, 28)
end
local function makeToggle(parent, baseTxt, y, h, size, active, onClick)
local b = Instance.new("TextButton")
b.Size, b.Position, b.Font, b.TextSize, b.BorderSizePixel = UDim2.new(1, 0, 0, h), UDim2.fromOffset(0, y), Enum.Font.SourceSansBold, size, 0
b.Parent = parent; round(b, 8); styleToggle(b, active, baseTxt); bindClick(b, function() onClick(b) end); return b
end

-- دالة موحدة لإنشاء شريط سحب مع زر Restart بجانبه
local function makeSlider(parent, y, h, minVal, maxVal, step, initialVal, formatFn, onChange)
local resetWidth = 58
local card = Instance.new("Frame")
card.Size, card.Position, card.BackgroundColor3, card.BorderSizePixel =
UDim2.new(1, -(resetWidth + 6), 0, h), UDim2.fromOffset(0, y), Color3.fromRGB(20, 20, 20), 0
card.Parent = parent; round(card, 8); stroke(card, Color3.fromRGB(55, 55, 55), 1)

local restartBtn = Instance.new("TextButton")
restartBtn.Size, restartBtn.Position, restartBtn.BackgroundColor3, restartBtn.TextColor3, restartBtn.BorderSizePixel =
UDim2.fromOffset(resetWidth, h), UDim2.new(1, -resetWidth, 0, y), Color3.fromRGB(38, 18, 22), Color3.fromRGB(255, 165, 175), 0
restartBtn.Font, restartBtn.TextSize, restartBtn.Text = Enum.Font.SourceSansBold, 12, "Restart"
restartBtn.Parent = parent; round(restartBtn, 8); stroke(restartBtn, Color3.fromRGB(120, 35, 45), 1)

local lbl = Instance.new("TextLabel")
lbl.Size, lbl.Position, lbl.BackgroundTransparency = UDim2.new(1, -16, 0, 20), UDim2.fromOffset(8, 4), 1
lbl.Text, lbl.TextColor3, lbl.Font, lbl.TextSize, lbl.TextXAlignment =
formatFn(initialVal), Color3.fromRGB(245, 245, 245), Enum.Font.SourceSansBold, 14, Enum.TextXAlignment.Left
lbl.Parent = card

local hitbox = Instance.new("TextButton")
hitbox.Size, hitbox.Position, hitbox.BackgroundTransparency, hitbox.Text, hitbox.AutoButtonColor =
UDim2.new(1, -16, 0, h - 26), UDim2.fromOffset(8, 24), 1, "", false
hitbox.Parent = card

local bg = Instance.new("Frame")
bg.Size, bg.Position, bg.BackgroundColor3, bg.BorderSizePixel =
UDim2.new(1, 0, 0, 12), UDim2.new(0, 0, 0.5, -6), Color3.fromRGB(38, 38, 38), 0
bg.Parent = hitbox; round(bg, 6)

local initRatio = math.clamp((initialVal - minVal) / (maxVal - minVal), 0, 1)

local fill = Instance.new("Frame")
fill.Size, fill.BackgroundColor3, fill.BorderSizePixel = UDim2.new(initRatio, 0, 1, 0), Color3.fromRGB(255, 36, 54), 0
fill.Parent = bg; round(fill, 6)

local knob = Instance.new("Frame")
knob.Size, knob.AnchorPoint, knob.Position = UDim2.fromOffset(18, 20), Vector2.new(0.5, 0.5), UDim2.new(initRatio, 0, 0.5, 0)
knob.BackgroundColor3, knob.BorderSizePixel = Color3.new(1, 1, 1), 0; knob.Parent = bg; round(knob, 5)

local function setValue(val)
local snapped = math.floor((val - minVal) / step + 0.5) * step + minVal
snapped = math.clamp(tonumber(string.format("%.4f", snapped)), minVal, maxVal)
local fr = (snapped - minVal) / (maxVal - minVal)
fill.Size = UDim2.new(fr, 0, 1, 0)
knob.Position = UDim2.new(fr, 0, 0.5, 0)
lbl.Text = formatFn(snapped)
onChange(snapped)
end

bindClick(restartBtn, function()
setValue(initialVal)
end)

local sliding = false
local function setFromX(posX)
if bg.AbsoluteSize.X <= 0 then return end
local r = math.clamp((posX - bg.AbsolutePosition.X) / bg.AbsoluteSize.X, 0, 1)
setValue(minVal + r * (maxVal - minVal))
end

hitbox.InputBegan:Connect(function(i)
if not scriptUnloaded and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then
sliding = true
setFromX(i.Position.X)
end
end)
trackConn(UserInputService.InputChanged:Connect(function(i)
if not scriptUnloaded and sliding and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
setFromX(i.Position.X)
end
end))
trackConn(UserInputService.InputEnded:Connect(function(i)
if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
sliding = false
end
end))

return lbl, setValue
end

local function refreshTabs()
local show = not confirmFrame.Visible
for name, p in pairs(pages) do
local active = (state.activeTab == name)
p.Visible, tabs[name].BackgroundColor3, tabs[name].TextColor3 = show and active,
active and Color3.fromRGB(68, 16, 24) or Color3.fromRGB(20, 20, 20),
active and Color3.fromRGB(255, 90, 105) or Color3.fromRGB(150, 150, 150)
end
end
refreshTabs()
for name, t in pairs(tabs) do bindClick(t, function() state.activeTab = name; refreshTabs() end) end

-- THE SEA
local seaPage = pages["THE SEA"]
makeSlider(seaPage, 4, 74, 0, MAX_BOAT_SPEED, 1, state.boatSpeed,
function(v) return string.format("Boat Speed: %d / %d", v, MAX_BOAT_SPEED) end,
function(v) state.boatSpeed = v end
)
makeToggle(seaPage, "Walk on Water", 92, 44, 15, state.walkOnWater, function(b) state.walkOnWater = not state.walkOnWater; styleToggle(b, state.walkOnWater, "Walk on Water") end)
makeToggle(seaPage, "Boat Speed", 148, 44, 15, state.boatSpeedEnabled, function(b) state.boatSpeedEnabled = not state.boatSpeedEnabled; styleToggle(b, state.boatSpeedEnabled, "Boat Speed") end)

-- FAST ATTACK
local attackPage = pages["FAST ATTACK"]
makeToggle(attackPage, "Fast Attack", 0, 36, 15, state.fastAttack, function(b) state.fastAttack = not state.fastAttack; styleToggle(b, state.fastAttack, "Fast Attack") end)
makeToggle(attackPage, "Multi-Target All", 42, 30, 14, state.multiTarget, function(b) state.multiTarget = not state.multiTarget; styleToggle(b, state.multiTarget, "Multi-Target All") end)
makeToggle(attackPage, "Auto on Proximity", 78, 30, 14, state.autoProximity, function(b) state.autoProximity = not state.autoProximity; styleToggle(b, state.autoProximity, "Auto on Proximity") end)
makeToggle(attackPage, "Auto-Face NPC", 114, 30, 14, state.autoFace, function(b) state.autoFace = not state.autoFace; styleToggle(b, state.autoFace, "Auto-Face NPC") end)

makeSlider(attackPage, 152, 62, 0.02, 0.50, 0.01, state.attackDelay,
function(v) return string.format("Attack Delay: %.2fs / 0.50s", v) end,
function(v) state.attackDelay = v end
)
makeSlider(attackPage, 222, 62, 10, 300, 5, state.attackRange,
function(v) return string.format("Attack Range: %d / 300", v) end,
function(v) state.attackRange = v end
)

-- ESP Players (HamoPlayerESP - Unlimited Range)
local function getBodyAimPart(character)
if not character then return nil end
return character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso") or character:FindFirstChild("HumanoidRootPart") or character:FindFirstChild("Head")
end
local function getTeamColor(plr)
local t = plr.Team and string.lower(plr.Team.Name) or ""
return string.find(t, "marine", 1, true) and Color3.fromRGB(56, 218, 255) or Color3.fromRGB(255, 42, 85)
end
local function clearEsp()
for _, plr in ipairs(Players:GetPlayers()) do
local body = plr.Character and getBodyAimPart(plr.Character)
local ex = body and body:FindFirstChild("HamoPlayerESP")
if ex then pcall(function() ex:Destroy() end) end
end
end
local function updateEsp(myRoot)
if scriptUnloaded or not state.espPlayers then clearEsp(); return end
for _, plr in ipairs(Players:GetPlayers()) do
if plr ~= player and plr.Character then
local body = getBodyAimPart(plr.Character)
local hum = plr.Character:FindFirstChildOfClass("Humanoid")
local sameTeam = state.pvpTeamCheck and plr.Team == player.Team
if body and hum and hum.Health > 0 and not sameTeam then
local bill = body:FindFirstChild("HamoPlayerESP")
if not bill then
bill = Instance.new("BillboardGui")
bill.Name, bill.Adornee, bill.Size, bill.StudsOffset, bill.AlwaysOnTop, bill.MaxDistance =
"HamoPlayerESP", body, UDim2.new(0, 220, 0, 40), Vector3.new(0, 2.7, 0), true, math.huge
bill.Parent = body
local lbl = Instance.new("TextLabel")
lbl.Name, lbl.Size, lbl.BackgroundTransparency, lbl.TextStrokeTransparency, lbl.Font, lbl.TextSize =
"Label", UDim2.new(1, 0, 1, 0), 1, 0.2, Enum.Font.Code, 13
lbl.Parent = bill
else
bill.MaxDistance = math.huge
end
local lbl = bill:FindFirstChild("Label")
if lbl then
lbl.TextColor3 = getTeamColor(plr)
if myRoot then
local dist = math.floor((myRoot.Position - body.Position).Magnitude)
lbl.Text = string.format(">[ %s | %dm ]", plr.Name, dist)
else
lbl.Text = string.format(">[ %s ]", plr.Name)
end
end
elseif body and body:FindFirstChild("HamoPlayerESP") then
pcall(function() body.HamoPlayerESP:Destroy() end)
end
end
end
end
trackConn(Players.PlayerRemoving:Connect(function(plr)
local body = plr.Character and getBodyAimPart(plr.Character)
if body and body:FindFirstChild("HamoPlayerESP") then pcall(function() body.HamoPlayerESP:Destroy() end) end
end))

-- PVP
local pvpPage = pages["PVP"]
makeToggle(pvpPage, "Silent (360)", 0, 30, 14, state.silentAim, function(b) state.silentAim = not state.silentAim; styleToggle(b, state.silentAim, "Silent (360)") end)
makeToggle(pvpPage, "Cam Lock", 34, 28, 13, state.camAimbot, function(b) state.camAimbot = not state.camAimbot; styleToggle(b, state.camAimbot, "Cam Lock") end)
makeToggle(pvpPage, "ESP Players", 66, 28, 13, state.espPlayers, function(b)
state.espPlayers = not state.espPlayers; styleToggle(b, state.espPlayers, "ESP Players")
if not state.espPlayers then clearEsp() else pcall(updateEsp, player.Character and player.Character:FindFirstChild("HumanoidRootPart")) end
end)
makeToggle(pvpPage, "Team Check", 98, 28, 13, state.pvpTeamCheck, function(b) state.pvpTeamCheck = not state.pvpTeamCheck; styleToggle(b, state.pvpTeamCheck, "Team Check") end)

local pvpPartBtn = makeToggle(pvpPage, "Target: Head", 130, 28, 13, false, function(b)
state.pvpTargetPart = (state.pvpTargetPart == "Head") and "HumanoidRootPart" or "Head"
b.Text = "Target: " .. (state.pvpTargetPart == "Head" and "Head" or "Body")
end)
pvpPartBtn.TextColor3, pvpPartBtn.BackgroundColor3 = Color3.fromRGB(160, 220, 255), Color3.fromRGB(24, 34, 48)

makeSlider(pvpPage, 164, 58, 50, 1000, 10, state.pvpMaxDist,
function(v) return string.format("Max Dist: %d / 1000", v) end,
function(v) state.pvpMaxDist = v end
)
makeSlider(pvpPage, 228, 58, 0.05, 1.00, 0.05, state.pvpSmoothness,
function(v) return string.format("Smooth: %.2f / 1.00", v) end,
function(v) state.pvpSmoothness = v end
)

-- Quality
local qualityPage = pages["Quality"]
makeToggle(qualityPage, "Anti-Lag", 8, 44, 15, false, function(b)
if state.AntiLagUsed then return end
state.AntiLagUsed = true; Lighting.GlobalShadows, Lighting.FogEnd = false, 9e9
task.spawn(function()
local desc = Workspace:GetDescendants()
for i = 1, #desc do
local v = desc[i]
if v:IsA("BasePart") then v.Material, v.Reflectance = Enum.Material.SmoothPlastic, 0
elseif v:IsA("Decal") or v:IsA("Texture") then v.Transparency = 1
elseif v:IsA("ParticleEmitter") or v:IsA("Trail") then v.Enabled = false end
if i % 1200 == 0 then task.wait() end
end
end)
styleToggle(b, true, "Anti-Lag")
end)

local qInfo = Instance.new("TextLabel")
qInfo.Size, qInfo.Position, qInfo.BackgroundColor3, qInfo.BorderSizePixel = UDim2.new(1, 0, 0, 66), UDim2.fromOffset(0, 62), Color3.fromRGB(20, 20, 20), 0
qInfo.Text, qInfo.TextWrapped, qInfo.TextColor3, qInfo.Font, qInfo.TextSize = "Instant-Boot Ultra-Lite Anti-Lag.", true, Color3.fromRGB(185, 185, 185), Enum.Font.SourceSans, 14
qInfo.Parent = qualityPage; round(qInfo, 8)

-- سحب الأيقونة وتبديل القائمة
local dragging, moved, dragStart, startPos, lastToggle = false, false, Vector2.zero, zezButton.Position, 0
zezButton.InputBegan:Connect(function(i)
if not scriptUnloaded and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then
dragging, moved, dragStart, startPos = true, false, Vector2.new(i.Position.X, i.Position.Y), zezButton.Position
end
end)
trackConn(UserInputService.InputChanged:Connect(function(i)
if scriptUnloaded or not dragging then return end
if i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch then
local d = Vector2.new(i.Position.X, i.Position.Y) - dragStart
if d.Magnitude > 10 then moved = true end
local vp = (camera and camera.ViewportSize) or Vector2.new(1280, 720)
zezButton.Position = UDim2.fromOffset(math.clamp(startPos.X.Offset + d.X, 8, math.max(8, vp.X - ICON_SIZE - 8)), math.clamp(startPos.Y.Offset + d.Y, 8, math.max(8, vp.Y - ICON_SIZE - 8)))
positionMainNearIcon()
end
end))
trackConn(UserInputService.InputEnded:Connect(function(i)
if dragging and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then
local wasTap = not moved; dragging = false
if wasTap and os.clock() - lastToggle > 0.18 then
lastToggle = os.clock(); mainFrame.Visible = not mainFrame.Visible
if mainFrame.Visible then confirmFrame.Visible = false; refreshTabs(); positionMainNearIcon() end
end
end
end))

-- منصة الماء
local waterPlatform = Instance.new("Part")
waterPlatform.Name, waterPlatform.Size, waterPlatform.Anchored, waterPlatform.CanCollide, waterPlatform.Transparency = "KingWaterPlatform", Vector3.new(28, 1, 28), true, false, 1
waterPlatform.Parent = Workspace

local function getClosestPvpTarget(myRoot)
local best, bestDist = nil, state.pvpMaxDist
for _, plr in ipairs(Players:GetPlayers()) do
local char = plr ~= player and plr.Character
if char and (not state.pvpTeamCheck or plr.Team ~= player.Team) then
local hum = char:FindFirstChildOfClass("Humanoid")
local part = char:FindFirstChild(state.pvpTargetPart) or char:FindFirstChild("HumanoidRootPart")
if hum and hum.Health > 0 and part then
local d = (myRoot.Position - part.Position).Magnitude
if d < bestDist then bestDist, best = d, part end
end
end
end
return best
end

task.defer(function()
if scriptUnloaded then return end

trackConn(RunService.RenderStepped:Connect(function(dt)
if scriptUnloaded then return end
camera = Workspace.CurrentCamera
local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
local now = os.clock()
if root and now - lastPvpScan >= 0.25 then lastPvpScan = now; currentPvpTarget = getClosestPvpTarget(root) end
if state.espPlayers and now - lastEspScan >= 0.45 then lastEspScan = now; pcall(updateEsp, root) end
if state.camAimbot and camera and currentPvpTarget and currentPvpTarget.Parent then
camera.CFrame = camera.CFrame:Lerp(CFrame.new(camera.CFrame.Position, currentPvpTarget.Position), math.clamp(state.pvpSmoothness * dt * 60, 0, 1))
end
end))

if hookmetamethod and getnamecallmethod then
local oldNamecall
oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
local method = getnamecallmethod()
if not scriptUnloaded and state.silentAim and currentPvpTarget and currentPvpTarget.Parent and (method == "FireServer" or method == "InvokeServer") then
local n = self.Name
if not (string.find(n, "Analytics", 1, true) or string.find(n, "Ping", 1, true) or string.find(n, "Telemetry", 1, true) or n == "Location") then
local args, cam, mod, tPos = { ... }, Workspace.CurrentCamera, false, currentPvpTarget.Position
for i = 1, #args do
local v, t = args[i], typeof(args[i])
if t == "CFrame" then args[i], mod = CFrame.new(v.Position, tPos), true
elseif t == "Vector3" then
if cam and v.Magnitude > 0.5 and v.Magnitude < 1.5 then args[i], mod = (tPos - cam.CFrame.Position).Unit, true
elseif v.Magnitude > 5 then args[i], mod = tPos, true end
end
end
if mod then return oldNamecall(self, table.unpack(args)) end
end
end
return oldNamecall(self, ...)
end)
end

local attackPartsCache = {}
trackConn(RunService.Heartbeat:Connect(function()
if scriptUnloaded then return end
local char = player.Character
local root = char and char:FindFirstChild("HumanoidRootPart")
local hum = char and char:FindFirstChildOfClass("Humanoid")
if not char or not root or not hum or hum.Health <= 0 then return end

if state.walkOnWater then
local waterPart = Workspace:FindFirstChild("Map") and Workspace.Map:FindFirstChild("Water")
local waterY = (waterPart and waterPart:IsA("BasePart")) and (waterPart.Position.Y + waterPart.Size.Y * 0.5) or 0
waterPlatform.CanCollide = root.Position.Y <= waterY + 6
if waterPlatform.CanCollide then waterPlatform.Position = Vector3.new(root.Position.X, waterY - 0.5, root.Position.Z) end
else
waterPlatform.CanCollide = false
end

if state.boatSpeedEnabled then
local seat = hum.SeatPart
if not seat or not seat.Parent then
local now = os.clock()
if now - lastBoatScan >= 1.0 then
lastBoatScan, cachedBoatSeat = now, nil
local boats = Workspace:FindFirstChild("Boats")
if boats then
for _, m in ipairs(boats:GetChildren()) do
local s = m:FindFirstChildWhichIsA("VehicleSeat", true) or m:FindFirstChildWhichIsA("Seat", true)
local p = m.PrimaryPart or s
if s and p and (p.Position - root.Position).Magnitude <= 30 then cachedBoatSeat = s; break end
end
end
end
seat = cachedBoatSeat
end
if seat and seat:IsA("VehicleSeat") then
local cap = math.clamp(state.boatSpeed, 0, MAX_BOAT_SPEED)
seat.MaxSpeed = cap
local thr = (seat.ThrottleFloat ~= 0 and seat.ThrottleFloat) or seat.Throttle
if math.abs(thr) > 0.05 then
local look = seat.CFrame.LookVector
local dir = Vector3.new(look.X, 0, look.Z)
if dir.Magnitude > 0.001 then
dir = dir.Unit * thr
seat.AssemblyLinearVelocity = Vector3.new(dir.X * cap, seat.AssemblyLinearVelocity.Y, dir.Z * cap)
end
end
end
end

local tool = char:FindFirstChildOfClass("Tool")
if not tool or isFruitTool(tool) or not (state.fastAttack or state.autoProximity) then return end
local now = os.clock()
if now - lastAttack < state.attackDelay then return end

local enemies = Workspace:FindFirstChild("Enemies")
if not enemies then return end
local targets = {}
for _, m in ipairs(enemies:GetChildren()) do
local eHum, hrp = m:FindFirstChildOfClass("Humanoid"), m:FindFirstChild("HumanoidRootPart")
if eHum and hrp and eHum.Health > 0 then
local d = (hrp.Position - root.Position).Magnitude
if d <= state.attackRange then targets[#targets + 1] = { m, hrp, d } end
end
end
if #targets == 0 then return end
lastAttack = now
table.sort(targets, function(a, b) return a[3] < b[3] end)
targetIndex = (targetIndex % math.min(#targets, state.maxTargets)) + 1
local focus = state.multiTarget and targets[targetIndex] or targets[1]
if state.autoFace and focus then root.CFrame = CFrame.lookAt(root.Position, Vector3.new(focus[2].Position.X, root.Position.Y, focus[2].Position.Z)) end

local net = ReplicatedStorage:FindFirstChild("Modules"); net = net and net:FindFirstChild("Net")
if net then
local regAtk, regHit = net:FindFirstChild("RE/RegisterAttack"), net:FindFirstChild("RE/RegisterHit")
if regAtk then pcall(function() regAtk:FireServer(0) end) end
if regHit then
table.clear(attackPartsCache)
local limit = math.min(#targets, state.maxTargets)
for i = 1, limit do attackPartsCache[i] = { targets[i][1], targets[i][2] } end
if state.multiTarget then
for i = 1, limit do pcall(function() regHit:FireServer(targets[i][2], attackPartsCache) end) end
else
pcall(function() regHit:FireServer(focus[2], { { focus[1], focus[2] } }) end)
end
end
end

if not UserInputService.TouchEnabled then
if type(mouse1click) == "function" then pcall(mouse1click) end
if vim then
pcall(function()
local vp = (camera and camera.ViewportSize) or Vector2.new(800, 600)
vim:SendMouseButtonEvent(vp.X * 0.5, vp.Y * 0.5, 0, true, game, 1)
vim:SendMouseButtonEvent(vp.X * 0.5, vp.Y * 0.5, 0, false, game, 1)
end)
end
end
pcall(function() tool:Activate() end)
end))
end)

local function unloadScript()
if scriptUnloaded then return end
scriptUnloaded = true
for k in pairs(state) do if type(state[k]) == "boolean" then state[k] = false end end
dragging, currentPvpTarget = false, nil
clearEsp()
for _, c in ipairs(connections) do pcall(function() c:Disconnect() end) end
table.clear(connections)
pcall(function() waterPlatform:Destroy() end)
pcall(function() screenGui:Destroy() end)
end

makeConfirmBtn("YAS", 0.06, Color3.fromRGB(155, 24, 38), Color3.new(1, 1, 1), unloadScript)
makeConfirmBtn("NO", 0.52, Color3.fromRGB(36, 36, 36), Color3.fromRGB(225, 225, 225), function() confirmFrame.Visible = false; refreshTabs() end)
bindClick(unloadBtn, function() confirmFrame.Visible = true; refreshTabs() end)
