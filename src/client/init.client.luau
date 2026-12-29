--!strict
-- 클라이언트 진입점: src/client 폴더가 StarterPlayerScripts의 LocalScript "client"가 된다.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config") :: ModuleScript)

local player = Players.LocalPlayer
print(string.format("[%s] 클라이언트 시작 · %s · v%s", Config.GameName, player.Name, Config.Version))
