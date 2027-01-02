--!strict
-- 클라이언트 진입점: src/client 폴더가 StarterPlayerScripts의 LocalScript "client"가 된다.
-- 화면 표시와 입력만 맡고, 판정은 서버가 한다.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Config") :: ModuleScript) :: any

local player = Players.LocalPlayer
print(string.format("[%s] 클라이언트 시작 · %s · v%s", Config.GameName, player.Name, Config.Version))

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local consultRemote = remotes:WaitForChild("Consult") :: RemoteEvent
local answerRemote = remotes:WaitForChild("Answer") :: RemoteEvent
local resultRemote = remotes:WaitForChild("Result") :: RemoteEvent
local noticeRemote = remotes:WaitForChild("Notice") :: RemoteEvent

local NAVY = Color3.fromRGB(20, 32, 58)
local BLUE = Color3.fromRGB(38, 98, 200)
local GREEN = Color3.fromRGB(24, 130, 84)
local RED = Color3.fromRGB(186, 56, 52)
local WHITE = Color3.new(1, 1, 1)

local gui = Instance.new("ScreenGui")
gui.Name = "InsuranceGui"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local function addCorner(target: GuiObject)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = target
end

local function makeLabel(parent: Instance, size: UDim2, position: UDim2, textSize: number): TextLabel
	local label = Instance.new("TextLabel")
	label.Size = size
	label.Position = position
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextColor3 = WHITE
	label.TextSize = textSize
	label.TextWrapped = true
	label.Parent = parent
	return label
end

-- 내 정보 (왼쪽 가운데)
local status = makeLabel(gui, UDim2.fromOffset(190, 104), UDim2.new(0, 12, 0.5, -52), 16)
status.BackgroundTransparency = 0.15
status.BackgroundColor3 = NAVY
status.LineHeight = 1.2
addCorner(status)

local function refreshStatus()
	status.Text = string.format(
		"%s\n💰 %d원\n🔥 연속 %d건\n📝 이번 라운드 %d건",
		tostring(player:GetAttribute("Title") or "불러오는 중…"),
		(player:GetAttribute("Money") :: number?) or 0,
		(player:GetAttribute("Streak") :: number?) or 0,
		(player:GetAttribute("RoundContracts") :: number?) or 0
	)
end
player.AttributeChanged:Connect(refreshStatus)
refreshStatus()

-- 라운드 시간 (위쪽 가운데)
local roundLabel = makeLabel(gui, UDim2.fromOffset(250, 36), UDim2.new(0.5, -125, 0, 8), 16)
roundLabel.BackgroundTransparency = 0.15
roundLabel.BackgroundColor3 = NAVY
addCorner(roundLabel)

-- 알림
local toast = makeLabel(gui, UDim2.new(0.9, 0, 0, 44), UDim2.new(0.5, 0, 0, 54), 16)
toast.AnchorPoint = Vector2.new(0.5, 0)
toast.BackgroundTransparency = 0.05
toast.Visible = false
addCorner(toast)
local toastLimit = Instance.new("UISizeConstraint")
toastLimit.MaxSize = Vector2.new(480, 44)
toastLimit.Parent = toast

local toastId = 0
local function showToast(text: string, color: Color3)
	toastId += 1
	local currentId = toastId
	toast.Text = text
	toast.BackgroundColor3 = color
	toast.Visible = true
	task.delay(4, function()
		if toastId == currentId then
			toast.Visible = false
		end
	end)
end

local itemNames: { [string]: string } = {}
for _, item in Config.Items do
	itemNames[item.id] = item.name
end

-- 상담 창 (아래쪽 가운데)
local PANEL_HEIGHT = 252
local panel = Instance.new("Frame")
panel.AnchorPoint = Vector2.new(0.5, 1)
panel.Position = UDim2.new(0.5, 0, 1, -12)
panel.Size = UDim2.new(0.94, 0, 0, PANEL_HEIGHT)
panel.BackgroundColor3 = NAVY
panel.Visible = false
panel.Parent = gui
addCorner(panel)
local panelLimit = Instance.new("UISizeConstraint")
panelLimit.MaxSize = Vector2.new(520, PANEL_HEIGHT)
panelLimit.Parent = panel

local nameLabel = makeLabel(panel, UDim2.new(1, -110, 0, 22), UDim2.fromOffset(12, 8), 15)
nameLabel.TextXAlignment = Enum.TextXAlignment.Left
local heartLabel = makeLabel(panel, UDim2.fromOffset(86, 22), UDim2.new(1, -98, 0, 8), 16)
heartLabel.TextXAlignment = Enum.TextXAlignment.Right

-- 단계 칸: 맞힌 칸은 아이템, 현재 칸은 물음표, 남은 칸은 자물쇠
local stageSlots: { TextLabel } = {}
for index = 1, Config.StageCount do
	local width = 1 / Config.StageCount
	local slot = makeLabel(panel, UDim2.new(width, -8, 0, 34), UDim2.new(width * (index - 1), 4, 0, 36), 13)
	slot.BackgroundTransparency = 0
	addCorner(slot)
	stageSlots[index] = slot
end

local hintLabel = makeLabel(panel, UDim2.new(1, -24, 0, 44), UDim2.fromOffset(12, 76), 17)

local timeBar = Instance.new("Frame")
timeBar.Position = UDim2.fromOffset(12, 126)
timeBar.Size = UDim2.new(1, -24, 0, 6)
timeBar.BackgroundColor3 = Color3.fromRGB(240, 190, 40)
timeBar.BorderSizePixel = 0
timeBar.Parent = panel

local optionIds: { string } = {}
local optionButtons: { TextButton } = {}
local currentStage = 0
local stageEndsAt = 0

for index = 1, Config.OptionCount do
	local column, row = (index - 1) % 2, (index - 1) // 2
	local button = Instance.new("TextButton")
	button.Position = UDim2.new(column * 0.5, if column == 0 then 12 else 4, 0, 142 + row * 52)
	button.Size = UDim2.new(0.5, -16, 0, 46)
	button.BackgroundColor3 = BLUE
	button.TextColor3 = WHITE
	button.Font = Enum.Font.GothamBold
	button.TextSize = 17
	button.Parent = panel
	addCorner(button)
	button.Activated:Connect(function()
		local itemId = optionIds[index]
		if itemId then
			optionIds = {} -- 서버 응답 전 중복 입력 방지
			answerRemote:FireServer(currentStage, itemId)
		end
	end)
	optionButtons[index] = button
end

consultRemote.OnClientEvent:Connect(function(info: any)
	optionIds = info.options
	currentStage = info.stage
	stageEndsAt = info.endsAt
	nameLabel.Text = string.format("%s 고객님 · %s", info.name, info.productName)
	heartLabel.Text = string.rep("❤️", info.hearts)
	hintLabel.Text = string.format("💡 %d번 힌트: %s", info.stage, info.hint)
	for index, slot in stageSlots do
		if index < info.stage then
			slot.Text = "✅ " .. itemNames[info.cleared[index]]
			slot.BackgroundColor3 = GREEN
		elseif index == info.stage then
			slot.Text = index .. "번 ❓"
			slot.BackgroundColor3 = BLUE
		else
			slot.Text = index .. "번 🔒"
			slot.BackgroundColor3 = Color3.fromRGB(64, 74, 98)
		end
	end
	for index, button in optionButtons do
		local itemId = optionIds[index]
		button.Visible = itemId ~= nil
		button.Text = if itemId then itemNames[itemId] else ""
	end
	panel.Visible = true
	if info.message then
		showToast(info.message, if info.success then GREEN else RED)
	end
end)

resultRemote.OnClientEvent:Connect(function(success: boolean, message: string)
	panel.Visible = false
	showToast(message, if success then GREEN else RED)
end)

noticeRemote.OnClientEvent:Connect(function(message: string)
	showToast(message, BLUE)
end)

RunService.Heartbeat:Connect(function()
	local now = Workspace:GetServerTimeNow()
	local roundEndsAt = Workspace:GetAttribute("RoundEndsAt")
	if type(roundEndsAt) == "number" then
		local left = math.max(0, math.ceil(roundEndsAt - now))
		local title = if Workspace:GetAttribute("RoundActive") then "👑 오늘의 보험왕" else "☕ 다음 라운드까지"
		roundLabel.Text = string.format("%s  %d:%02d", title, left // 60, left % 60)
	end
	if panel.Visible then
		local ratio = math.clamp((stageEndsAt - now) / Config.StageSeconds, 0, 1)
		timeBar.Size = UDim2.new(ratio, -24 * ratio, 0, 6)
	end
end)
