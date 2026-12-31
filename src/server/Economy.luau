--!strict
local Economy = {}

function Economy.rights(passes: any): any
	return {
		fine = passes.fine == true or passes.artist == true,
		paint = passes.paint == true or passes.artist == true,
	}
end

function Economy.owns(p: any, item: any, passes: any): boolean
	if item.kind == "tools" then
		return passes[item.pass] == true or (item.id ~= "artist" and passes.artist == true)
	end
	-- Before everything else: no purchase, grant or record can hand out the operators' own things.
	if item.staff then
		return passes.staff == true
	end
	if p.unlockedCosmetics[item.id] or p.grants[item.id] then
		return true
	end
	if item.bundle then
		return p.unlockedCosmetics[item.bundle] == true or p.grants[item.bundle] == true
	end
	if item.stat then
		return (p.stats[item.stat] or 0) >= item.goal
	end
	-- Rank rewards come and go with the board. They are never for sale.
	if item.rank then
		return passes[item.rank] == true
	end
	return item.pass ~= nil and passes[item.pass] == true
end

function Economy.listing(item: any, settings: any): (boolean, number?)
	if item.kind == "tools" or item.staff then
		return false, nil
	end
	local active = settings.listed[item.id]
	if active == nil then
		active = not item.hidden
	end
	return active, settings.prices[item.id] or item.cost
end

function Economy.buy(p: any, item: any, passes: any, settings: any, quoted: number): string
	local active, cost = Economy.listing(item, settings)
	if not active or not item.cost or not cost or cost ~= quoted then
		return "가격이나 판매 상태가 바뀌었어요. 상점을 다시 열어 주세요."
	end
	if not p.unlockedCosmetics[item.id] and not Economy.owns(p, item, passes) then
		if p.coins < cost then
			return "코인이 부족해요."
		end
		p.coins -= cost
		p.unlockedCosmetics[item.id] = true
	end
	return "ok"
end

function Economy.equip(p: any, item: any, passes: any, on: boolean): string
	if item.kind == "tools" or not Economy.owns(p, item, passes) then
		return "보유한 꾸미기 아이템만 착용할 수 있어요."
	end
	if on then
		p.equipped[item.kind] = item.id
	elseif p.equipped[item.kind] == item.id then
		p.equipped[item.kind] = nil
	end
	return "ok"
end

-- Revocation removes only the manual source. Purchases and achievement unlocks survive.
function Economy.grant(p: any, item: any, on: boolean): string
	if item.kind == "tools" then
		return "도구 패스는 운영자 지급 대상이 아니에요."
	end
	if item.staff then
		return "운영자 전용 아이템은 지급할 수 없어요."
	end
	p.grants[item.id] = if on then true else nil
	return "ok"
end

function Economy.snapshot(p: any, catalog: any, settings: any, passes: any, ids: any): any
	local list = {}
	local equipped: { [string]: string } = {}
	for _, item in ipairs(catalog.items) do
		local own = Economy.owns(p, item, passes)
		local active, cost = Economy.listing(item, settings)
		if own or active then
			local passId = if active and item.pass then ids[item.pass] else nil
			local wearing = own and p.equipped[item.kind] == item.id
			if wearing then
				equipped[item.kind] = item.id
			end
			table.insert(list, { id = item.id, own = own, wearing = wearing, cost = cost, passId = passId })
		end
	end
	return { items = list, equipped = equipped, rights = Economy.rights(passes) }
end

return table.freeze(Economy)
