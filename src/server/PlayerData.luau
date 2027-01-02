--!strict
-- 플레이어 데이터 불러오기·저장. 화면 표시용 값은 Attribute와 leaderstats로 복제한다.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config") :: ModuleScript) :: any
local Insurance = require(ReplicatedStorage:WaitForChild("Insurance") :: ModuleScript) :: any

export type Session = {
	money: number,
	contracts: number,
	shoes: number,
	training: number,
	streak: number, -- 저장하지 않음
	roundContracts: number, -- 저장하지 않음
	canSave: boolean,
}

local PlayerData = {}

local sessions: { [Player]: Session } = {}
local pendingSaves = 0

local storeOk, storeResult = pcall(function()
	return DataStoreService:GetDataStore(Config.DataStoreName)
end)
local store: DataStore? = if storeOk then storeResult else nil

local function getKey(player: Player): string
	return "player_" .. player.UserId
end

local function readNumber(saved: any, field: string): number
	local value = if type(saved) == "table" then saved[field] else nil
	return if type(value) == "number" then value else 0
end

local function load(player: Player): (boolean, any)
	local currentStore = store
	if not currentStore then
		return false, nil
	end
	for attempt = 1, 3 do
		local ok, result = pcall(function()
			return currentStore:GetAsync(getKey(player))
		end)
		if ok then
			return true, result
		end
		warn(string.format("[데이터] 불러오기 실패 (%d/3): %s", attempt, tostring(result)))
		if attempt < 3 then
			task.wait(attempt)
		end
	end
	return false, nil
end

local function save(player: Player, session: Session)
	local currentStore = store
	if not currentStore or not session.canSave then
		return
	end
	pendingSaves += 1
	local ok, message = pcall(function()
		currentStore:SetAsync(getKey(player), {
			money = session.money,
			contracts = session.contracts,
			shoes = session.shoes,
			training = session.training,
		})
	end)
	pendingSaves -= 1
	if not ok then
		warn("[데이터] 저장 실패: " .. tostring(message))
	end
end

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

function PlayerData.get(player: Player): Session?
	return sessions[player]
end

-- 세션 값을 바꾼 뒤 반드시 호출해 화면에 반영한다.
function PlayerData.sync(player: Player)
	local session = sessions[player]
	if not session then
		return
	end
	setStat(player, "계약", session.contracts)
	setStat(player, "수수료", session.money)
	player:SetAttribute("Money", session.money)
	player:SetAttribute("Streak", session.streak)
	player:SetAttribute("RoundContracts", session.roundContracts)
	player:SetAttribute("Title", Insurance.getTitle(session.contracts))

	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed = Config.BaseWalkSpeed + Config.SpeedPerShoesLevel * session.shoes
	end
end

-- 불러오기에 실패하면 기존 기록을 덮어쓰지 않도록 이번 접속은 저장하지 않는다.
function PlayerData.open(player: Player): Session?
	local loaded, saved = load(player)
	if player.Parent ~= Players then
		return nil
	end
	local session: Session = {
		money = readNumber(saved, "money"),
		contracts = readNumber(saved, "contracts"),
		shoes = readNumber(saved, "shoes"),
		training = readNumber(saved, "training"),
		streak = 0,
		roundContracts = 0,
		canSave = loaded,
	}
	sessions[player] = session
	PlayerData.sync(player)
	return session
end

function PlayerData.close(player: Player)
	local session = sessions[player]
	if session then
		sessions[player] = nil
		save(player, session)
	end
end

function PlayerData.startAutoSave()
	task.spawn(function()
		while true do
			task.wait(Config.AutoSaveSeconds)
			for player, session in table.clone(sessions) do
				if sessions[player] == session then
					save(player, session)
				end
			end
		end
	end)

	game:BindToClose(function()
		for player in table.clone(sessions) do
			task.spawn(PlayerData.close, player)
		end
		while pendingSaves > 0 do
			task.wait()
		end
	end)
end

return PlayerData
