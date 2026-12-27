--!strict
local RunService = game:GetService("RunService")
local Config = require(script.Parent.ServerConfig)
local Rules = require(script.Parent.RoleRules)
local Access = {}

function Access.allowed(player: Player): boolean
	local studio = RunService:IsStudio() and Config.StudioAdmin
	local owner = if game.CreatorType == Enum.CreatorType.User then game.CreatorId else 0
	return Rules.isAdmin(player.UserId, owner, Config.AdminUserIds, studio, game.GameId == 0)
end

return table.freeze(Access)
