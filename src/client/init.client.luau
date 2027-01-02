--!strict
-- 클라이언트 진입점: src/client 폴더가 StarterPlayerScripts의 LocalScript "client"가 된다.
-- 화면 표시와 입력만 맡고, 판정은 서버가 한다.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Config") :: ModuleScript) :: any
local Balance = Config.Balance

local player = Players.LocalPlayer
print(string.format("[%s] 클라이언트 시작 · %s · v%s", Config.GameName, player.Name, Config.Version))

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local poopRemote = remotes:WaitForChild("Poop") :: RemoteEvent
local buyRemote = remotes:WaitForChild("Buy") :: RemoteEvent
local plungerRemote = remotes:WaitForChild("UsePlunger") :: RemoteEvent
local reviveRemote = remotes:WaitForChild("UseRevive") :: RemoteEvent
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

-- 알림
local toast = makeLabel(gui, UDim2.new(0.9, 0, 0, 48), UDim2.new(0.5, 0, 0, 58), 18, WHITE)
toast.AnchorPoint = Vector2.new(0.5, 0)
toast.BackgroundTransparency = 0
toast.Visible = false
decorate(toast)
local toastLimit = Instance.new("UISizeConstraint")
toastLimit.MaxSize = Vector2.new(520, 48)
toastLimit.Parent = toast

local toastId = 0
noticeRemote.OnClientEvent:Connect(function(message: string, style: string)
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
end)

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
local function pressPlunger()
	plungerRemote:FireServer()
end
makeButton(gui, UDim2.fromOffset(150, 60), UDim2.new(0.5, -155, 1, -76), 22, ORANGE, pressPoop).Text = "💩 똥 싸기 [F]"
local plungerButton = makeButton(gui, UDim2.fromOffset(150, 60), UDim2.new(0.5, 5, 1, -76), 18, Color3.fromRGB(96, 156, 230), pressPlunger)

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.KeyCode == Enum.KeyCode.F then
		pressPoop()
	elseif input.KeyCode == Enum.KeyCode.R then
		pressPlunger()
	end
end)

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
makeButton(gui, UDim2.fromOffset(92, 48), UDim2.new(1, -106, 0.5, -70), 18, PINK, function()
	shop.Visible = not shop.Visible
end).Text = "🛒 상점"

-- 탈락 화면
local outPanel = Instance.new("Frame")
outPanel.AnchorPoint = Vector2.new(0.5, 0)
outPanel.Position = UDim2.new(0.5, 0, 0, 116)
outPanel.Size = UDim2.fromOffset(300, 124)
outPanel.BackgroundColor3 = CREAM
outPanel.Visible = false
outPanel.Parent = gui
decorate(outPanel)
makeLabel(outPanel, UDim2.new(1, -20, 0, 54), UDim2.fromOffset(10, 6), 17, BROWN).Text = "😵 똥이 다 녹았어요!\n다음 판에는 공짜로 다시 시작해요."
local reviveButton = makeButton(outPanel, UDim2.fromOffset(220, 44), UDim2.new(0.5, -110, 0, 68), 17, PINK, function()
	if ((player:GetAttribute("Revives") :: number?) or 0) > 0 then
		reviveRemote:FireServer()
	else
		buyRemote:FireServer("revive")
	end
end)

local function refresh()
	local gauge = (player:GetAttribute("Gauge") :: number?) or 0
	local puddles = (player:GetAttribute("Puddles") :: number?) or 0
	local revives = (player:GetAttribute("Revives") :: number?) or 0
	local ratio = math.clamp(gauge / Balance.MaxGauge, 0, 1)
	gaugeLabel.Text = string.format("🏠 우리 집 %d / %d", gauge, Balance.MaxGauge)
	bar.Size = UDim2.fromScale(ratio, 1)
	bar.BackgroundColor3 = if gauge <= Balance.StartGauge / 2 then NOTICE_COLORS.bad else ORANGE

	local icons = ""
	local count = 0
	for kind in string.gmatch((player:GetAttribute("Belly") :: string?) or "", "[^,]+") do
		icons ..= Config.Poops[kind].icon
		count += 1
	end
	bellyLabel.Text = "배 속: " .. icons .. string.rep("▫️", Balance.BellySize - count)

	if puddles > 0 then
		alertLabel.Text = string.format("🚨 설사 웅덩이 %d개! 닦으세요", puddles)
		alertLabel.TextColor3 = NOTICE_COLORS.bad
	else
		alertLabel.Text = "음식 먹고 → 집 마당에서 똥 싸기"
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
	local wait = math.ceil(((player:GetAttribute("PlungerReadyAt") :: number?) or 0) - now)
	local plungers = (player:GetAttribute("Plungers") :: number?) or 0
	plungerButton.Text = if wait > 0 then string.format("🪠 %d초", wait) else string.format("🪠 뚜러뻥 %d개 [R]", plungers)
end)
