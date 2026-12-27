--!strict
export type Item = {
	id: string,
	label: string,
	kind: string,
	tint: string,
	hint: string,
	cost: number?,
	pass: string?,
	stat: string?,
	goal: number?,
	hidden: boolean?,
}

-- Append-only item IDs. This is art direction and copy, never a source of paid entitlements.
local items: { Item } = {
	{
		id = "fine",
		label = "정밀 픽셀",
		kind = "tools",
		tint = "87C8FF",
		hint = "1px 펜과 지우개",
		pass = "fine",
	},
	{
		id = "paint",
		label = "페인트",
		kind = "tools",
		tint = "D9B7FF",
		hint = "12색과 마름모 펜",
		pass = "paint",
	},
	{
		id = "artist",
		label = "아티스트 팩",
		kind = "tools",
		tint = "FFD567",
		hint = "두 도구와 전용 칭호",
		pass = "artist",
	},
	{
		id = "first",
		label = "첫 작품",
		kind = "title",
		tint = "B5ECD7",
		hint = "1회 완성",
		stat = "completed",
		goal = 1,
	},
	{
		id = "ten",
		label = "붓놀림",
		kind = "title",
		tint = "ADD6FC",
		hint = "10회 완성",
		stat = "completed",
		goal = 10,
	},
	{
		id = "team",
		label = "넷이 한 장",
		kind = "title",
		tint = "FFC595",
		hint = "4인 10회 완성",
		stat = "squad",
		goal = 10,
	},
	{
		id = "hundred",
		label = "백 장의 추억",
		kind = "title",
		tint = "FACDD7",
		hint = "100회 완성",
		stat = "completed",
		goal = 100,
	},
	{
		id = "artTitle",
		label = "아티스트",
		kind = "title",
		tint = "FFD567",
		hint = "팩 전용 칭호",
		pass = "artist",
	},
	{
		id = "comet",
		label = "별을 찍는 손",
		kind = "title",
		tint = "D9C2FF",
		hint = "별빛 칭호",
		pass = "titleComet",
	},
	{
		id = "guest",
		label = "오늘의 작가",
		kind = "title",
		tint = "FFCBAC",
		hint = "운영자 기념 칭호",
		hidden = true,
	},
	{ id = "lemon", label = "레몬 스케치", kind = "paper", tint = "FFE078", hint = "그림판 표지", cost = 30 },
	{ id = "mint", label = "민트 노트", kind = "paper", tint = "85D9C7", hint = "그림판 표지", cost = 60 },
	{
		id = "peach",
		label = "복숭아 우유",
		kind = "paper",
		tint = "FEB09E",
		hint = "그림판 표지",
		pass = "paperPeach",
	},
	{ id = "lilac", label = "라일락", kind = "plaza", tint = "C9B1FF", hint = "광장 이름표", cost = 40 },
	{
		id = "lagoon",
		label = "푸른 산호",
		kind = "plaza",
		tint = "83DFE0",
		hint = "광장 이름표",
		pass = "nameLagoon",
	},
	{ id = "orange", label = "오렌지 잉크", kind = "frame", tint = "FF9964", hint = "결과 액자", cost = 50 },
	{ id = "star", label = "별사탕", kind = "frame", tint = "AAABFF", hint = "결과 액자", pass = "frameStar" },
}
local byId: { [string]: Item } = {}
for _, item in ipairs(items) do
	byId[item.id] = table.freeze(item)
end

return table.freeze({
	items = table.freeze(items),
	byId = table.freeze(byId),
	names = { tools = "도구", title = "칭호", paper = "그림판", plaza = "광장", frame = "액자" },
})
