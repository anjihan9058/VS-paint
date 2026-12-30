--!strict
local Players = game:GetService("Players")
local TextChatService = game:GetService("TextChatService")
local Network = require(script.Parent.Network)
local Admin = require(script.Parent.AdminService)
local Accounts = require(script.Parent.Accounts)
local Play = require(script.Parent.PlayService)
local Operations = require(script.Parent.Operations)

-- Chat is open in the lobby only. The server decides, so a round stays quiet even if a client shows its chat window.
local function supervise(instance: Instance)
	if instance:IsA("TextChannel") then
		instance.ShouldDeliverCallback = function(message: TextChatMessage, target: TextSource)
			local from = message.TextSource
			return from ~= nil and Play.canChat(from.UserId, target.UserId)
		end
	end
end
TextChatService.DescendantAdded:Connect(supervise)
for _, object in ipairs(TextChatService:GetDescendants()) do
	supervise(object)
end

Play.start(Accounts.adapters)
Accounts.start()
Operations.start()
Network.open()
local function attach(player: Player)
	Play.track(player)
	Accounts.attach(player)
end
Players.PlayerAdded:Connect(attach)
Players.PlayerRemoving:Connect(function(player)
	Play.remove(player)
	Accounts.remove(player)
end)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(attach, player)
end
Admin.refresh()
Accounts.all()
