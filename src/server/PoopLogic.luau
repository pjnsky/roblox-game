--!strict
-- 확률과 똥 고르기 규칙 (Roblox API를 쓰지 않는 순수 모듈)
export type Rng = (number, number) -> number

local PoopLogic = {}

local KINDS = { "normal", "gold", "rainbow", "diarrhea" } -- 결과가 일정하도록 순서를 고정한다

-- 가중치 표에서 하나를 뽑는다. 0인 것은 절대 나오지 않는다.
function PoopLogic.pickKind(chance: { [string]: number }, rng: Rng): string
	local total = 0
	for _, kind in KINDS do
		total += chance[kind] or 0
	end
	if total <= 0 then
		return "normal"
	end
	local roll = rng(1, total)
	for _, kind in KINDS do
		roll -= chance[kind] or 0
		if roll <= 0 then
			return kind
		end
	end
	return "normal"
end

-- 먼저 먹은 순서로, 내 집이면 설사가 아닌 똥을, 남의 집이면 설사똥을 꺼낸다.
function PoopLogic.takeFromBelly(belly: { string }, wantDiarrhea: boolean): string?
	for index, kind in belly do
		if (kind == "diarrhea") == wantDiarrhea then
			return table.remove(belly, index)
		end
	end
	return nil
end

-- 던질 똥을 꺼낸다. 아까운 똥이 먼저 나가지 않도록 흔한 것부터 쓴다.
function PoopLogic.takeForThrow(belly: { string }): string?
	for _, kind in { "normal", "diarrhea", "gold", "rainbow" } do
		local index = table.find(belly, kind)
		if index then
			return table.remove(belly, index)
		end
	end
	return nil
end

-- 평평한 땅에서 range만큼 날아가는 데 필요한 처음 속도 (포물선 공식)
function PoopLogic.launchSpeed(range: number, gravity: number, angle: number): number
	return math.sqrt(range * gravity / math.sin(2 * angle))
end

return PoopLogic
