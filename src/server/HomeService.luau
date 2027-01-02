--!strict
-- 팀마다 하나씩 있는 집의 팀원, 똥 게이지, 설사 웅덩이, 보호막을 관리한다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Config") :: ModuleScript) :: any
local HouseUpgrader = require(script.Parent.HouseUpgrader)
local Balance = Config.Balance

type Puddle = { part: Part, endsAt: number }
export type Home = {
	base: CFrame,
	team: number, -- Config.Teams의 번호
	members: { Player },
	botCharacters: { [number]: Model }, -- BotService가 만든 봇의 몸 (자리 번호별)
	alive: boolean,
	gauge: number,
	house: Model,
	level: number, -- 집 단계 (Config.HouseLevels의 번호)
	collected: number, -- 이번 판에 모은 똥의 합계. 공격을 받아도 줄지 않는다
	shieldUntil: number,
	puddles: { Puddle },
	folder: Folder,
	pile: { Part },
	pileKind: string, -- 마지막에 싼 똥 종류. 더미의 색과 재질을 정한다
	sparkle: ParticleEmitter,
	bubble: Part,
	nameLabel: TextLabel,
	bar: Frame,
}
export type HitResult = "hit" | "blocked" | "ignored"

local HomeService = {}

local SCALE = Config.HomeScale
local YARD_HALF = 20 * SCALE
local PILE_LAYERS = { { 9, 3.4, 1.5 }, { 7, 3, 3.6 }, { 4.8, 2.6, 5.5 }, { 2.4, 2.4, 7.2 } } -- 너비, 높이, 중심 높이

local homes: { Home } = {}
local noticeRemote: RemoteEvent
local rng = Random.new()

local function now(): number
	return Workspace:GetServerTimeNow()
end

local function addPart(parent: Instance, name: string, size: Vector3, cframe: CFrame, color: Color3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.Parent = parent
	return part
end

-- 납작한 타원 모양을 만들려고 구 메시를 씌운다.
local function makeRound(part: Part)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part
end

function HomeService.getName(home: Home): string
	return Config.Teams[home.team].name
end

-- 사람이 모자라 봇이 채워야 하는 자리 수
function HomeService.getBotCount(home: Home): number
	return if Balance.FillWithBots then math.max(Balance.TeamSize - #home.members, 0) else 0
end

local function notifyMembers(home: Home, message: string, style: string)
	for _, member in home.members do
		noticeRemote:FireClient(member, message, style)
	end
end

function HomeService.isShielded(home: Home): boolean
	return home.shieldUntil > now()
end

-- 게이지에 맞춰 똥 더미 크기와 머리 위 표시를 바꾼다.
local function refresh(home: Home)
	local visible = home.gauge > 0
	local scale = (0.45 + home.gauge / Balance.MaxGauge * 1.3) * SCALE
	for index, part in home.pile do
		local transparency = if visible then 0 else 1
		part.Transparency = transparency
		local layer = PILE_LAYERS[index]
		if layer then
			part.Size = Vector3.new(layer[1], layer[2], layer[1]) * scale
			part.CFrame = home.base * CFrame.new(0, 0.4 * SCALE + layer[3] * scale, -4 * SCALE)
		else
			-- 마지막 네 파트는 눈(흰자 둘, 눈동자 둘)
			local eye = index - #PILE_LAYERS
			local side = if eye % 2 == 1 then -1 else 1
			local pupil = eye > 2
			part.Size = Vector3.one * (if pupil then 0.7 else 1.4) * scale
			part.CFrame = home.base * CFrame.new(side * 1.3 * scale, 0.4 * SCALE + 4 * scale, -4 * SCALE - (if pupil then 4 else 3.4) * scale)
		end
	end

	home.sparkle.Enabled = visible and home.pileKind == "gold"
	home.bubble.Transparency = if HomeService.isShielded(home) then 0.75 else 1
	home.bar.Size = UDim2.fromScale(math.clamp(home.gauge / Balance.MaxGauge, 0, 1), 1)
	local name = string.format("%s %s %s", Config.Teams[home.team].icon, HomeService.getName(home), Config.HouseLevels[home.level].name)
	home.nameLabel.Text = if home.alive then string.format("%s · %d", name, math.ceil(home.gauge)) else string.format("😵 %s 탈락", name)

	for _, member in home.members do
		member:SetAttribute("Gauge", math.ceil(home.gauge))
		member:SetAttribute("Alive", home.alive)
		member:SetAttribute("HouseLevel", home.level)
		member:SetAttribute("Collected", home.collected)
		member:SetAttribute("Puddles", #home.puddles)
		member:SetAttribute("ShieldUntil", home.shieldUntil)
	end
end

local function removePuddle(home: Home, puddle: Puddle)
	local index = table.find(home.puddles, puddle)
	if index then
		table.remove(home.puddles, index)
		puddle.part:Destroy()
	end
end

-- 웅덩이를 모두 치우고 치운 개수를 돌려준다.
function HomeService.cleanPuddles(home: Home): number
	local count = #home.puddles
	for _, puddle in table.clone(home.puddles) do
		removePuddle(home, puddle)
	end
	refresh(home)
	return count
end

local function setLevel(home: Home, level: number)
	home.level = level
	HouseUpgrader.apply(home.house, home.base, home.team, level)
end

-- 공격 피해에서 집 단계만큼 덜어 낸 값
local function afterArmor(home: Home, amount: number): number
	return amount * (1 - Balance.HouseArmor[home.level] / 100)
end

function HomeService.addGauge(home: Home, amount: number)
	if home.alive then
		home.collected += amount
		local level = home.level
		while level < #Config.HouseLevels and home.collected >= Balance.HouseNeed[level + 1] do
			level += 1
		end
		if level > home.level then
			setLevel(home, level)
			local info = Config.HouseLevels[level]
			noticeRemote:FireAllClients(string.format("%s %s 집이 %s으로 업그레이드! 공격 피해 -%d%%", info.icon, HomeService.getName(home), info.name, Balance.HouseArmor[level]), "good")
		end
		home.gauge = math.min(home.gauge + amount, Balance.MaxGauge)
		refresh(home)
	end
end

-- 층마다 다른 무지개색. 시간에 따라 색이 천천히 위로 흐른다.
local function paintRainbow(home: Home)
	for index = 1, #PILE_LAYERS do
		home.pile[index].Color = Color3.fromHSV((now() * 0.12 - index * 0.2) % 1, 0.75, 1)
	end
end

-- 마지막에 싼 똥으로 더미를 칠한다. 황금똥은 반짝이는 금, 레인보우똥은 흐르는 무지개색이 된다.
function HomeService.paintPile(home: Home, kind: string)
	home.pileKind = kind
	local isGold = kind == "gold"
	for index = 1, #PILE_LAYERS do
		local part = home.pile[index]
		part.Color = Config.Poops[kind].color
		part.Material = if isGold then Enum.Material.Metal else Enum.Material.SmoothPlastic
		part.Reflectance = if isGold then 0.25 else 0
	end
	if kind == "rainbow" then
		paintRainbow(home)
	end
	refresh(home)
end

function HomeService.addShield(home: Home, seconds: number)
	home.shieldUntil = math.max(home.shieldUntil, now() + seconds)
	refresh(home)
end

local function eliminate(home: Home)
	home.alive = false
	home.gauge = 0
	HomeService.cleanPuddles(home)
	noticeRemote:FireAllClients(string.format("😵 %s 집의 똥이 다 녹았어요!", HomeService.getName(home)), "bad")
end

local function damage(home: Home, amount: number)
	home.gauge = math.max(home.gauge - afterArmor(home, amount), 0)
	if home.gauge <= 0 then
		eliminate(home)
	else
		refresh(home)
	end
end

local function addPuddle(home: Home)
	local offset = CFrame.new(rng:NextNumber(-13, 13) * SCALE, 0.4 * SCALE + 0.1, rng:NextNumber(-15, 5) * SCALE)
	local part = addPart(home.folder, "Puddle", Vector3.new(7, 0.5, 7), home.base * offset, Config.Poops.diarrhea.color)
	makeRound(part)
	local puddle: Puddle = { part = part, endsAt = now() + Balance.DiarrheaPuddleSeconds }
	table.insert(home.puddles, puddle)

	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = "설사 웅덩이"
	prompt.ActionText = "닦기"
	prompt.HoldDuration = Balance.WipeHoldSeconds
	prompt.MaxActivationDistance = 9
	prompt.RequiresLineOfSight = false
	prompt.Parent = part
	prompt.Triggered:Connect(function(player)
		if table.find(home.members, player) then
			removePuddle(home, puddle)
			refresh(home)
		else
			noticeRemote:FireClient(player, "이 웅덩이는 이 집 팀만 닦을 수 있어요.", "info")
		end
	end)
end

-- 설사 공격. 바로 게이지를 깎고 웅덩이를 남긴다.
function HomeService.splash(home: Home, attackerName: string): HitResult
	if not home.alive then
		return "ignored"
	end
	if HomeService.isShielded(home) then
		return "blocked"
	end
	addPuddle(home)
	notifyMembers(home, string.format("🚨 %s님이 우리 집에 설사 테러! 웅덩이를 닦으세요!", attackerName), "bad")
	damage(home, Balance.DiarrheaHitDamage)
	return "hit"
end

-- 레인보우 물결. 상대 팀 집에만 퍼진다. 보호막이 있는 집은 안전하고, 이 피해만으로는 탈락하지 않는다.
function HomeService.waveFrom(source: Home, amount: number)
	for _, home in homes do
		if home.team ~= source.team and home.alive and not HomeService.isShielded(home) then
			home.gauge = math.max(home.gauge - afterArmor(home, amount), math.min(home.gauge, 1))
			refresh(home)
		end
	end
end

function HomeService.revive(home: Home)
	home.alive = true
	home.gauge = Balance.ReviveGauge
	home.shieldUntil = now() + Balance.ReviveShieldSeconds
	refresh(home)
end

local function reset(home: Home)
	home.alive = true
	home.gauge = Balance.StartGauge
	home.collected = 0
	setLevel(home, 1)
	home.shieldUntil = now() + Balance.StartShieldSeconds
	HomeService.paintPile(home, "normal")
	HomeService.cleanPuddles(home)
end

function HomeService.resetAll()
	for _, home in homes do
		reset(home)
	end
end

function HomeService.getAll(): { Home }
	return homes
end

function HomeService.getAlive(): { Home }
	local alive: { Home } = {}
	for _, home in homes do
		if home.alive then
			table.insert(alive, home)
		end
	end
	return alive
end

-- 팀별 살아 있는 집의 게이지 합계
function HomeService.getTeamTotals(): { number }
	local totals = { 0, 0 }
	for _, home in HomeService.getAlive() do
		totals[home.team] += math.ceil(home.gauge)
	end
	return totals
end

-- 대결장에 사람이 있는지
function HomeService.hasHumans(): boolean
	for _, home in homes do
		if #home.members > 0 then
			return true
		end
	end
	return false
end

function HomeService.findByMember(player: Player): Home?
	for _, home in homes do
		if table.find(home.members, player) then
			return home
		end
	end
	return nil
end

function HomeService.findAt(position: Vector3): Home?
	for _, home in homes do
		local offset = home.base:PointToObjectSpace(position)
		if math.abs(offset.X) <= YARD_HALF and math.abs(offset.Z) <= YARD_HALF then
			return home
		end
	end
	return nil
end

-- 여럿이 겹치지 않게 입구 근처에서 조금씩 다른 자리를 준다.
function HomeService.getEntrance(home: Home): CFrame
	return home.base * CFrame.new(rng:NextNumber(-8, 8), 4, -15 * SCALE)
end

-- 사람이 적은 팀에 넣는다. 두 팀이 모두 꽉 찼으면 nil
function HomeService.claim(player: Player): Home?
	local target = if #homes[2].members < #homes[1].members then homes[2] else homes[1]
	if #target.members >= Balance.TeamSize then
		return nil
	end
	table.insert(target.members, player)
	refresh(target)
	return target
end

function HomeService.release(player: Player)
	local home = HomeService.findByMember(player)
	local index = if home then table.find(home.members, player) else nil
	if home and index then
		table.remove(home.members, index)
		for _, name in { "Gauge", "Alive", "Puddles", "ShieldUntil", "HouseLevel", "Collected" } do
			player:SetAttribute(name, nil)
		end
	end
end

-- 1초에 여러 번 불려 웅덩이 피해와 보호막 표시를 처리한다.
function HomeService.tick(deltaTime: number, active: boolean)
	local time = now()
	for _, home in homes do
		if home.pileKind == "rainbow" then
			paintRainbow(home)
		end
		for _, puddle in table.clone(home.puddles) do
			if time >= puddle.endsAt then
				removePuddle(home, puddle)
			end
		end
		if active and home.alive and #home.puddles > 0 then
			damage(home, Balance.DiarrheaMeltPerSecond * #home.puddles * deltaTime)
		else
			refresh(home)
		end
	end
	local totals = HomeService.getTeamTotals()
	Workspace:SetAttribute("RedTotal", totals[1])
	Workspace:SetAttribute("BlueTotal", totals[2])
end

function HomeService.start(parent: Instance, bases: { CFrame }, houses: { Model }, notice: RemoteEvent)
	noticeRemote = notice
	for team, base in bases do
		local folder = Instance.new("Folder")
		folder.Name = "HomeState"
		folder.Parent = parent

		local pile: { Part } = {}
		for pileIndex = 1, #PILE_LAYERS + 4 do
			local eye = pileIndex - #PILE_LAYERS
			local color = if eye <= 0 then Config.Poops.normal.color elseif eye <= 2 then Color3.new(1, 1, 1) else Color3.new(0, 0, 0)
			local part = addPart(folder, if eye <= 0 then "Pile" else "Eye", Vector3.one, base, color)
			makeRound(part)
			table.insert(pile, part)
		end

		-- 황금똥일 때만 켜지는 반짝이
		local sparkle = Instance.new("ParticleEmitter")
		sparkle.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		sparkle.Color = ColorSequence.new(Color3.fromRGB(255, 236, 130))
		sparkle.LightEmission = 0.8
		sparkle.Size = NumberSequence.new(0.9, 0)
		sparkle.Lifetime = NumberRange.new(0.8, 1.4)
		sparkle.Speed = NumberRange.new(3, 6)
		sparkle.SpreadAngle = Vector2.new(70, 70)
		sparkle.Rate = 14
		sparkle.Enabled = false
		sparkle.Parent = pile[2]

		local bubble = addPart(folder, "Shield", Vector3.new(52, 40, 52) * SCALE, base * CFrame.new(0, 4, 0), Color3.fromRGB(255, 220, 90))
		makeRound(bubble)
		bubble.CastShadow = false

		local board = addPart(folder, "GaugeBoard", Vector3.one, base * CFrame.new(0, 20 * SCALE, 8 * SCALE), Color3.new(1, 1, 1))
		board.Transparency = 1
		local billboard = Instance.new("BillboardGui")
		billboard.Size = UDim2.fromOffset(260, 46)
		billboard.MaxDistance = 350
		billboard.AlwaysOnTop = true
		billboard.Parent = board
		local nameLabel = Instance.new("TextLabel")
		nameLabel.Size = UDim2.new(1, 0, 0, 26)
		nameLabel.BackgroundTransparency = 1
		nameLabel.Font = Enum.Font.FredokaOne
		nameLabel.TextSize = 20
		nameLabel.TextColor3 = Color3.new(1, 1, 1)
		nameLabel.TextStrokeColor3 = Config.Teams[team].color
		nameLabel.TextStrokeTransparency = 0
		nameLabel.Parent = billboard
		local track = Instance.new("Frame")
		track.Position = UDim2.fromOffset(0, 29)
		track.Size = UDim2.new(1, 0, 0, 12)
		track.BackgroundColor3 = Color3.fromRGB(70, 60, 60)
		track.BorderSizePixel = 0
		track.Parent = billboard
		local bar = Instance.new("Frame")
		bar.BackgroundColor3 = Config.Teams[team].color
		bar.BorderSizePixel = 0
		bar.Parent = track

		table.insert(homes, {
			base = base,
			team = team,
			members = {},
			botCharacters = {},
			alive = false,
			gauge = 0,
			house = houses[team],
			level = 1,
			collected = 0,
			shieldUntil = 0,
			puddles = {},
			folder = folder,
			pile = pile,
			pileKind = "normal",
			sparkle = sparkle,
			bubble = bubble,
			nameLabel = nameLabel,
			bar = bar,
		} :: Home)
	end
	HomeService.resetAll()
end

return HomeService
