--!strict
-- 보험 상품·직급 데이터와 보상 계산 (Roblox API를 쓰지 않는 순수 모듈)
export type Product = { name: string, commission: number }
export type Rank = { contracts: number, title: string }

local Insurance = {}

-- 고객이 신청하는 보험. 5단계를 모두 통과하면 승인되고 commission이 기본 수당이 된다.
Insurance.products = {
	{ name = "🚗 자동차보험", commission = 600 },
	{ name = "🔥 화재보험", commission = 540 },
	{ name = "✈️ 여행자보험", commission = 360 },
	{ name = "🐶 반려동물보험", commission = 390 },
	{ name = "🦷 치아보험", commission = 420 },
	{ name = "🧒 어린이보험", commission = 480 },
	{ name = "🎗️ 암보험", commission = 660 },
	{ name = "📱 휴대폰보험", commission = 300 },
} :: { Product }

-- 누적 계약 수가 적은 순서로 적는다.
Insurance.ranks = {
	{ contracts = 0, title = "신입 설계사" },
	{ contracts = 10, title = "주임 설계사" },
	{ contracts = 30, title = "팀장" },
	{ contracts = 80, title = "지점장" },
	{ contracts = 200, title = "서울 보험왕" },
} :: { Rank }

function Insurance.getTitle(contracts: number): string
	local title = Insurance.ranks[1].title
	for _, rank in Insurance.ranks do
		if contracts >= rank.contracts then
			title = rank.title
		end
	end
	return title
end

-- 강화 보너스와 연속 계약 보너스는 서로 곱해서 적용한다.
function Insurance.getCommission(base: number, trainingBonus: number, streakBonus: number): number
	return math.floor(base * (1 + trainingBonus) * (1 + streakBonus) + 0.5)
end

function Insurance.getUpgradeCost(baseCost: number, growth: number, level: number): number
	return math.floor(baseCost * growth ^ level + 0.5)
end

return Insurance
