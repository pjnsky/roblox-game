--!strict
-- 서버 진입점: src/server 폴더가 ServerScriptService의 Script "server"가 된다.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config") :: ModuleScript) :: any
local CityBuilder = require(script.CityBuilder)
local CustomerService = require(script.CustomerService)
local PlayerData = require(script.PlayerData)
local RoundService = require(script.RoundService)
local UpgradeService = require(script.UpgradeService)

print(string.format("[%s] 서버 시작 · v%s", Config.GameName, Config.Version))

local remoteFolder = Instance.new("Folder")
remoteFolder.Name = "Remotes"
local remotes: { [string]: RemoteEvent } = {}
for _, name in { "Consult", "Answer", "Result", "Notice" } do
	local remote = Instance.new("RemoteEvent")
	remote.Name = name
	remote.Parent = remoteFolder
	remotes[name] = remote
end
remoteFolder.Parent = ReplicatedStorage

local city = CityBuilder.build()

local function onPlayerAdded(player: Player)
	print(string.format("[%s] 접속: %s", Config.GameName, player.Name))
	player.CharacterAdded:Connect(function(character)
		character:WaitForChild("Humanoid", 10)
		PlayerData.sync(player) -- 이동 속도 다시 적용
	end)
	local session = PlayerData.open(player)
	if session and not session.canSave then
		remotes.Notice:FireClient(player, "⚠️ 기록을 불러오지 못해 이번 접속은 저장되지 않아요.")
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(PlayerData.close)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end

PlayerData.startAutoSave()
CustomerService.start(city.customerSpots, remotes)
UpgradeService.start(city.shoesKiosk, city.trainingKiosk, remotes.Notice)
RoundService.start(remotes.Notice)
