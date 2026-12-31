--!strict
-- Where drawings hang: two walls in the Hall of Fame for everybody, and a round gallery of one's own works.
-- The server builds with these numbers and the client reads them to know what a player stands in front of.
local Layout = {}

-- Floor heights inside the hall. The upper one is reached by a stair along either side wall.
Layout.ground, Layout.upper = 8, 21.4

-- The winners of the week stand in the middle of the lobby floor, on a round stage of this height.
Layout.podium = table.freeze({ y = 1, z = -12, radius = 15 })

-- The room between the walls. The second floor runs along both sides and the back of an open middle. `well` is half
-- the width of that opening and `rim` its back edge. `stage` is under the golden brush in the middle.
Layout.hall = table.freeze({
	wall = 43.7,
	front = -76.2,
	back = -128.8,
	well = 19,
	rim = -113,
	stairs = 35.3,
	foot = -84,
	head = -108,
	ceiling = 37,
	stage = table.freeze({ y = 9, z = -96, radius = 10 }),
})

-- The round gallery mirrors the quiz plaza on the other side of the lobby floor.
Layout.ring = table.freeze({ x = 126, z = 54, radius = 28, yaw = -101.8, wall = 24.4, open = 38, panels = 11 })

-- The newest work hangs straight ahead of the entrance and the rest go outwards from there.
function Layout.panelAngle(index: number): number
	local r = Layout.ring
	local step = (360 - r.open * 2) / r.panels
	return 180 + (if index % 2 == 0 then 1 else -1) * math.floor(index / 2) * step
end

-- One picture on each panel while they fit, then two above each other.
function Layout.rows(works: number): number
	return if works > Layout.ring.panels then 2 else 1
end

-- Picture sides inside a sheet: twice as wide as high for two people, square for four and for the first drawings.
function Layout.fit(w: number, h: number, wide: boolean): (number, number)
	local pw = math.min(w, if wide then h * 2 else h)
	return pw, if wide then pw / 2 else pw
end

function Layout.inHall(x: number, y: number, z: number): boolean
	local r = Layout.hall
	return math.abs(x) < r.wall + 1 and z > r.back - 1 and z < -68 and y > Layout.ground - 1
end

function Layout.ringDistance(x: number, z: number): number
	return math.sqrt((x - Layout.ring.x) ^ 2 + (z - Layout.ring.z) ^ 2)
end

-- Enlarged picture and its details. Side by side on a wide screen, stacked on an upright one.
function Layout.viewer(w: number, h: number, wide: boolean): any
	local pad = 12
	local flat = w > h
	local side = if flat then math.clamp(math.floor(w * 0.3), 214, 340) else w - pad * 2
	local info = if flat then math.min(h - pad * 2, 330) else 236
	local roomW = if flat then w - side - pad * 3 else w - pad * 2
	local roomH = if flat then h - pad * 2 else h - info - pad * 3 - 44
	-- The frame takes eight pixels on each side.
	local pw, ph = Layout.fit(roomW - 16, roomH - 16, wide)
	pw, ph = math.floor(pw), math.floor(ph)
	local top = if flat then pad else pad + 44
	return {
		art = { x = pad + (roomW - pw) / 2, y = top + (roomH - ph) / 2, w = pw, h = ph },
		info = {
			x = if flat then w - side - pad else pad,
			y = if flat then math.floor((h - info) / 2) else h - info - pad,
			w = side,
			h = info,
		},
		flat = flat,
	}
end

return table.freeze(Layout)
