--!strict
-- Roblox's own chat, shown in the lobby and hidden everywhere else. The server also checks who may talk.
local StarterGui = game:GetService("StarterGui")
local TextChatService = game:GetService("TextChatService")
local Input = game:GetService("UserInputService")
local Talk = {}

local shown: boolean? = nil

function Talk.show(on: boolean)
	if shown == on then
		return
	end
	shown = on
	for _, name in ipairs({ "ChatWindowConfiguration", "ChatInputBarConfiguration", "BubbleChatConfiguration" }) do
		local config = TextChatService:FindFirstChildOfClass(name)
		if config then
			(config :: any).Enabled = on
		end
	end
	-- Bubbles float above the name plate instead of on it.
	local bubbles = TextChatService:FindFirstChildOfClass("BubbleChatConfiguration")
	if bubbles then
		bubbles.VerticalStudsOffset = 1.4
	end
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, on)
	-- On a phone the window covers a third of the view, so it waits behind its button in the top bar.
	if on and Input.TouchEnabled then
		task.defer(function()
			pcall(function()
				StarterGui:SetCore("ChatActive", false)
			end)
		end)
	end
end

-- Right edge of the open chat window in screen pixels, or 0 while it is closed.
function Talk.edge(): number
	if not shown then
		return 0
	end
	local ok, open = pcall(function()
		return StarterGui:GetCore("ChatActive")
	end)
	local window = TextChatService:FindFirstChildOfClass("ChatWindowConfiguration")
	if not ok or not open or not window then
		return 0
	end
	return window.AbsolutePosition.X + window.AbsoluteSize.X
end

return Talk
