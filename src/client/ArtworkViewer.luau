--!strict
-- One renderer for the reveal, private gallery and enlarged view. The timer
-- travels with a live result, while a saved picture has no countdown.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("HalfDraw")
local Layout = require(Shared.DrawingLayout)
local PaintUI = require(script.Parent.PaintUI)
local UI = require(script.Parent.UI)

local Viewer = {}

function Viewer.bind(
	app: any,
	root: Frame,
	inset: Frame,
	image: ImageLabel,
	timer: TextLabel?,
	size: number,
	height: number
)
	-- Reparent the renderer rather than allocating a second image or a second frame pool.
	local function enlarge()
		if not image.Visible or app.report or image.Parent ~= inset then
			return
		end
		local layout = Layout.view(app.w, app.h, size / height, app.free)
		local panel = UI.box(root, 0, 0, app.w, app.h, nil)
		panel.ZIndex = 30
		panel.Name = "FullArtwork"
		local shade = UI.box(panel, -100, -100, app.w + 200, app.h + 200, UI.ink)
		shade.BackgroundTransparency = 0.03
		local r = layout.art
		local sheet = UI.box(panel, r.x, r.y, r.w, r.h, UI.white)
		UI.outline(sheet, 3, UI.white)
		image.Parent = sheet
		local restore = function() end
		if timer then
			local label = timer
			local pos, extent, color = label.Position, label.Size, label.TextColor3
			local time = layout.timer
			label.Parent = panel
			label.TextColor3 = UI.white
			UI.place(label, time.x, time.y, time.w, time.h)
			restore = function()
				label.Position, label.Size, label.TextColor3 = pos, extent, color
				label.Parent = root
			end
		end
		local function close()
			if not panel.Parent then
				return
			end
			image.Parent = inset
			restore()
			panel:Destroy()
		end
		PaintUI.hit(panel, "DismissArtwork", -100, -100, app.w + 200, app.h + 200, close)
		local c = layout.close
		local b = UI.button(panel, "", c.x, c.y, c.w, c.h, UI.white, close, "close")
		b.Name = "CloseArtwork"
	end
	local hit = PaintUI.hit(inset, "Enlarge", 0, 0, size, height, enlarge)
	hit.ZIndex = 3
	local badge = UI.box(hit, size - 20, -11, 28, 28, UI.white, 14)
	UI.outline(badge, 2)
	UI.mark(badge, "zoom", 6, 6, 16)
end

return Viewer
