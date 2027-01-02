--!strict
-- 클라이언트 진입점: src/client 폴더가 StarterPlayerScripts의 LocalScript "client"가 된다.
-- 화면 표시와 입력만 맡고, 판정은 서버가 한다.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")
local SocialService = game:GetService("SocialService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Config") :: ModuleScript) :: any
local ThrowMath = require(ReplicatedStorage:WaitForChild("ThrowMath") :: ModuleScript) :: any
local Balance = Config.Balance

local player = Players.LocalPlayer
print(string.format("[%s] 클라이언트 시작 · %s · v%s", Config.GameName, player.Name, Config.Version))

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local poopRemote = remotes:WaitForChild("Poop") :: RemoteEvent
local throwRemote = remotes:WaitForChild("Throw") :: RemoteEvent
local buyRemote = remotes:WaitForChild("Buy") :: RemoteEvent
local plungerRemote = remotes:WaitForChild("UsePlunger") :: RemoteEvent
local reviveRemote = remotes:WaitForChild("UseRevive") :: RemoteEvent
local leaveRemote = remotes:WaitForChild("LeaveArena") :: RemoteEvent
local decorateRemote = remotes:WaitForChild("Decorate") :: RemoteEvent
local noticeRemote = remotes:WaitForChild("Notice") :: RemoteEvent

local WHITE = Color3.new(1, 1, 1)
local BROWN = Color3.fromRGB(110, 70, 42)
local CREAM = Color3.fromRGB(255, 246, 224)
local ORANGE = Color3.fromRGB(255, 166, 56)
local PINK = Color3.fromRGB(255, 110, 150)
local NOTICE_COLORS: { [string]: Color3 } = {
	good = Color3.fromRGB(70, 170, 90),
	bad = Color3.fromRGB(214, 82, 72),
	info = Color3.fromRGB(80, 130, 210),
}

local gui = Instance.new("ScreenGui")
gui.Name = "PoopGui"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling -- 상점 창의 글자가 배경 뒤로 숨지 않게 한다
gui.Parent = player:WaitForChild("PlayerGui")

-- 둥근 모서리와 굵은 테두리로 카툰 느낌을 낸다.
local function decorate(target: GuiObject)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 16)
	corner.Parent = target
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = BROWN
	stroke.Thickness = 3
	stroke.Parent = target
end

local function makeLabel(parent: Instance, size: UDim2, position: UDim2, textSize: number, color: Color3): TextLabel
	local label = Instance.new("TextLabel")
	label.Size = size
	label.Position = position
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextColor3 = color
	label.TextSize = textSize
	label.TextWrapped = true
	label.Parent = parent
	return label
end

local function makeButton(parent: Instance, size: UDim2, position: UDim2, textSize: number, color: Color3, onPress: () -> ()): TextButton
	local button = Instance.new("TextButton")
	button.Size = size
	button.Position = position
	button.BackgroundColor3 = color
	button.Font = Enum.Font.FredokaOne
	button.TextColor3 = WHITE
	button.TextSize = textSize
	button.Parent = parent
	decorate(button)
	button.Activated:Connect(onPress)
	return button
end

-- 판 시간 (위쪽 가운데)
local roundLabel = makeLabel(gui, UDim2.fromOffset(230, 38), UDim2.new(0.5, -115, 0, 8), 20, BROWN)
roundLabel.BackgroundTransparency = 0
roundLabel.BackgroundColor3 = CREAM
decorate(roundLabel)

-- 팀 점수 (팀별 집 게이지 합계)
local scoreLabel = makeLabel(gui, UDim2.fromOffset(300, 34), UDim2.new(0.5, -150, 0, 52), 18, BROWN)
scoreLabel.BackgroundTransparency = 0
scoreLabel.BackgroundColor3 = CREAM
decorate(scoreLabel)

-- 알림
local toast = makeLabel(gui, UDim2.new(0.9, 0, 0, 48), UDim2.new(0.5, 0, 0, 94), 18, WHITE)
toast.AnchorPoint = Vector2.new(0.5, 0)
toast.BackgroundTransparency = 0
toast.Visible = false
decorate(toast)
local toastLimit = Instance.new("UISizeConstraint")
toastLimit.MaxSize = Vector2.new(520, 48)
toastLimit.Parent = toast

local toastId = 0
local function showNotice(message: string, style: string)
	toastId += 1
	local currentId = toastId
	toast.Text = message
	toast.BackgroundColor3 = NOTICE_COLORS[style] or NOTICE_COLORS.info
	toast.Visible = true
	task.delay(4, function()
		if toastId == currentId then
			toast.Visible = false
		end
	end)
end
noticeRemote.OnClientEvent:Connect(showNotice)

-- 내 집 상태 (왼쪽 가운데)
local status = Instance.new("Frame")
status.Position = UDim2.new(0, 12, 0.5, -84)
status.Size = UDim2.fromOffset(200, 116)
status.BackgroundColor3 = CREAM
status.Parent = gui
decorate(status)
local gaugeLabel = makeLabel(status, UDim2.new(1, -16, 0, 24), UDim2.fromOffset(8, 6), 17, BROWN)
local track = Instance.new("Frame")
track.Position = UDim2.fromOffset(12, 34)
track.Size = UDim2.new(1, -24, 0, 14)
track.BackgroundColor3 = Color3.fromRGB(222, 204, 176)
track.BorderSizePixel = 0
track.Parent = status
local bar = Instance.new("Frame")
bar.BorderSizePixel = 0
bar.Parent = track
local bellyLabel = makeLabel(status, UDim2.new(1, -16, 0, 26), UDim2.fromOffset(8, 54), 19, BROWN)
local alertLabel = makeLabel(status, UDim2.new(1, -16, 0, 24), UDim2.fromOffset(8, 84), 14, BROWN)

-- 행동 버튼 (아래쪽 가운데)
local function pressPoop()
	poopRemote:FireServer()
end
local function myAmmo(): number
	local team = player.Team
	local isBlue = team ~= nil and string.find(team.Name, Config.Teams[2].name, 1, true) ~= nil
	return (Workspace:GetAttribute(if isBlue then "BlueAmmo" else "RedAmmo") :: number?) or 0
end

-- 던지기: 누르고 있으면 힘이 모이고 놓으면 날아간다. 실제 힘은 서버가 시간을 재서 정하고, 여기서는 게이지만 보여 준다.
local throwInput: InputObject? = nil
local chargeStartedAt: number? = nil
-- 화면이 보는 수평 방향. 똑바로 아래나 위를 보고 있으면 캐릭터가 보는 쪽
local function aimDirection(root: BasePart): Vector3
	local camera = Workspace.CurrentCamera
	for _, look in { if camera then camera.CFrame.LookVector else Vector3.zero, root.CFrame.LookVector } do
		local direction = Vector3.new(look.X, 0, look.Z)
		if direction.Magnitude > 0.01 then
			return direction.Unit
		end
	end
	return Vector3.zAxis
end

local function getRoot(): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

local function pressThrow(input: InputObject)
	if throwInput or Workspace:GetServerTimeNow() < ((player:GetAttribute("ThrowReadyAt") :: number?) or 0) then
		return
	end
	throwInput = input
	throwRemote:FireServer(true)
	if Workspace:GetAttribute("RoundActive") and player:GetAttribute("Alive") and not player:GetAttribute("Frozen") and (player:GetAttribute("Belly") ~= "" or myAmmo() > 0) then
		chargeStartedAt = os.clock()
	end
end
local function releaseThrow()
	if throwInput then
		throwInput = nil
		if chargeStartedAt then
			local root = getRoot()
			throwRemote:FireServer(false, if root then aimDirection(root) else nil)
		end
		chargeStartedAt = nil
	end
end
local function pressPlunger()
	plungerRemote:FireServer()
end
local poopButton = makeButton(gui, UDim2.fromOffset(140, 60), UDim2.new(0.5, -218, 1, -76), 19, ORANGE, pressPoop)
poopButton.Text = "💩 똥 싸기 [F]"
local throwButton = makeButton(gui, UDim2.fromOffset(140, 60), UDim2.new(0.5, -70, 1, -76), 14, PINK, function() end)
throwButton.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		pressThrow(input)
	end
end)

-- 힘 게이지 (던지기 버튼 위)
local powerTrack = Instance.new("Frame")
powerTrack.Position = UDim2.new(0.5, -70, 1, -104)
powerTrack.Size = UDim2.fromOffset(140, 18)
powerTrack.BackgroundColor3 = CREAM
powerTrack.Visible = false
powerTrack.Parent = gui
decorate(powerTrack)
local powerBar = Instance.new("Frame")
powerBar.BorderSizePixel = 0
powerBar.Parent = powerTrack
local powerCorner = Instance.new("UICorner")
powerCorner.CornerRadius = UDim.new(0, 16)
powerCorner.Parent = powerBar
local plungerButton = makeButton(gui, UDim2.fromOffset(140, 60), UDim2.new(0.5, 78, 1, -76), 16, Color3.fromRGB(96, 156, 230), pressPlunger)

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.KeyCode == Enum.KeyCode.F then
		pressPoop()
	elseif input.KeyCode == Enum.KeyCode.Q then
		pressThrow(input)
	elseif input.KeyCode == Enum.KeyCode.R then
		pressPlunger()
	end
end)

UserInputService.InputEnded:Connect(function(input)
	local started = throwInput
	if not started then
		return
	end
	-- 터치는 손가락마다 다른 InputObject라 같은 손가락을 뗐을 때만 던진다.
	local isTouch = started.UserInputType == Enum.UserInputType.Touch
	if input == started or (not isTouch and input.UserInputType == started.UserInputType and input.KeyCode == started.KeyCode) then
		releaseThrow()
	end
end)
UserInputService.WindowFocusReleased:Connect(releaseThrow)

-- 상점 (오른쪽)
local shop = Instance.new("Frame")
shop.AnchorPoint = Vector2.new(0.5, 0.5)
shop.Position = UDim2.fromScale(0.5, 0.5)
shop.Size = UDim2.fromOffset(330, 256)
shop.BackgroundColor3 = CREAM
shop.Visible = false
shop.ZIndex = 5
shop.Parent = gui
decorate(shop)
makeLabel(shop, UDim2.new(1, -60, 0, 36), UDim2.fromOffset(14, 6), 20, BROWN).Text = if RunService:IsStudio() and Config.StudioTestPurchase
	then "🛒 상점 (테스트: 공짜)"
	else "🛒 똥 상점"
makeButton(shop, UDim2.fromOffset(34, 34), UDim2.new(1, -44, 0, 8), 18, PINK, function()
	shop.Visible = false
end).Text = "X"
local shoesButton: TextButton? = nil
for index, product in Config.Products do
	local top = 50 + (index - 1) * 66
	local info = makeLabel(shop, UDim2.new(1, -130, 0, 58), UDim2.fromOffset(14, top), 15, BROWN)
	info.TextXAlignment = Enum.TextXAlignment.Left
	info.Text = string.format("%s %s\n%s", product.icon, product.name, product.info)
	local button = makeButton(shop, UDim2.fromOffset(96, 44), UDim2.new(1, -110, 0, top + 7), 16, ORANGE, function()
		buyRemote:FireServer(product.key)
	end)
	button.Text = product.price .. " R$"
	if product.key == "shoes" then
		shoesButton = button
	end
end

-- 집 꾸미기 창 (공짜)
local decorPanel = Instance.new("Frame")
decorPanel.AnchorPoint = Vector2.new(0.5, 0.5)
decorPanel.Position = UDim2.fromScale(0.5, 0.5)
decorPanel.Size = UDim2.fromOffset(350, 254)
decorPanel.BackgroundColor3 = CREAM
decorPanel.Visible = false
decorPanel.ZIndex = 5
decorPanel.Parent = gui
decorate(decorPanel)
makeLabel(decorPanel, UDim2.new(1, -60, 0, 36), UDim2.fromOffset(14, 6), 20, BROWN).Text = "🎨 우리 팀 집 꾸미기"
makeButton(decorPanel, UDim2.fromOffset(34, 34), UDim2.new(1, -44, 0, 8), 18, PINK, function()
	decorPanel.Visible = false
end).Text = "X"
for row, group in Config.Decor do
	local top = 52 + (row - 1) * 49
	makeLabel(decorPanel, UDim2.fromOffset(60, 38), UDim2.fromOffset(8, top), 16, BROWN).Text = group.name
	local strokes: { UIStroke } = {}
	for index, option in group.options do
		local button = makeButton(decorPanel, UDim2.fromOffset(38, 38), UDim2.fromOffset(72 + (index - 1) * 45, top), 20, option.color or WHITE, function()
			decorateRemote:FireServer(group.key, index)
		end)
		button.Text = option.icon or ""
		strokes[index] = button:FindFirstChildOfClass("UIStroke") :: UIStroke
	end
	-- 지금 고른 것은 분홍색 굵은 테두리로 보여 준다.
	local attribute = "Decor_" .. group.key
	player:GetAttributeChangedSignal(attribute):Connect(function()
		local selected = player:GetAttribute(attribute)
		for index, stroke in strokes do
			stroke.Color = if index == selected then PINK else BROWN
			stroke.Thickness = if index == selected then 5 else 3
		end
	end)
end

makeButton(gui, UDim2.fromOffset(100, 48), UDim2.new(1, -114, 0.5, -70), 18, PINK, function()
	decorPanel.Visible = false
	shop.Visible = not shop.Visible
end).Text = "🛒 상점"
local decorButton = makeButton(gui, UDim2.fromOffset(100, 48), UDim2.new(1, -114, 0.5, -12), 18, Color3.fromRGB(150, 120, 230), function()
	shop.Visible = false
	decorPanel.Visible = not decorPanel.Visible
end)
decorButton.Text = "🎨 꾸미기"

-- 친구 초대: Roblox 기본 초대 창을 연다. 공개된 게임에서만 동작한다.
local function inviteFriends()
	if RunService:IsStudio() then
		showNotice("💌 친구 초대는 게임을 Roblox에 올린 뒤에 쓸 수 있어요.", "info")
		return
	end
	local ok, canInvite = pcall(function()
		return SocialService:CanSendGameInviteAsync(player)
	end)
	if not ok or not canInvite then
		showNotice("지금은 친구를 초대할 수 없어요.", "bad")
		return
	end
	local opened = pcall(function()
		SocialService:PromptGameInvite(player)
	end)
	if not opened then
		showNotice("초대 창을 열지 못했어요. 잠시 뒤 다시 눌러 주세요.", "bad")
	end
end
ProximityPromptService.PromptTriggered:Connect(function(prompt)
	if prompt.Name == "InvitePrompt" then
		inviteFriends()
	end
end)

-- 로비에서는 친구 초대, 대결장에서는 로비로 나가기
local lobbyButton = makeButton(gui, UDim2.fromOffset(100, 48), UDim2.new(1, -114, 0.5, -128), 15, Color3.fromRGB(80, 130, 210), function()
	if player:GetAttribute("InArena") then
		leaveRemote:FireServer()
	else
		inviteFriends()
	end
end)


-- 탈락 화면
local outPanel = Instance.new("Frame")
outPanel.AnchorPoint = Vector2.new(0.5, 0)
outPanel.Position = UDim2.new(0.5, 0, 0, 150)
outPanel.Size = UDim2.fromOffset(300, 124)
outPanel.BackgroundColor3 = CREAM
outPanel.Visible = false
outPanel.Parent = gui
decorate(outPanel)
makeLabel(outPanel, UDim2.new(1, -20, 0, 54), UDim2.fromOffset(10, 6), 17, BROWN).Text = "😵 우리 팀 똥이 다 녹았어요!\n다음 판에는 공짜로 다시 시작해요."
local reviveButton = makeButton(outPanel, UDim2.fromOffset(220, 44), UDim2.new(0.5, -110, 0, 68), 17, PINK, function()
	if ((player:GetAttribute("Revives") :: number?) or 0) > 0 then
		reviveRemote:FireServer()
	else
		buyRemote:FireServer("revive")
	end
end)

local function refresh()
	local inArena = player:GetAttribute("InArena") == true
	for _, item in { status, poopButton, throwButton, plungerButton, scoreLabel, decorButton } :: { GuiObject } do
		item.Visible = inArena
	end
	if not inArena then
		decorPanel.Visible = false
	end
	lobbyButton.Text = if inArena then "🚪 로비로" else "💌 친구 초대"
	local gauge = (player:GetAttribute("Gauge") :: number?) or 0
	local puddles = (player:GetAttribute("Puddles") :: number?) or 0
	local revives = (player:GetAttribute("Revives") :: number?) or 0
	local ratio = math.clamp(gauge / Balance.MaxGauge, 0, 1)
	local level = (player:GetAttribute("HouseLevel") :: number?) or 1
	local house = Config.HouseLevels[level]
	local nextHouse = Config.HouseLevels[level + 1]
	gaugeLabel.Text = string.format("%s %s %d / %d", house.icon, house.name, gauge, Balance.MaxGauge)
	bar.Size = UDim2.fromScale(ratio, 1)
	bar.BackgroundColor3 = if gauge <= Balance.StartGauge / 2 then NOTICE_COLORS.bad else ORANGE

	local icons = ""
	local count = 0
	for kind in string.gmatch((player:GetAttribute("Belly") :: string?) or "", "[^,]+") do
		icons ..= Config.Poops[kind].icon
		count += 1
	end
	bellyLabel.TextSize = 14
	bellyLabel.Text = "배 속: " .. icons .. string.rep("▫️", math.max(Balance.BellySize - count, 0))

	if puddles > 0 then
		alertLabel.Text = string.format("🚨 설사 웅덩이 %d개! 닦으세요", puddles)
		alertLabel.TextColor3 = NOTICE_COLORS.bad
	else
		alertLabel.Text = if nextHouse
			then string.format("⬆️ %s까지 똥 %d", nextHouse.name, math.max(Balance.HouseNeed[level + 1] - ((player:GetAttribute("Collected") :: number?) or 0), 0))
			else "👑 가장 튼튼한 집이에요!"
		alertLabel.TextColor3 = BROWN
	end

	outPanel.Visible = player:GetAttribute("Alive") == false and Workspace:GetAttribute("RoundActive") == true
	reviveButton.Text = if revives > 0 then string.format("💖 되살아나기 (%d개)", revives) else string.format("💖 되살아나기 %d R$", Balance.RevivePrice)
	if shoesButton and player:GetAttribute("HasShoes") then
		shoesButton.Text = "신는 중"
	end
end
player.AttributeChanged:Connect(refresh)
Workspace:GetAttributeChangedSignal("RoundActive"):Connect(refresh)
refresh()

RunService.Heartbeat:Connect(function()
	local now = Workspace:GetServerTimeNow()
	local endsAt = (Workspace:GetAttribute("RoundEndsAt") :: number?) or now
	local left = math.max(0, math.ceil(endsAt - now))
	local shieldLeft = math.ceil(((player:GetAttribute("ShieldUntil") :: number?) or 0) - now)
	roundLabel.Text = string.format(
		"%s %d:%02d%s",
		if Workspace:GetAttribute("RoundActive") then "💩 남은 시간" else "☕ 다음 판까지",
		left // 60,
		left % 60,
		if shieldLeft > 0 then string.format(" 🛡️%d", shieldLeft) else ""
	)
	local myTeam = player.Team
	scoreLabel.Text = string.format(
		"🔴 %d : %d 🔵 · 나는 %s",
		(Workspace:GetAttribute("RedTotal") :: number?) or 0,
		(Workspace:GetAttribute("BlueTotal") :: number?) or 0,
		if myTeam then myTeam.Name else "구경"
	)
	local throwWait = math.ceil(((player:GetAttribute("ThrowReadyAt") :: number?) or 0) - now)
	throwButton.Text = if throwWait > 0 then string.format("🎯 %d초", throwWait) else string.format("🎯 꾹 눌러 던지기 [Q]\n팀 탄약 %d", myAmmo())
	if chargeStartedAt and player:GetAttribute("Frozen") then
		chargeStartedAt = nil -- 힘을 모으다 맞으면 취소된다
	end
	powerTrack.Visible = chargeStartedAt ~= nil
	if chargeStartedAt then
		local power = math.clamp((os.clock() - chargeStartedAt) / Balance.ThrowChargeSeconds, 0, 1)
		powerBar.Size = UDim2.fromScale(power, 1)
		powerBar.BackgroundColor3 = NOTICE_COLORS.good:Lerp(NOTICE_COLORS.bad, power)
	end
	local wait = math.ceil(((player:GetAttribute("PlungerReadyAt") :: number?) or 0) - now)
	local plungers = (player:GetAttribute("Plungers") :: number?) or 0
	plungerButton.Text = if wait > 0 then string.format("🪠 %d초", wait) else string.format("🪠 뚜러뻥 %d개 [R]", plungers)
end)

-- 조준 표시: 힘을 모으는 동안 날아갈 길(점)과 떨어질 자리(원)를 나만 보이게 그린다.
local AIM_STEP = 1 / 30
local AIM_DOTS = 12
local aimFolder = Instance.new("Folder")
aimFolder.Name = "AimMarker"

local function makeAimPart(shape: Enum.PartType, size: Vector3, color: Color3): Part
	local part = Instance.new("Part")
	part.Shape = shape
	part.Size = size
	part.Color = color
	part.Material = Enum.Material.Neon
	part.Transparency = 0.3
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Parent = aimFolder
	return part
end
local aimRing = makeAimPart(Enum.PartType.Cylinder, Vector3.new(0.15, 6, 6), PINK)
local aimCenter = makeAimPart(Enum.PartType.Cylinder, Vector3.new(0.25, 1.6, 1.6), WHITE)
local aimDots: { Part } = {}
for index = 1, AIM_DOTS do
	aimDots[index] = makeAimPart(Enum.PartType.Ball, Vector3.one * 0.5, WHITE)
end

local aimParams: RaycastParams? = nil
local aimHumanoid: Humanoid? = nil

-- 서버처럼 사람과 봇은 통과시키고 땅과 벽만 맞힌다.
local function startAim(root: BasePart): RaycastParams
	local characters: { Instance } = {}
	for _, child in Workspace:GetChildren() do
		if child:FindFirstChildOfClass("Humanoid") then
			table.insert(characters, child)
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = characters
	params.RespectCanCollide = true
	aimParams = params
	local humanoid = (root.Parent :: Instance):FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.AutoRotate = false -- 걷는 쪽이 아니라 화면이 보는 쪽으로 몸을 돌린다
		aimHumanoid = humanoid
	end
	aimFolder.Parent = Workspace
	return params
end

local function stopAim()
	if aimParams then
		aimParams = nil
		aimFolder.Parent = nil
		if aimHumanoid then
			aimHumanoid.AutoRotate = true
			aimHumanoid = nil
		end
	end
end

RunService.RenderStepped:Connect(function()
	local startedAt = chargeStartedAt
	local root = getRoot()
	if not startedAt or not root or player:GetAttribute("Frozen") then
		stopAim()
		return
	end
	local params = aimParams or startAim(root)
	local direction = aimDirection(root)
	root.CFrame = CFrame.lookAt(root.Position, root.Position + direction)

	local position = root.Position + ThrowMath.ORIGIN_OFFSET
	local velocity = ThrowMath.launchVelocity(direction, ThrowMath.rangeFor(os.clock() - startedAt))
	local points: { Vector3 } = {}
	local surface: RaycastResult? = nil
	for _ = 1, math.ceil(ThrowMath.MAX_FLIGHT_SECONDS / AIM_STEP) do
		local step = ThrowMath.step(velocity, AIM_STEP)
		velocity += ThrowMath.GRAVITY * AIM_STEP
		surface = Workspace:Raycast(position, step, params)
		if surface then
			break
		end
		position += step
		table.insert(points, position)
	end

	for index, dot in aimDots do
		local point = points[math.ceil(index / AIM_DOTS * #points)]
		dot.Transparency = if point then 0.3 else 1
		if point then
			dot.Position = point
		end
	end
	aimRing.Transparency = if surface then 0.45 else 1
	aimCenter.Transparency = if surface then 0.1 else 1
	if surface then
		local normal = surface.Normal
		local up = if math.abs(normal.Y) > 0.9 then Vector3.xAxis else Vector3.yAxis
		local cframe = CFrame.lookAt(surface.Position + normal * 0.15, surface.Position + normal * 2, up) * CFrame.Angles(0, math.pi / 2, 0)
		aimRing.CFrame = cframe
		aimCenter.CFrame = cframe
	end
end)
