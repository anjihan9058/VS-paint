--!strict
local AnalyticsService = game:GetService("AnalyticsService")
local RunService = game:GetService("RunService")

-- No drawing, account name, topic, artwork ID, report content or free text in events.
local function log(player: Player, event: string, value: number?)
	if RunService:IsStudio() then
		return
	end
	task.defer(function()
		pcall(function()
			AnalyticsService:LogCustomEvent(player, event, value or 1, {})
		end)
	end)
end

return log
