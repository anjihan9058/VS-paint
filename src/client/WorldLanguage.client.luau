--!strict
-- Signs stream in and can change independently of menus. Keep the server source intact.
local tags = game:GetService("CollectionService")
local locale = require(script.Parent.Locale)
local T = locale.text
local function render(value: string): string
	local mode = string.match(value, "^(%d+) / [24] 대기$")
	if mode then
		return mode .. T(string.sub(value, #mode + 1))
	end
	local likes = string.match(value, "^추천 (%d+)개$")
	if likes then
		return T("추천 ") .. likes .. T("개")
	end
	local menu = string.match(value, "^(.+) 열기$")
	if menu then
		return T(menu) .. T(" 열기")
	end
	return locale.message(value)
end
local connections: { [Instance]: { RBXScriptConnection } } = {}
local function attach(obj: Instance)
	if connections[obj] then
		return
	end
	local list = {}
	connections[obj] = list
	local function bind(property: string)
		local target: any = obj
		local function update()
			local source = target[property]
			local result = render(source)
			if result ~= source then
				target[property] = result
			end
		end
		table.insert(list, obj:GetPropertyChangedSignal(property):Connect(update))
		update()
	end
	if obj:IsA("TextLabel") then
		obj.AutoLocalize = false
		bind("Text")
	elseif obj:IsA("ProximityPrompt") then
		obj.AutoLocalize = false
		bind("ActionText")
		bind("ObjectText")
	end
end
local tag = "HalfDrawLocalized"
tags:GetInstanceAddedSignal(tag):Connect(attach)
tags:GetInstanceRemovedSignal(tag):Connect(function(obj)
	for _, connection in ipairs(connections[obj] or {}) do
		connection:Disconnect()
	end
	connections[obj] = nil
end)
for _, obj in ipairs(tags:GetTagged(tag)) do
	attach(obj)
end
