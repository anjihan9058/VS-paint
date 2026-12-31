--!strict
local Players = game:GetService("Players")
local TextChatService = game:GetService("TextChatService")
local Network = require(script.Parent.Network)
local Admin = require(script.Parent.AdminService)
local Accounts = require(script.Parent.Accounts)
local Play = require(script.Parent.PlayService)
local Operations = require(script.Parent.Operations)
local Quiz = require(script.Parent.QuizService)
local QuizBoard = require(script.Parent.QuizBoardService)
local Exhibit = require(script.Parent.ExhibitService)

-- Private guesses are never relayed. Keep chat delivery and the default client chat disabled.
local function silence(instance: Instance)
	if instance:IsA("TextChannel") then
		instance.ShouldDeliverCallback = function()
			return false
		end
	end
end
TextChatService.DescendantAdded:Connect(silence)
for _, object in ipairs(TextChatService:GetDescendants()) do
	silence(object)
end

Play.start(Accounts.adapters)
Accounts.start()
Operations.start()
Quiz.start()
QuizBoard.start()
Exhibit.start()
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
