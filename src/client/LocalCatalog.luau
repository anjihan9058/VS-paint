--!strict
-- Client display records only. Shop ids, prices, ranks and entitlement checks remain server owned.
local source = require(game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw"):WaitForChild("Catalog"))
local T = require(script.Parent.Locale).text
local catalog = table.clone(source)
local items, byId, names = {}, {}, {}
for id, item in pairs(source.byId) do
	local entry = table.clone(item)
	entry.label = T(item.label)
	entry.hint = T(item.hint)
	byId[id] = entry
end
for i, item in ipairs(source.items) do
	items[i] = byId[item.id]
end
for id, name in pairs(source.names) do
	names[id] = T(name)
end
catalog.items = items
catalog.byId = byId
catalog.names = names
return table.freeze(catalog)
