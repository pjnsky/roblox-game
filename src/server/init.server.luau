--!strict
-- 서버 진입점: src/server 폴더가 ServerScriptService의 Script "server"가 된다.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config") :: ModuleScript)

print(string.format("[%s] 서버 시작 · v%s", Config.GameName, Config.Version))

Players.PlayerAdded:Connect(function(player)
	print(string.format("[%s] 접속: %s", Config.GameName, player.Name))
end)
