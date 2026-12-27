--!strict
local Rules = {}

function Rules.prepare(art: any, actor: number, slot: number, reason: number, now: number): any
	if not table.find(art.participants, actor) then
		return nil
	end
	if type(slot) ~= "number" or type(reason) ~= "number" then
		return nil
	end
	if slot % 1 ~= 0 or reason % 1 ~= 0 or reason < 1 or reason > 4 then
		return nil
	end
	local target = art.participants[slot]
	if not target or target == 0 or target == actor then
		return nil
	end
	return { actor = actor, target = target, slot = slot, reason = reason, at = now }
end

function Rules.merge(current: any, art: any, record: any): any
	local incident = current or { id = art.id, art = art, reports = {}, created = record.at, status = "pending" }
	if incident.status ~= "pending" then
		return incident
	end
	for _, report in ipairs(incident.reports) do
		if report.actor == record.actor and report.slot == record.slot then
			return incident
		end
	end
	table.insert(incident.reports, record)
	return incident
end

return table.freeze(Rules)
