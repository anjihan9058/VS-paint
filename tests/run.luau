--!strict
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local parsed = 0
for _, dir in ipairs({ "src/shared", "src/server", "src/client", "tests" }) do
	for _, file in ipairs(fs.readDir(dir)) do
		if string.match(file, "%.luau$") then
			local path = dir .. "/" .. file
			local ok, reason = pcall(luau.compile, fs.readFile(path))
			assert(ok, path .. " " .. tostring(if ok then "" else reason))
			parsed += 1
		end
	end
end
print("Luau sources compiled", parsed)
local names = fs.readDir("tests")
table.sort(names)
local count = 0
for _, name in ipairs(names) do
	if string.match(name, "%.spec%.luau$") then
		local path = "./" .. string.sub(name, 1, -6)
		local run = require(path)
		run()
		count += 1
		print("PASS", name)
	end
end
assert(count > 0, "no tests discovered")
print("Suites passed", count)
