--!strict
-- 플레이어별 상태(배 속 똥, 속도, 보유 아이템)를 들고 있고, 화면에 필요한 값은 Attribute로 복제한다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Config") :: ModuleScript) :: any
local Freeze = require(script.Parent.Freeze)
local Balance = Config.Balance

export type State = {
	belly: { string },
	wins: number,
	hasShoes: boolean,
	plungers: number,
	revives: number,
	speedUntil: number,
	nextPoopAt: number,
	nextThrowAt: number,
	chargeStartedAt: number?, -- 던지려고 힘을 모으기 시작한 시각
	freezeSafeUntil: number,
	unfreeze: (() -> ())?,
	nextPlungerAt: number,
}

local PlayerState = {}

local states: { [Player]: State } = {}

local function setStat(player: Player, name: string, value: number)
	local folder = player:FindFirstChild("leaderstats")
	if not folder then
		local newFolder = Instance.new("Folder")
		newFolder.Name = "leaderstats"
		newFolder.Parent = player
		folder = newFolder
	end
	local stat = (folder :: Instance):FindFirstChild(name) :: IntValue?
	if not stat then
		local newStat = Instance.new("IntValue")
		newStat.Name = name
		newStat.Parent = folder
		stat = newStat
	end
	(stat :: IntValue).Value = value
end

function PlayerState.open(player: Player): State
	local state: State = {
		belly = {},
		wins = 0,
		hasShoes = false,
		plungers = 0,
		revives = 0,
		speedUntil = 0,
		nextPoopAt = 0,
		nextThrowAt = 0,
		chargeStartedAt = nil,
		freezeSafeUntil = 0,
		unfreeze = nil,
		nextPlungerAt = 0,
	}
	states[player] = state
	PlayerState.sync(player)
	return state
end

function PlayerState.get(player: Player): State?
	return states[player]
end

function PlayerState.close(player: Player)
	states[player] = nil
end

function PlayerState.applySpeed(player: Player)
	local state = states[player]
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if state and humanoid then
		local speed = Balance.WalkSpeed
		if state.hasShoes then
			speed += Balance.ShoesSpeedBonus
		end
		if state.speedUntil > Workspace:GetServerTimeNow() then
			speed += Balance.RainbowSpeedBonus
		end
		humanoid.WalkSpeed = speed
	end
end

-- 상태를 바꾼 뒤 반드시 호출해 화면에 반영한다.
function PlayerState.sync(player: Player)
	local state = states[player]
	if not state then
		return
	end
	player:SetAttribute("Belly", table.concat(state.belly, ","))
	player:SetAttribute("HasShoes", state.hasShoes)
	player:SetAttribute("Plungers", state.plungers)
	player:SetAttribute("Revives", state.revives)
	player:SetAttribute("PlungerReadyAt", state.nextPlungerAt)
	player:SetAttribute("ThrowReadyAt", state.nextThrowAt)
	setStat(player, "승리", state.wins)
	PlayerState.applySpeed(player)
end

function PlayerState.boostSpeed(player: Player, seconds: number)
	local state = states[player]
	if not state then
		return
	end
	state.speedUntil = Workspace:GetServerTimeNow() + seconds
	PlayerState.applySpeed(player)
	task.delay(seconds + 0.1, function()
		PlayerState.applySpeed(player) -- 그사이 다시 빨라졌다면 speedUntil이 남아 있어 유지된다
	end)
end

-- 캐릭터를 그 자리에 굳힌다. 이미 굳었거나 방금 풀려난 상태면 false를 돌려준다.
function PlayerState.freeze(player: Player, seconds: number): boolean
	local state = states[player]
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local time = Workspace:GetServerTimeNow()
	if not state or not character or not root or not root:IsA("BasePart") or state.unfreeze or time < state.freezeSafeUntil then
		return false
	end
	state.unfreeze = Freeze.start(character, root, seconds, function()
		state.unfreeze = nil
		state.freezeSafeUntil = Workspace:GetServerTimeNow() + Balance.ThrowSafeSeconds
		player:SetAttribute("Frozen", false)
	end)
	state.chargeStartedAt = nil
	player:SetAttribute("Frozen", true)
	return true
end

function PlayerState.resetRound(player: Player)
	local state = states[player]
	if state then
		local unfreeze = state.unfreeze
		if unfreeze then
			unfreeze()
		end
		state.belly = {}
		state.chargeStartedAt = nil
		state.speedUntil = 0
		PlayerState.sync(player)
	end
end

return PlayerState
