--!strict
-- 서버 진입점: src/server 폴더가 ServerScriptService의 Script "server"가 된다.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Teams = game:GetService("Teams")

local Config = require(ReplicatedStorage:WaitForChild("Config") :: ModuleScript) :: any
local BotService = require(script.BotService)
local DecorService = require(script.DecorService)
local FoodService = require(script.FoodService)
local HomeService = require(script.HomeService)
local LobbyService = require(script.LobbyService)
local PlayerState = require(script.PlayerState)
local PoopService = require(script.PoopService)
local RoundService = require(script.RoundService)
local ShopService = require(script.ShopService)
local ThrowService = require(script.ThrowService)
local TownBuilder = require(script.TownBuilder)

print(string.format("[%s] 서버 시작 · v%s", Config.GameName, Config.Version))

local remoteFolder = Instance.new("Folder")
remoteFolder.Name = "Remotes"
local remotes: { [string]: RemoteEvent } = {}
for _, name in { "Poop", "Throw", "Buy", "UsePlunger", "UseRevive", "LeaveArena", "Decorate", "Notice" } do
	local remote = Instance.new("RemoteEvent")
	remote.Name = name
	remote.Parent = remoteFolder
	remotes[name] = remote
end
remoteFolder.Parent = ReplicatedStorage

local town = TownBuilder.build()
HomeService.start(town.map, town.homeBases, town.homeModels, remotes.Notice)

-- 이름표와 순위판에 팀 색이 나오게 한다.
local teams: { Team } = {}
for index, info in Config.Teams do
	local team = Instance.new("Team")
	team.Name = info.icon .. " " .. info.name
	team.TeamColor = BrickColor.new(info.brick)
	team.AutoAssignable = false
	team.Parent = Teams
	teams[index] = team
end
DecorService.start(town.homeModels, remotes.Decorate)
FoodService.start(town.foodSpots, remotes.Notice)
PoopService.start(remotes.Poop, remotes.Notice)
LobbyService.start(teams, remotes.LeaveArena, remotes.Notice)
ThrowService.start(remotes.Throw, remotes.Notice)
ShopService.start(remotes)

local function onCharacterAdded(player: Player, character: Model)
	character:WaitForChild("HumanoidRootPart", 10)
	task.wait() -- 기본 스폰 위치가 정해진 뒤에 집이나 로비로 옮긴다
	PlayerState.applySpeed(player)
	LobbyService.place(player)
end

local function onPlayerAdded(player: Player)
	print(string.format("[%s] 접속: %s", Config.GameName, player.Name))
	PlayerState.open(player)
	player:SetAttribute("InArena", false)
	remotes.Notice:FireClient(player, "대왕 똥 로비에 온 걸 환영해요! 똥 입속으로 들어가면 대결장이에요.", "info")
	player.CharacterAdded:Connect(function(character)
		onCharacterAdded(player, character)
	end)
	if player.Character then
		task.spawn(onCharacterAdded, player, player.Character)
	end
	ShopService.load(player)
end

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(function(player)
	DecorService.release(player)
	HomeService.release(player)
	LobbyService.forget(player)
	PlayerState.close(player)
end)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end

BotService.start()
RoundService.start(remotes.Notice)
