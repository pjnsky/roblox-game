--!strict
-- 똥 던지기: 누르고 있으면 힘이 모이고, 놓으면 배 속 똥 하나가 포물선으로 날아간다. 맞은 상대는 잠깐 움직이지 못한다.
-- 클라이언트는 "누름/놓음"만 보내고, 모은 힘·방향·명중은 모두 서버가 정한다.
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Config") :: ModuleScript) :: any
local HomeService = require(script.Parent.HomeService)
local Freeze = require(script.Parent.Freeze)
local PlayerState = require(script.Parent.PlayerState)
local PoopLogic = require(script.Parent.PoopLogic)
local TeamAmmo = require(script.Parent.TeamAmmo)
local Balance = Config.Balance

local ThrowService = {}

local HIT_RADIUS = 3 -- 똥 중심이 이 거리 안을 지나가면 맞은 것으로 본다
local AIM_COS = math.cos(math.rad(20)) -- 바라보는 방향에서 이 각도 안의 상대 쪽으로 좌우만 맞춰 준다. 거리는 직접 맞춰야 한다
local MAX_FLIGHT_SECONDS = 4
local SPLAT_SECONDS = 4 -- 바닥에 묻은 똥 자국이 남는 시간

local rng = Random.new()
local noticeRemote: RemoteEvent

-- 던지고 맞는 사람 또는 봇
export type Fighter = { team: number, name: string, character: Model, root: BasePart, player: Player? }

local function toFighter(team: number, name: string, character: Model?, player: Player?): Fighter?
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if character and root and root:IsA("BasePart") then
		return { team = team, name = name, character = character, root = root, player = player }
	end
	return nil
end

-- 상대 팀 사람과 봇. 탈락한 팀은 빠진다.
local function getEnemies(team: number): { Fighter }
	local enemies: { Fighter } = {}
	for _, home in HomeService.getAlive() do
		if home.team == team then
			continue
		end
		for _, member in home.members do
			local fighter = toFighter(home.team, member.DisplayName, member.Character, member)
			if fighter then
				table.insert(enemies, fighter)
			end
		end
		for _, model in home.botCharacters do
			local fighter = toFighter(home.team, model.Name, model, nil)
			if fighter then
				table.insert(enemies, fighter)
			end
		end
	end
	return enemies
end

-- 땅과 벽만 맞는 레이캐스트. 캐릭터는 거리로 따로 판정한다.
local function wallParams(): RaycastParams
	local characters: { Instance } = {}
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(characters, player.Character)
		end
	end
	for _, home in HomeService.getAll() do
		for _, model in home.botCharacters do
			table.insert(characters, model)
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = characters
	params.RespectCanCollide = true
	return params
end

-- 봇이 쓴다: 벽에 가리지 않은 가장 가까운 상대
function ThrowService.findVisibleEnemy(team: number, origin: Vector3, range: number): BasePart?
	local params = wallParams()
	local nearest = range
	local found: BasePart? = nil
	for _, enemy in getEnemies(team) do
		local offset = enemy.root.Position - origin
		if offset.Magnitude < nearest and math.abs(offset.Y) < 8 and not Workspace:Raycast(origin, offset, params) then
			nearest = offset.Magnitude
			found = enemy.root
		end
	end
	return found
end

local function flat(vector: Vector3): Vector3
	return Vector3.new(vector.X, 0, vector.Z)
end

-- 던질 좌우 방향(수평 단위 벡터)
local function aim(team: number, root: BasePart): Vector3
	local look = flat(root.CFrame.LookVector)
	look = if look.Magnitude > 0.01 then look.Unit else Vector3.zAxis
	local direction = look
	local nearest = Balance.ThrowMaxRange
	for _, enemy in getEnemies(team) do
		local offset = flat(enemy.root.Position - root.Position)
		local distance = offset.Magnitude
		if distance > 0.1 and distance < nearest and offset.Unit:Dot(look) >= AIM_COS then
			nearest = distance
			direction = offset.Unit
		end
	end
	return direction
end

local function makeBlob(name: string, kind: string): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Shape = Enum.PartType.Ball
	part.Color = Config.Poops[kind].color
	part.Material = if kind == "gold" then Enum.Material.Metal else Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	return part
end

-- 철퍼덕! 작은 덩어리가 튀고, 닿은 면이 있으면 납작한 자국이 남는다.
local function splat(position: Vector3, kind: string, surface: RaycastResult?)
	for _ = 1, 7 do
		local drop = makeBlob("SplatDrop", kind)
		drop.Size = Vector3.one * rng:NextNumber(0.4, 0.9)
		drop.Position = position
		drop.Anchored = false
		drop.AssemblyLinearVelocity = Vector3.new(rng:NextNumber(-18, 18), rng:NextNumber(18, 34), rng:NextNumber(-18, 18))
		drop.Parent = Workspace
		Debris:AddItem(drop, 0.8)
	end
	if surface and surface.Instance.Transparency < 1 then
		local normal = surface.Normal
		local up = if math.abs(normal.Y) > 0.9 then Vector3.xAxis else Vector3.yAxis
		local stain = makeBlob("Splat", kind)
		stain.Shape = Enum.PartType.Cylinder
		stain.Size = Vector3.new(0.2, 4, 4)
		stain.CFrame = CFrame.lookAt(surface.Position, surface.Position + normal, up) * CFrame.Angles(0, math.pi / 2, 0)
		stain.Parent = Workspace
		Debris:AddItem(stain, SPLAT_SECONDS)
	end
end

local function freezeBot(model: Model, seconds: number): boolean
	local root = model.PrimaryPart
	local safeUntil = (model:GetAttribute("FreezeSafeUntil") :: number?) or 0
	if not root or model:GetAttribute("Frozen") or Workspace:GetServerTimeNow() < safeUntil then
		return false
	end
	model:SetAttribute("Frozen", true)
	Freeze.start(model, root, seconds, function()
		model:SetAttribute("Frozen", false)
		model:SetAttribute("FreezeSafeUntil", Workspace:GetServerTimeNow() + Balance.ThrowSafeSeconds)
	end)
	return true
end

local function onHit(thrower: Fighter, target: Fighter)
	local seconds = Balance.ThrowFreezeSeconds
	local targetPlayer = target.player
	local frozen = if targetPlayer then PlayerState.freeze(targetPlayer, seconds) else freezeBot(target.character, seconds)
	if frozen and targetPlayer then
		noticeRemote:FireClient(targetPlayer, string.format("💩 철퍽! %s님의 똥에 맞아 %d초 동안 못 움직여요!", thrower.name, seconds), "bad")
	end
	local throwerPlayer = thrower.player
	if throwerPlayer then
		if frozen then
			noticeRemote:FireClient(throwerPlayer, string.format("🎯 명중! %s님이 %d초 동안 꼼짝 못 해요!", target.name, seconds), "good")
		else
			noticeRemote:FireClient(throwerPlayer, string.format("%s님은 방금 맞아서 지금은 끄떡없어요.", target.name), "info")
		end
	end
end

-- 이번 프레임에 지나간 선분과 점 사이의 거리
local function distanceToSegment(point: Vector3, from: Vector3, step: Vector3): number
	local ratio = math.clamp((point - from):Dot(step) / math.max(step:Dot(step), 0.0001), 0, 1)
	return (point - (from + step * ratio)).Magnitude
end

function ThrowService.launch(thrower: Fighter, origin: Vector3, direction: Vector3, range: number, kind: string)
	local ball = makeBlob("ThrownPoop", kind)
	ball.Size = Vector3.one * 1.8
	ball.Position = origin
	ball.Parent = Workspace

	local params = wallParams()
	local angle = math.rad(Balance.ThrowAngle)
	local speed = PoopLogic.launchSpeed(range, Balance.ThrowGravity, angle)
	local velocity = direction * speed * math.cos(angle) + Vector3.yAxis * speed * math.sin(angle)
	local gravity = Vector3.yAxis * -Balance.ThrowGravity
	local position = origin
	local flown = 0
	local connection: RBXScriptConnection
	connection = RunService.Heartbeat:Connect(function(deltaTime)
		local step = velocity * deltaTime + gravity * (deltaTime * deltaTime / 2)
		velocity += gravity * deltaTime
		flown += deltaTime
		local surface = Workspace:Raycast(position, step, params)
		if surface then
			step = surface.Position - position
		end
		local hit: Fighter? = nil
		local nearest = HIT_RADIUS
		for _, enemy in getEnemies(thrower.team) do
			local distance = distanceToSegment(enemy.root.Position, position, step)
			if distance <= nearest then
				nearest = distance
				hit = enemy
			end
		end
		position += step
		ball.Position = position
		if kind == "rainbow" then
			ball.Color = Color3.fromHSV(flown * 2 % 1, 0.75, 1)
		end
		if hit or surface or flown >= MAX_FLIGHT_SECONDS then
			connection:Disconnect()
			ball:Destroy()
			if hit then
				-- 맞은 사람 발밑에 자국을 남긴다.
				splat(position, kind, Workspace:Raycast(position, Vector3.yAxis * -12, params))
				if Workspace:GetAttribute("RoundActive") then
					onHit(thrower, hit)
				end
			elseif surface then
				splat(position, kind, surface)
			end
		end
	end)
end

-- 지금 던질 수 있는지 확인하고, 안 되면 이유를 알려 준다.
local function canThrow(player: Player, state: PlayerState.State): boolean
	local home = HomeService.findByMember(player)
	local reason: string? = nil
	if not Workspace:GetAttribute("RoundActive") then
		reason = "다음 판이 시작되면 던질 수 있어요."
	elseif not home or not home.alive then
		reason = "지금은 구경 중이에요."
	elseif state.unfreeze then
		reason = "똥에 맞아서 지금은 못 던져요!"
	elseif #state.belly == 0 and TeamAmmo.get(home.team) == 0 then
		reason = "던질 똥이 없어요! 음식을 먹거나 집에 싸서 팀 탄약을 모으세요."
	end
	if reason then
		noticeRemote:FireClient(player, reason, "info")
		return false
	end
	return true
end

local function onThrow(player: Player, pressed: unknown)
	local state = PlayerState.get(player)
	local time = Workspace:GetServerTimeNow()
	if not state then
		return
	end
	if pressed == true then
		if time >= state.nextThrowAt and canThrow(player, state) then
			state.chargeStartedAt = time
		end
		return
	end

	local startedAt = state.chargeStartedAt
	local home = HomeService.findByMember(player)
	local fighter = if home then toFighter(home.team, player.DisplayName, player.Character, player) else nil
	state.chargeStartedAt = nil
	if not startedAt or not home or not fighter or not canThrow(player, state) then
		return
	end
	-- 팀 탄약을 먼저 쓰고, 없으면 내 배 속 똥을 쓴다.
	local kind: string? = if TeamAmmo.take(home.team) then "normal" else PoopLogic.takeForThrow(state.belly)
	if not kind then
		return
	end
	state.nextThrowAt = time + Balance.ThrowCooldown
	PlayerState.sync(player)
	local power = math.clamp((time - startedAt) / Balance.ThrowChargeSeconds, 0, 1)
	local range = Balance.ThrowMinRange + (Balance.ThrowMaxRange - Balance.ThrowMinRange) * power
	ThrowService.launch(fighter, fighter.root.Position + Vector3.yAxis * 1.5, aim(home.team, fighter.root), range, kind)
end

function ThrowService.start(throwRemote: RemoteEvent, notice: RemoteEvent)
	noticeRemote = notice
	throwRemote.OnServerEvent:Connect(onThrow)
end

return ThrowService
