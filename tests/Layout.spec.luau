--!strict
local Layout = require("../src/shared/DrawingLayout")
local Lobby = require("../src/shared/LobbyLayout")

return function()
	for _, viewport in ipairs({
		{ 320, 540 },
		{ 360, 688 },
		{ 390, 785 },
		{ 412, 860 },
		{ 568, 236 },
		{ 666, 316 },
		{ 750, 323 },
		{ 604, 289 },
		{ 950, 340 },
		{ 675, 315 },
		{ 800, 340 },
		{ 820, 360 },
		{ 820, 1122 },
		{ 1024, 696 },
		{ 1039, 422 },
		{ 1039, 480 },
		{ 1280, 665 },
		{ 1920, 1000 },
	}) do
		local w, h = viewport[1], viewport[2]
		local gallery = Lobby.gallery(math.min(1240, w - 22), math.max(300, math.min(810, h - 20)))
		assert(gallery.width >= 226 and gallery.height >= 158)
		if gallery.compact then
			assert(gallery.height >= 220 and gallery.listX >= gallery.width + 12)
		end
		assert(gallery.listX >= gallery.width + 12 or gallery.listY >= gallery.height + 70)
		assert(gallery.listW >= 192 and gallery.listH >= 110)
		assert(gallery.listX + gallery.listW <= w - 22)
		assert(gallery.listY + gallery.listH <= math.max(300, h - 20) - 30)
		-- Without a free top bar, with a normal one, and with one that is mostly taken.
		for _, free in ipairs({
			false,
			{ left = 116, right = w, height = 58 },
			{ left = 164, right = w, height = 58 },
			{ left = w * 0.7, right = w, height = 36 },
		}) do
			for _, mode in ipairs({ 2, 4 }) do
				local bar: any = if free then free else nil
				local view = Layout.view(w, h, if mode == 2 then 2 else 1, bar)
				local art = view.art
				assert(art.x >= 0 and art.x + art.w <= w and art.y + art.h <= h)
				assert(math.abs(art.w - art.h * (if mode == 2 then 2 else 1)) <= 1)
				if art.y < 0 then
					assert(bar and art.y >= -bar.height and art.x >= bar.left and art.x + art.w <= bar.right)
				end
				for _, control in ipairs({ view.close, view.timer }) do
					assert(control.y + control.h <= art.y or control.x >= art.x + art.w)
					assert(control.x >= 0 and control.x + control.w <= w and control.y + control.h <= h)
					if control.y < 0 then
						assert(
							bar
								and control.x >= bar.left
								and control.x + control.w <= bar.right
								and control.y >= -bar.height
						)
					end
				end
				local hud = Lobby.compute(w, h, bar)
				assert(hud.size >= 44 and hud.moneyX >= 0 and hud.menuX >= 0)
				for _, touch in ipairs({ true, false }) do
					local start = Lobby.compute(w, h, bar, touch)
					local a, b = start.start[1], start.start[2]
					assert(a.w >= 44 and a.h >= 44 and a.x + a.w < b.x and b.x + b.w <= w and b.y + b.h <= h)
					-- Clear of the menu, the wallet, the jump button and most of the joystick's side.
					assert(a.y >= start.y + 13 and a.x >= w * 0.3)
					for _, q in ipairs({ start.queue, start.welcome }) do
						assert(q.x >= 0 and q.x + q.w <= w and q.y >= 0 and q.y + q.h <= h)
						-- Thin enough to leave the avatar in view, tall enough for a thumb-sized button.
						assert(q.w >= 280 and q.h >= 52 and q.h <= 56)
						if start.jump then
							assert(q.x + q.w <= w - start.jump.w or q.y + q.h <= h - start.jump.h)
						end
					end
					local peek = start.peek
					-- Both drawers open right below their buttons, clear of the start buttons.
					for _, drawer in ipairs({ start.quizzes, start.more }) do
						assert(drawer.x >= 0 and drawer.x + drawer.w <= w and drawer.tile >= 44)
						assert(drawer.y >= start.menuY + start.size and drawer.y + drawer.h <= a.y - 13)
					end
					assert(start.quizzes.tile >= 130)
					assert(peek.x >= 0 and peek.x + peek.w <= w and peek.h >= 55)
					assert(peek.y >= start.moneyY + 36 or peek.x + peek.w <= start.moneyX)
					local field = start.answer
					assert(peek.y + peek.h + start.head <= field.y and field.x >= 0 and field.x + field.w <= w)
					assert(field.h == 52 and field.w >= math.min(330, w - 28) and field.y + field.h <= h)
					for _, wide in ipairs({ true, false }) do
						local edge = math.floor((h + start.rise) * 0.48) - start.rise
						local t = Lobby.typing(w, start.tall, start.rise, edge, wide, 0)
						assert(t.art.x >= 0 and t.art.x + t.art.w <= w and t.art.y >= -start.rise and t.art.h >= 60)
						assert(t.bar.x >= 0 and t.bar.w >= 220 and t.bar.x + t.bar.w <= w)
						if start.tall then
							assert(t.bar.y >= t.art.y + t.art.h + start.head)
						else
							assert(t.bar.x + t.bar.w + 8 <= t.art.x and t.head.y + start.head <= t.bar.y)
						end
						-- On ordinary phones everything stays above the keyboard.
						if edge >= 118 then
							assert(t.bar.y + 52 <= edge and t.art.y + t.art.h <= edge)
						end
					end
					-- An iPhone pushes the whole screen up by the height of the keyboard, or nearly.
					for _, wide in ipairs({ true, false }) do
						local whole = h + start.rise
						local shift = math.floor(whole * 0.5)
						local edge = math.floor(whole * (if start.tall then 0.98 else 0.93)) - start.rise
						local t = Lobby.typing(w, start.tall, start.rise, edge, wide, shift)
						if edge + start.rise - shift >= 126 then
							assert(t.art.y >= shift - start.rise, "picture past the top edge")
							assert(t.art.y + t.art.h <= edge and t.bar.y + 52 <= edge, "behind the keyboard")
							assert(start.tall or t.head.y >= shift - start.rise)
							assert(start.tall or t.bar.x + t.bar.w + 8 <= t.art.x)
						end
					end
					if start.jump then
						assert(b.x + b.w <= w - start.jump.w or b.y + b.h <= h - start.jump.h)
					end
				end
				if hud.menuY < 0 then
					assert(bar and hud.menuX >= bar.left and hud.menuY >= -bar.height)
				end
				for _, zoom in ipairs({ false, true }) do
					local layout = Layout.compute(w, h, mode, bar, zoom)
					local touch = { layout.home, layout.zoomButton, layout.done }
					if layout.open then
						table.insert(touch, layout.open)
					end
					for _, r in ipairs(layout.tools) do
						table.insert(touch, r)
					end
					for _, r in ipairs(layout.actions) do
						table.insert(touch, r)
					end
					assert(#layout.tools == 9 and #layout.actions == 3)
					for _, r in ipairs(touch) do
						assert(
							r.w >= 32 and r.h >= 32,
							string.format("small control %d x %d on %d x %d", r.w, r.h, w, h)
						)
					end
					if w >= 640 and h >= 312 and layout.wide and bar and bar.height >= 52 and bar.left <= 164 then
						for _, r in ipairs(layout.tools) do
							assert(r.w >= 44 and r.h >= 44, "phone tool tap size")
						end
					end
					local sheet = layout.sheet
					local ratio = 1
					assert(layout.paperHeight == layout.paperWidth * ratio)
					assert(layout.paperWidth >= sheet.w and layout.paperHeight >= sheet.h)
					if zoom then
						assert(layout.paperHeight == 2 * sheet.h)
						local x, y = Layout.offset(layout, -1, -1)
						assert(x == 0 and y == 0)
						x, y = Layout.offset(layout, 2, 2)
						assert(layout.paperHeight + y == sheet.h and layout.paperWidth + x == sheet.w)
					else
						assert(sheet.h == sheet.w * ratio)
					end
					local rects = table.clone(touch)
					if layout.wide then
						table.insert(rects, layout.panel)
					end
					for _, name in ipairs({ "sheet", "topic", "clock", "map" }) do
						table.insert(rects, layout[name])
					end
					for i, r in ipairs(rects) do
						assert(r.w > 0 and r.h > 0)
						assert(r.x >= 0 and r.x + r.w <= w and r.y + r.h <= h)
						if r.y < 0 then
							-- Anything in the top bar has to stay clear of the Roblox buttons.
							assert(bar and r.y >= -bar.height and r.x >= bar.left and r.x + r.w <= bar.right)
						end
						for j = 1, i - 1 do
							local s = rects[j]
							assert(r.x + r.w <= s.x or s.x + s.w <= r.x or r.y + r.h <= s.y or s.y + s.h <= r.y)
						end
					end
				end
			end
		end
	end
	-- Two players get the same full-size square as four players, including notched phones.
	local phone = Layout.compute(750, 323, 2, { left = 164, right = 750, height = 58 })
	assert(phone.sheet.w >= 373 and phone.sheet.h >= 373)
	local free = { left = 116, right = 1039, height = 58 }
	assert(Layout.compute(1039, 480, 2, free).sheet.h >= 520)
	assert(Layout.compute(1039, 480, 4, free).sheet.w >= 520)
end
