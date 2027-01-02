--!strict
-- 서버 진입점: src/server 폴더가 ServerScriptService의 Script "server"가 된다.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config") :: ModuleScript) :: any
local BotService = require(script.BotService)
local FoodService = require(script.FoodService)
local HomeService = require(script.HomeService)
local PlayerState = require(script.PlayerState)
local PoopService = require(script.PoopService)
local RoundService = require(script.RoundService)
local ShopService = require(script.ShopService)
local TownBuilder = require(script.TownBuilder)

print(string.format("[%s] 서버 시작 · v%s", Config.GameName, Config.Version))

local remoteFolder = Instance.new("Folder")
remoteFolder.Name = "Remotes"
local remotes: { [string]: RemoteEvent } = {}
for _, name in { "Poop", "Buy", "UsePlunger", "UseRevive", "Notice" } do
	local remote = Instance.new("RemoteEvent")
	remote.Name = name
	remote.Parent = remoteFolder
	remotes[name] = remote
end
remoteFolder.Parent = ReplicatedStorage

local town = TownBuilder.build()
HomeService.start(town.map, town.homeBases, remotes.Notice)
FoodService.start(town.foodSpots, remotes.Notice)
PoopService.start(remotes.Poop, remotes.Notice)
ShopService.start(remotes)

local function onCharacterAdded(player: Player, character: Model)
	character:WaitForChild("HumanoidRootPart", 10)
	task.wait() -- 기본 스폰 위치가 정해진 뒤에 집으로 옮긴다
	PlayerState.applySpeed(player)
	RoundService.sendHome(player)
end

local function onPlayerAdded(player: Player)
	print(string.format("[%s] 접속: %s", Config.GameName, player.Name))
	PlayerState.open(player)
	if not HomeService.claim(player) then
		remotes.Notice:FireClient(player, "집이 모두 찼어요. 이번에는 구경해 주세요!", "info")
	end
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
	HomeService.release(player)
	PlayerState.close(player)
end)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end

BotService.start()
RoundService.start(remotes.Notice)
