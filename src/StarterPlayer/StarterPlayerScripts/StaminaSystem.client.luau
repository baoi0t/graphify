--[[
    Vòng thể lực kiểu Genshin: vòng cung ĐỒNG TÂM với crosshair (giữa màn hình)
    - ẨN khi đầy; chỉ hiện khi đang tiêu hao / hồi thể lực, rồi mờ dần khi đầy
    - KHÔNG điều khiển WalkSpeed (Crouching sở hữu WalkSpeed); chỉ:
        1. theo dõi thể lực (chạy tốn, nghỉ hồi sau RegenDelay)
        2. hiển thị vòng cung
        3. đặt HRP attribute "CanSprint" / "ForceStopSprint"
    Thể lực <X>Config.Stamina {Drain, Regen} -> attr StaminaDrain/StaminaRegen; DrainScale làm thanh "lâu hơn"
--]]

local Players      = game:GetService("Players")
local RunService   = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local player    = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local existing = playerGui:FindFirstChild("PixelStaminaGui")
if existing then existing:Destroy() end

local CONFIG = {
	MaxStamina       = 100,
	DrainRate        = 22,
	RegenRate        = 14,
	RegenDelay       = 1.0,
	MinStaminaSprint = 15,
	DrainScale       = 0.6, -- <1 = chạy được lâu hơn (0.6 ≈ +67% thời gian)

	SprintSpeedThreshold = 20,

	-- Vòng cung quanh crosshair
	Segments  = 28,
	ArcStart  = 45,   -- độ, 0 = 12 giờ, quay thuận kim đồng hồ (45 → 135 = cung 1/4 bên PHẢI crosshair)
	ArcSpan   = 90,   -- độ rộng cung (90 = 1/4 đường tròn)
	Radius    = 64,   -- px, ngoài tick crosshair (spread tối đa ~28)
	SegLength = 7,
	SegThick  = 3,
	HideDelay = 0.7,  -- giây sau khi đầy mới mờ đi

	ColorFull      = Color3.fromRGB(150, 235, 190),
	ColorMid       = Color3.fromRGB(235, 225, 110),
	ColorLow       = Color3.fromRGB(240, 130, 70),
	ColorExhausted = Color3.fromRGB(230, 70, 70),
}

local stamina    = CONFIG.MaxStamina
local shownPct   = 1
local exhausted  = false
local regenTimer = 0

------------------------------------------------------------
-- UI: CanvasGroup giữa màn hình, 72 mảnh nhỏ xếp thành vòng
------------------------------------------------------------
local screenGui = Instance.new("ScreenGui")
screenGui.Name           = "PixelStaminaGui"
screenGui.ResetOnSpawn   = false
screenGui.IgnoreGuiInset = true
screenGui.Parent         = playerGui

local size = (CONFIG.Radius + CONFIG.SegLength) * 2 + 8
local ring = Instance.new("CanvasGroup")
ring.Name                   = "StaminaRing"
ring.Size                   = UDim2.fromOffset(size, size)
ring.Position               = UDim2.fromScale(0.5, 0.5)
ring.AnchorPoint            = Vector2.new(0.5, 0.5)
ring.BackgroundTransparency = 1
ring.GroupTransparency      = 1 -- ẩn mặc định
ring.Parent                 = screenGui

local segs = {}
for i = 1, CONFIG.Segments do
	local a = math.rad(CONFIG.ArcStart + (i - 1) / (CONFIG.Segments - 1) * CONFIG.ArcSpan)
	local f = Instance.new("Frame")
	f.Name                   = "Seg" .. i
	f.Size                   = UDim2.fromOffset(CONFIG.SegThick, CONFIG.SegLength)
	f.AnchorPoint            = Vector2.new(0.5, 0.5)
	f.Position               = UDim2.new(0.5, math.sin(a) * CONFIG.Radius, 0.5, -math.cos(a) * CONFIG.Radius)
	f.Rotation               = math.deg(a)
	f.BackgroundColor3       = CONFIG.ColorFull
	f.BorderSizePixel        = 0
	f.Parent                 = ring
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(1, 0)
	c.Parent = f
	segs[i] = f
end

local function pickColor(pct)
	if exhausted then return CONFIG.ColorExhausted end
	if pct > 0.5 then return CONFIG.ColorFull end
	if pct > 0.25 then return CONFIG.ColorMid end
	return CONFIG.ColorLow
end

local function updateUI()
	local pct = math.clamp(stamina / CONFIG.MaxStamina, 0, 1)
	shownPct += (pct - shownPct) * 0.35
	if math.abs(pct - shownPct) < 0.002 then shownPct = pct end
	local filled = shownPct * CONFIG.Segments
	local col = pickColor(pct)
	for i, f in ipairs(segs) do
		f.BackgroundColor3 = col
		if i <= math.floor(filled) then
			f.BackgroundTransparency = 0
		elseif i == math.floor(filled) + 1 then
			f.BackgroundTransparency = 1 - (filled - math.floor(filled)) * 0.9
		else
			f.BackgroundTransparency = 0.82 -- phần đã tiêu hao: mờ như nền vòng
		end
	end
end

-- Hiện / ẩn mượt
local ringVisible = false
local activeTween
local function setRingVisible(v)
	if ringVisible == v then return end
	ringVisible = v
	if activeTween then activeTween:Cancel() end
	activeTween = TweenService:Create(ring, TweenInfo.new(if v then 0.15 else 0.5), { GroupTransparency = if v then 0 else 1 })
	activeTween:Play()
end

------------------------------------------------------------
-- Nhân vật
------------------------------------------------------------
local function getHumanoid()
	local char = player.Character
	return char and char:FindFirstChildOfClass("Humanoid") or nil
end
local function getHRP()
	local char = player.Character
	return char and char:FindFirstChild("HumanoidRootPart") or nil
end

------------------------------------------------------------
-- Vòng lặp chính
------------------------------------------------------------
local hideTimer = 0
RunService.Heartbeat:Connect(function(dt)
	local hum = getHumanoid()
	local hrp = getHRP()
	if not hum or not hrp then return end

	local isSprinting = hum.WalkSpeed >= CONFIG.SprintSpeedThreshold
	local vel = hrp.AssemblyLinearVelocity
	local isMoving = Vector3.new(vel.X, 0, vel.Z).Magnitude > 1.0

	if isSprinting and isMoving then
		local rate = (player.Character and player.Character:GetAttribute("StaminaDrain")) or CONFIG.DrainRate
		stamina = math.max(stamina - rate * CONFIG.DrainScale * dt, 0)
		regenTimer = CONFIG.RegenDelay
		if stamina <= 0 and not exhausted then
			exhausted = true
			hrp:SetAttribute("CanSprint", false)
			hrp:SetAttribute("ForceStopSprint", true)
		end
	else
		if regenTimer > 0 then
			regenTimer = math.max(regenTimer - dt, 0)
		elseif stamina < CONFIG.MaxStamina then
			local rate = (player.Character and player.Character:GetAttribute("StaminaRegen")) or CONFIG.RegenRate
			stamina = math.min(stamina + rate * dt, CONFIG.MaxStamina)
		end
		if exhausted and stamina >= CONFIG.MinStaminaSprint then
			exhausted = false
			hrp:SetAttribute("CanSprint", true)
			hrp:SetAttribute("ForceStopSprint", false)
		end
	end

	-- Ẩn khi đầy (và không đang chạy); hiện ngay khi bắt đầu tiêu hao
	if stamina >= CONFIG.MaxStamina and not (isSprinting and isMoving) and not exhausted then
		hideTimer += dt
		if hideTimer >= CONFIG.HideDelay then
			setRingVisible(false)
		end
	else
		hideTimer = 0
		setRingVisible(true)
	end

	if ringVisible or ring.GroupTransparency < 1 then
		updateUI()
	end
end)

------------------------------------------------------------
-- Hồi sinh
------------------------------------------------------------
local function onCharacterAdded(char)
	stamina, shownPct, exhausted, regenTimer, hideTimer = CONFIG.MaxStamina, 1, false, 0, 0
	local hrp = char:WaitForChild("HumanoidRootPart")
	hrp:SetAttribute("CanSprint", true)
	hrp:SetAttribute("ForceStopSprint", false)
	updateUI()
end

if player.Character then
	task.spawn(onCharacterAdded, player.Character)
end
player.CharacterAdded:Connect(onCharacterAdded)
