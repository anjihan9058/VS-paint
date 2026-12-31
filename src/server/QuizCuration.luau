--!strict
-- Evaluate each person's contribution separately. A bot's colourful half must never
-- turn a blank or single-colour human tile into a qualifying submission.
local shared = if script then game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw") else nil
local Config = if shared then require(shared.Config) else require("../shared/Config")
local Board = if shared then require(shared.CanvasMath) else require("../shared/CanvasMath")
local Profiles = if script then require(script.Parent.ProfileRules) else require("./ProfileRules")
local Curation = {}
local month = 30 * 86400

local function inspectTile(pixels: buffer, region: any): string
	local touched: { [number]: boolean } = {}
	local cells, ink, edges = 0, 0, 0
	local lastLine: { [number]: boolean } = {}
	local first = buffer.readu32(pixels, (region.y * 256 + region.x) * 4)
	local different = 0
	for y = 0, 127, 2 do
		local left = false
		for x = 0, 127, 2 do
			local value = buffer.readu32(pixels, ((region.y + y) * 256 + region.x + x) * 4)
			local marked = bit32.band(value, 0xFFFFFF) ~= 0xFFFFFF
			if value ~= first then
				different += 1
			end
			if marked then
				ink += 1
				local cell = math.floor(y / 32) * 4 + math.floor(x / 32)
				if not touched[cell] then
					touched[cell] = true
					cells += 1
				end
			end
			if x > 0 and marked ~= left then
				edges += 1
			end
			if y > 0 and lastLine[x] ~= marked then
				edges += 1
			end
			left = marked
			lastLine[x] = marked
		end
	end
	if ink < 20 or different < 20 then
		return "empty"
	end
	if ink < 130 or ink > 3180 or cells < 6 or edges < 90 or edges > 1850 then
		return "inspect"
	end
	return "ready"
end

function Curation.screen(art: any, pixels: buffer?): string
	if not pixels or (art.mode ~= 2 and art.mode ~= 4) then
		return "invalid"
	end
	if buffer.len(pixels) == 16384 then
		return "inspect"
	end
	if buffer.len(pixels) ~= art.mode * 65536 then
		return "invalid"
	end
	local outcome = "ready"
	for slot, id in ipairs(art.participants) do
		if id ~= 0 then
			local state = inspectTile(pixels, Board.region(art.mode, slot))
			if state == "empty" then
				return state
			end
			if state ~= "ready" then
				outcome = "inspect"
			end
		end
	end
	return outcome
end

-- A peer must have opted in to this exact image too. Solo drawings need an independent
-- moderator's earlier approval. Shape statistics do not identify offensive content.
function Curation.classify(row: any, profiles: any, quality: string)
	if quality ~= "ready" then
		return
	end
	for _, id in ipairs(row.owners) do
		local owner = profiles[id]
		if not owner or (owner.quizHoldUntil or 0) > row.at then
			return
		end
		if #row.owners == 1 and (owner.quizReviewedUntil or 0) <= row.at then
			return
		end
	end
	row.status = "approved"
	row.automatic = true
end

-- Money and the receipt are part of one profile update. Withdrawal never removes the receipt.
function Curation.grant(profile: any, owner: number, row: any): string
	local slot = table.find(row.owners, owner)
	if not slot or owner == 0 or row.status ~= "approved" then
		return "unapproved"
	end
	local art = Profiles.find(profile, row.id)
	if not art or not art.quizConsent or art.quizConsent ~= row.grants[slot] or art.topicId ~= row.topic then
		return "withdrawn"
	end
	if art.quizBonus then
		return "paid"
	end
	local amount = Config.Quiz.ArtistCoins
	art.quizBonus = amount
	profile.coins += amount
	if row.reviewedAt and not row.automatic then
		profile.quizReviewedUntil = math.max(profile.quizReviewedUntil or 0, row.reviewedAt + month)
	end
	return "ok"
end

return table.freeze(Curation)
