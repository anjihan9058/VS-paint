--!strict
-- Original 9-cell tool stamps, drawn as short horizontal strips. No external image assets.
local paths: { [string]: string } = {
	pen = "......##./.....####/....##.##/...##.##./..##.##../.##.##.../.#.##..../##.#...../###......",
	eraser = "....###../...##.##./..##...##/.##...##./##.#.##../#...##.../##.##..../.###...../..#######",
	fill = "...##..../..###..../.##.##.../##...##../#.....##./######.../.####..#./..##..###/.......#.",
	undo = "...#...../..##...../.#######./#########/..##...##/...#...##/.......##/......##./....###..",
	redo = ".....#.../.....##../.#######./#########/##...##../##...#.../##......./.##....../..###....",
	grid = "#########/#..#.#..#/#..#.#..#/#########/#..#.#..#/#########/#..#.#..#/#..#.#..#/#########",
	done = "........./.......##/......###/.....###./##..###../######.../.####..../..##...../.........",
	close = "........./.##...##./.###.###./..#####../...###.../..#####../.###.###./.##...##./.........",
	shop = "..#####../.#######./##.#.#.##/#########/#.#.#.#.#/.#.....#./.#.##..#./.#.##..#./.#######.",
	works = ".###...../########./#......##/#.####..#/#....####/#.......#/#.......#/#.......#/#########",
	settings = "...###.../.#######./.#######./###...###/###...###/###...###/.#######./.#######./...###...",
	home = "....#..../...###.../..#####../.###.###./###...###/.#.....#./.#.###.#./.#.###.#./.#######.",
	report = "######.../##..####./##....###/##..####./######.../##......./##......./##......./##.......",
	star = "....#..../...###.../...###.../#########/..#####../..#####../.#######./.###.###./.##...##.",
	lock = "...###.../..##.##../.##...##./.##...##./#########/####.####/####.####/#########/#########",
	heart = "........./.###.###./#########/#########/#########/.#######./..#####../...###.../....#....",
	diamond = "....#..../...###.../..#####../.#######./#########/.#######./..#####../...###.../....#....",
}

local cat = table.concat({
	"..##........##..",
	"..#a#......#b#..",
	"..#aa######bb#..",
	"..#aaaaabbbbb#..",
	".#aaaaaabbbbbb#.",
	".#aa#aaabb#bbb#.",
	".#aa#aaabb#bbb#.",
	".#ccaa#ww#bbcc#.",
	"..#aaww##wwbb#..",
	"...##wwwwww##...",
	"..#aa######bb#..",
	"..###......###..",
}, "/")

local function paint(parent: GuiObject, grid: string, colors: { [string]: Color3 })
	local rows = string.split(grid, "/")
	for y, row in ipairs(rows) do
		local x = 1
		while x <= #row do
			local start = x
			local symbol = string.sub(row, x, x)
			repeat
				x += 1
			until x > #row or string.sub(row, x, x) ~= symbol
			if colors[symbol] then
				local strip = Instance.new("Frame")
				strip.Name = "Ink"
				strip.BackgroundColor3 = colors[symbol]
				strip.BorderSizePixel = 0
				strip.Position = UDim2.fromScale((start - 1) / #row, (y - 1) / #rows)
				strip.Size = UDim2.fromScale((x - start) / #row, 1 / #rows)
				strip.Parent = parent
			end
		end
	end
end

return function(parent: GuiObject, name: string, color: Color3)
	if name == "cat" then
		paint(parent, cat, {
			["#"] = color,
			a = Color3.fromHex("FF985B"),
			b = Color3.fromHex("8CBBF9"),
			w = Color3.fromHex("FFF9EB"),
			c = Color3.fromHex("FF6868"),
		})
	elseif paths[name] then
		paint(parent, paths[name], { ["#"] = color })
	end
end
