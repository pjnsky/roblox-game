--!strict
-- 5단계 순차 해금 상담의 판정 규칙 (Roblox API를 쓰지 않는 순수 모듈)
export type Rng = (number, number) -> number
export type State = {
	needs: { string }, -- 단계 순서대로 늘어놓은 정답 아이템 id
	stage: number, -- 지금 풀고 있는 단계 (1부터)
	hearts: number, -- 상담 전체에서 남은 기회
	options: { string }, -- 현재 단계에서 고를 수 있는 아이템 id
}
export type Outcome = "ignored" | "wrong" | "failed" | "next" | "approved"

local ConsultLogic = {}

-- 중복 없이 count개를 무작위 순서로 뽑는다.
local function pick(ids: { string }, count: number, rng: Rng): { string }
	local pool = table.clone(ids)
	local picked: { string } = {}
	while #picked < count and #pool > 0 do
		table.insert(picked, table.remove(pool, rng(1, #pool)) :: string)
	end
	return picked
end

-- 이미 맞힌 아이템은 보기에서 뺀다.
local function makeOptions(ids: { string }, needs: { string }, stage: number, count: number, rng: Rng): { string }
	local others: { string } = {}
	for _, id in ids do
		local needIndex = table.find(needs, id)
		if not needIndex or needIndex > stage then
			table.insert(others, id)
		end
	end
	local options = pick(others, count - 1, rng)
	table.insert(options, rng(1, #options + 1), needs[stage])
	return options
end

function ConsultLogic.create(ids: { string }, stageCount: number, hearts: number, optionCount: number, rng: Rng): State
	local needs = pick(ids, stageCount, rng)
	return {
		needs = needs,
		stage = 1,
		hearts = hearts,
		options = makeOptions(ids, needs, 1, optionCount, rng),
	}
end

-- 답을 판정하고 state를 다음 상태로 바꾼다.
function ConsultLogic.answer(state: State, itemId: string, ids: { string }, optionCount: number, rng: Rng): Outcome
	local optionIndex = table.find(state.options, itemId)
	if not optionIndex or state.hearts <= 0 then
		return "ignored"
	end
	if itemId ~= state.needs[state.stage] then
		table.remove(state.options, optionIndex) -- 틀린 보기는 다시 고를 수 없다
		state.hearts -= 1
		return if state.hearts <= 0 then "failed" else "wrong"
	end
	if state.stage >= #state.needs then
		state.options = {}
		return "approved"
	end
	state.stage += 1
	state.options = makeOptions(ids, state.needs, state.stage, optionCount, rng)
	return "next"
end

return ConsultLogic
