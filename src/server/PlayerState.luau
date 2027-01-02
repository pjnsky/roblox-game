--!strict
-- 플레이어별 상태(배 속 똥, 속도, 보유 아이템)를 들고 있고, 화면에 필요한 값은 Attribute로 복제한다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Config") :: ModuleScript) :: any
local Balance = Config.Balance

export type State = {
	belly: { string },
	wins: number,
	hasShoes: boolean,
	plungers: number,
	revives: number,
	speedUntil: number,
	nextPoopAt: number,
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

function PlayerState.resetRound(player: Player)
	local state = states[player]
	if state then
		state.belly = {}
		state.speedUntil = 0
		PlayerState.sync(player)
	end
end

return PlayerState
