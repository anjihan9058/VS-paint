--!strict
local AnalyticsService = game:GetService("AnalyticsService")
local RunService = game:GetService("RunService")

-- No drawing, account name, topic, artwork ID, report content or free text in events.
-- `item` is a catalogue or pass key. It splits a chart by product, so the shop can follow what people try on.
local function log(player: Player, event: string, item: string?)
	if RunService:IsStudio() then
		return
	end
	task.defer(function()
		pcall(function()
			local fields: { [string]: string } = {}
			if item then
				fields[Enum.AnalyticsCustomFieldKeys.CustomField01.Name] = item
			end
			AnalyticsService:LogCustomEvent(player, event, 1, fields)
		end)
	end)
end

return log
