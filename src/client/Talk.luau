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

return Talk
