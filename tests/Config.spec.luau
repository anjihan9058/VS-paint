--!strict
local config = require("../src/shared/Config")
local remotes = require("../src/shared/NetContracts")
local topics = require("../src/shared/Topics")

return function()
	assert(config.Draw[2] == 35 and config.Draw[4] == 45 and config.Width == 128)
	assert(config.Prepare == 3 and config.Reveal == 15)
	assert(#topics >= 12)
	assert(remotes.StrokeBatch > 10 and remotes.RevealResult == 0)
end
