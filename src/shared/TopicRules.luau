--!strict
local Quick = if script then require(script.Parent.QuickTopics) else require("./QuickTopics")
-- Difficulty and party size of every theme. The theme decides how long a round lasts.
local Config = if script then require(script.Parent.Config) else require("./Config")
local Topics = if script then require(script.Parent.Topics) else require("./Topics")

local Rules = {}
export type Level = "easy" | "hard"

-- Themes from here on are the silly ones. Everything before is a plain subject.
Rules.firstFunny = 54
Rules.firstStory = 151
Rules.labels = table.freeze({ easy = "쉬움", hard = "어려움" })

-- Several parts or a small scene. Anything not listed is easy.
local hard: { [string]: boolean } = {
	["우주인"] = true,
	["로봇"] = true,
	["공룡"] = true,
	["마법사"] = true,
	["공작새"] = true,
	["유니콘"] = true,
	["용"] = true,
	["잠수함"] = true,
	["해적선"] = true,
	["성"] = true,
	["나무집"] = true,
	["꽃다발"] = true,
	["크리스마스트리"] = true,
	["산타"] = true,
	["괴물"] = true,
	["기사"] = true,
	["닌자"] = true,
	["인어"] = true,
	["광대"] = true,
	["베이컨 머리 캐릭터"] = true,
	["용암 점프맵 뉴비"] = true,
	["로켓 탄 달팽이"] = true,
	["피자 먹는 공룡"] = true,
	["서핑하는 핫도그"] = true,
	["보드 타는 할머니"] = true,
	["치과 간 상어"] = true,
	["노래하는 문어"] = true,
	["요가하는 코끼리"] = true,
	["우주로 간 닭다리"] = true,
	["인터넷 끊긴 외계인"] = true,
	["반은 고양이 반은 개"] = true,
	["반은 천사 반은 악마"] = true,
	["포크와 숟가락 결혼식"] = true,
	["풍선 안은 선인장"] = true,
	["박치기하는 염소"] = true,
	["네 동물 합체 괴물"] = true,
	["말 탄 말"] = true,
	["동물 네 마리 탑"] = true,
	["근육맨 병아리"] = true,
	["냉장고 속 펭귄"] = true,
	["높은 구두 신은 타조"] = true,
	["L 춤추는 치킨"] = true,
	["키보드 위 달리기"] = true,
	["알 훔쳐 튀는 도둑"] = true,
	["고기 파는 유령"] = true,
	["숲속 99일째 캠핑"] = true,
	["꿀 먹다 걸린 곰"] = true,
	["계단 구르는 뉴비"] = true,
	["큰 파도에 놀란 오리"] = true,
	["럭키블록 차는 토끼"] = true,
	["변기 낚은 낚시꾼"] = true,
	["손전등에 놀란 사슴"] = true,
	["패션쇼 나간 냉장고"] = true,
	["무지개 탑 오르기"] = true,
	["숟가락과 포크의 춤"] = true,
	["라면 한 가닥 싸움"] = true,
	["고양이와 쥐의 춤"] = true,
	["마늘과 뱀파이어 커플"] = true,
	["자석의 밀당"] = true,
	["달과 해의 하이파이브"] = true,
	["우유에 빠진 쿠키"] = true,
	["새우와 고래의 팔씨름"] = true,
	["신발 끈으로 줄넘기"] = true,
	["도넛에 낀 고양이"] = true,
	["지각한 나무늘보"] = true,
	["김밥 타고 서핑"] = true,
	["알람을 끄는 좀비"] = true,
	["구름이 빤 양말"] = true,
	["비행기 타는 새"] = true,
	["번개 맞은 팝콘"] = true,
	["배달 가는 거북이"] = true,
	["풍선껌에 뜬 공룡"] = true,
	["냄비 속 온천 달걀"] = true,
	["치즈 늘리는 생쥐"] = true,
	["피자에 꽂힌 깃발"] = true,
	["4단 햄버거 합체"] = true,
	["펭귄 네 마리 썰매"] = true,
	["식빵 네 장의 아파트"] = true,
}
-- Two halves that face each other or clash.
local pairOnly: { [string]: boolean } = {
	["머리 둘 달린 뱀"] = true,
	["엄청 긴 강아지"] = true,
	["뽀뽀하는 물고기"] = true,
	["눈싸움하는 달걀"] = true,
	["반은 해 반은 달"] = true,
	["반은 고양이 반은 개"] = true,
	["반은 천사 반은 악마"] = true,
	["포크와 숟가락 결혼식"] = true,
	["풍선 안은 선인장"] = true,
	["박치기하는 염소"] = true,
	["춤추는 6과 7"] = true,
	["큰 파도에 놀란 오리"] = true,
	["럭키블록 차는 토끼"] = true,
	["변기 낚은 낚시꾼"] = true,
	["손전등에 놀란 사슴"] = true,
	["숟가락과 포크의 춤"] = true,
	["라면 한 가닥 싸움"] = true,
	["고양이와 쥐의 춤"] = true,
	["마늘과 뱀파이어 커플"] = true,
	["자석의 밀당"] = true,
	["달과 해의 하이파이브"] = true,
	["우유에 빠진 쿠키"] = true,
	["새우와 고래의 팔씨름"] = true,
	["신발 끈으로 줄넘기"] = true,
}
-- Tall or stacked pictures where the top and bottom rows have different jobs.
local squadOnly: { [string]: boolean } = {
	["롱다리 병아리"] = true,
	["목 엄청 긴 오리"] = true,
	["모자 네 개 쓴 곰"] = true,
	["발 엄청 큰 토끼"] = true,
	["눈 네 개 개구리"] = true,
	["네 동물 합체 괴물"] = true,
	["말 탄 말"] = true,
	["동물 네 마리 탑"] = true,
	["근육맨 병아리"] = true,
	["냉장고 속 펭귄"] = true,
	["높은 구두 신은 타조"] = true,
	["알에서 나온 용"] = true,
	["땅속 거대 당근"] = true,
	["패션쇼 나간 냉장고"] = true,
	["무지개 탑 오르기"] = true,
	["피자에 꽂힌 깃발"] = true,
	["4단 햄버거 합체"] = true,
	["펭귄 네 마리 썰매"] = true,
	["식빵 네 장의 아파트"] = true,
}

function Rules.isStory(topic: number): boolean
	return topic >= Rules.firstStory and topic < Quick.first
end

function Rules.level(topic: number): Level
	return if Rules.isStory(topic) or hard[Topics[topic]] then "hard" else "easy"
end

function Rules.seconds(topic: number): number
	return Config.Draw[Rules.level(topic)]
end

function Rules.fits(topic: number, mode: number): boolean
	local name = Topics[topic]
	return if mode == 2 then not squadOnly[name] else not pairOnly[name]
end

-- Each player sees a full scene at least once in three consecutive rounds in this server.
function Rules.storyDue(ids: { number }, recent: { [number]: { number } }): boolean
	for _, id in ipairs(ids) do
		local seen = recent[id]
		if seen and #seen >= 2 and not Rules.isStory(seen[#seen]) and not Rules.isStory(seen[#seen - 1]) then
			return true
		end
	end
	return false
end

-- Archive IDs stay stable. Split the long-story pool so new prompts show up regularly.
function Rules.pool(mode: number, random: (number) -> number, due: boolean?): { number }
	local level: Level = if due or random(100) <= Config.HardPercent then "hard" else "easy"
	local funny = due or random(100) <= Config.FunnyPercent[level]
	local story = due or (level == "hard" and funny and random(100) <= Config.StoryPercent)
	local pool = {}
	for topic = 1, #Topics do
		if
			Rules.level(topic) == level
			and (topic >= Rules.firstFunny) == funny
			and (Rules.isStory(topic)) == story
			and Rules.fits(topic, mode)
		then
			table.insert(pool, topic)
		end
	end
	return pool
end

return table.freeze(Rules)
