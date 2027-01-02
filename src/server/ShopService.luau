--!strict
-- 로벅스 상점: 되살아나기·뚜러뻥(개발자 상품), 신발(게임패스).
-- Studio에서는 가짜 구매로 바로 지급하고 저장하지 않는다. 실제 서버에서는 영수증을 저장한 뒤에만 지급한다.
local DataStoreService = game:GetService("DataStoreService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Config") :: ModuleScript) :: any
local HomeService = require(script.Parent.HomeService)
local PlayerState = require(script.Parent.PlayerState)
local Balance = Config.Balance

type Saved = { plungers: number, revives: number, receipts: { string } }

local ShopService = {}

local MAX_RECEIPTS = 100 -- 같은 영수증이 다시 와도 두 번 지급하지 않도록 기억하는 개수
local isTest = RunService:IsStudio() and Config.StudioTestPurchase

local store: DataStore? = nil
local noticeRemote: RemoteEvent
local busy: { [Player]: boolean } = {} -- 아이템을 쓰고 저장하는 동안 중복 사용 방지

local function readSaved(value: any): Saved
	local saved = if type(value) == "table" then value else {}
	return {
		plungers = if type(saved.plungers) == "number" then saved.plungers else 0,
		revives = if type(saved.revives) == "number" then saved.revives else 0,
		receipts = if type(saved.receipts) == "table" then saved.receipts else {},
	}
end

-- 저장된 값을 고치고 새 값을 돌려준다. change가 false를 주면 저장하지 않는다. 실패하면 nil
local function updateSaved(userId: number, change: (saved: Saved) -> boolean): Saved?
	local currentStore = store
	if not currentStore then
		return nil
	end
	local latest: Saved? = nil
	local ok, message = pcall(function()
		currentStore:UpdateAsync("player_" .. userId, function(old)
			local saved = readSaved(old)
			local changed = change(saved)
			latest = saved
			return if changed then saved else nil
		end)
	end)
	if not ok then
		warn("[상점] 저장 실패: " .. tostring(message))
		return nil
	end
	return latest
end

local function showItems(player: Player, saved: Saved)
	local state = PlayerState.get(player)
	if state then
		state.plungers = saved.plungers
		state.revives = saved.revives
		PlayerState.sync(player)
	end
end

local function giveShoes(player: Player)
	local state = PlayerState.get(player)
	if state and not state.hasShoes then
		state.hasShoes = true
		PlayerState.sync(player)
		noticeRemote:FireClient(player, "👟 신발 장착! 이제 더 빨라요.", "good")
	end
end

-- 아이템 하나를 쓴다. 실제 서버에서는 저장에 성공해야 쓴 것으로 친다.
local function consume(player: Player, state: PlayerState.State, item: "plungers" | "revives"): boolean
	local have = if item == "plungers" then state.plungers else state.revives
	if have <= 0 then
		return false
	end
	if isTest then
		if item == "plungers" then
			state.plungers -= 1
		else
			state.revives -= 1
		end
		return true
	end
	local used = false
	local saved = updateSaved(player.UserId, function(current)
		used = (if item == "plungers" then current.plungers else current.revives) > 0
		if used then
			if item == "plungers" then
				current.plungers -= 1
			else
				current.revives -= 1
			end
		end
		return used
	end)
	if not saved then
		noticeRemote:FireClient(player, "잠시 후 다시 눌러 주세요.", "bad")
		return false
	end
	showItems(player, saved)
	return used
end

local function useRevive(player: Player)
	local state = PlayerState.get(player)
	local home = HomeService.findByMember(player)
	if not state or not home or busy[player] or home.alive or not Workspace:GetAttribute("RoundActive") then
		return
	end
	busy[player] = true
	local used = consume(player, state, "revives")
	busy[player] = nil
	if used and HomeService.findByMember(player) == home then
		HomeService.revive(home)
		PlayerState.sync(player)
		noticeRemote:FireAllClients(string.format("💖 %s님이 되살아났어요!", player.DisplayName), "info")
	end
end

local function usePlunger(player: Player)
	local state = PlayerState.get(player)
	local home = HomeService.findByMember(player)
	local time = Workspace:GetServerTimeNow()
	if not state or not home or busy[player] then
		return
	end
	if state.plungers <= 0 then
		noticeRemote:FireClient(player, "🪠 뚜러뻥이 없어요. 상점에서 살 수 있어요.", "info")
		return
	end
	if time < state.nextPlungerAt then
		noticeRemote:FireClient(player, string.format("🪠 %d초 뒤에 다시 쓸 수 있어요.", math.ceil(state.nextPlungerAt - time)), "info")
		return
	end
	if #home.puddles == 0 then
		noticeRemote:FireClient(player, "우리 집은 깨끗해요! 아껴 두세요.", "info")
		return
	end
	busy[player] = true
	local used = consume(player, state, "plungers")
	busy[player] = nil
	if used then
		state.nextPlungerAt = Workspace:GetServerTimeNow() + Balance.PlungerCooldown
		PlayerState.sync(player)
		local count = HomeService.cleanPuddles(home)
		noticeRemote:FireClient(player, string.format("🪠 뻥! 웅덩이 %d개를 한 번에 청소했어요.", count), "good")
	end
end

local function buy(player: Player, key: unknown)
	local state = PlayerState.get(player)
	if not state or (key ~= "revive" and key ~= "shoes" and key ~= "plunger") then
		return
	end
	if key == "shoes" and state.hasShoes then
		noticeRemote:FireClient(player, "신발은 이미 있어요!", "info")
		return
	end

	if isTest then
		if key == "shoes" then
			giveShoes(player)
		elseif key == "plunger" then
			state.plungers += 1
			PlayerState.sync(player)
			noticeRemote:FireClient(player, "🪠 [테스트 구매] 뚜러뻥 +1", "good")
		else
			state.revives += 1
			PlayerState.sync(player)
			noticeRemote:FireClient(player, "💖 [테스트 구매] 되살아나기 +1", "good")
			useRevive(player)
		end
		return
	end

	local id = Config.ProductIds[key]
	if id == 0 then
		noticeRemote:FireClient(player, "아직 준비 중인 상품이에요.", "info")
	elseif key == "shoes" then
		MarketplaceService:PromptGamePassPurchase(player, id)
	else
		MarketplaceService:PromptProductPurchase(player, id)
	end
end

-- 지급을 저장한 뒤에만 PurchaseGranted를 돌려준다. 아니면 Roblox가 나중에 다시 보낸다.
local function processReceipt(receipt: any): Enum.ProductPurchaseDecision
	local isPlunger = receipt.ProductId == Config.ProductIds.plunger
	local isRevive = receipt.ProductId == Config.ProductIds.revive
	if not isPlunger and not isRevive then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local purchaseId = tostring(receipt.PurchaseId)
	local saved = updateSaved(receipt.PlayerId, function(current)
		if table.find(current.receipts, purchaseId) then
			return false
		end
		if isPlunger then
			current.plungers += 1
		else
			current.revives += 1
		end
		table.insert(current.receipts, purchaseId)
		while #current.receipts > MAX_RECEIPTS do
			table.remove(current.receipts, 1)
		end
		return true
	end)
	if not saved then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	if player then
		showItems(player, saved)
		if isRevive then
			task.spawn(useRevive, player)
		end
	end
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

-- 접속할 때 예전에 산 상품을 불러온다.
function ShopService.load(player: Player)
	if isTest then
		return
	end
	local saved = updateSaved(player.UserId, function()
		return false
	end)
	if saved then
		showItems(player, saved)
	end
	local passId = Config.ProductIds.shoes
	if passId ~= 0 then
		local ok, owns = pcall(function()
			return MarketplaceService:UserOwnsGamePassAsync(player.UserId, passId)
		end)
		if ok and owns then
			giveShoes(player)
		end
	end
end

function ShopService.start(remotes: { [string]: RemoteEvent })
	noticeRemote = remotes.Notice
	if not isTest then
		local ok, result = pcall(function()
			return DataStoreService:GetDataStore(Config.DataStoreName)
		end)
		if ok then
			store = result
		else
			warn("[상점] 저장소를 열지 못했습니다: " .. tostring(result))
		end
		MarketplaceService.ProcessReceipt = processReceipt
		MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
			if purchased and passId == Config.ProductIds.shoes then
				giveShoes(player)
			end
		end)
	end
	remotes.Buy.OnServerEvent:Connect(buy)
	remotes.UsePlunger.OnServerEvent:Connect(usePlunger)
	remotes.UseRevive.OnServerEvent:Connect(useRevive)
	Players.PlayerRemoving:Connect(function(player)
		busy[player] = nil
	end)
end

return ShopService
