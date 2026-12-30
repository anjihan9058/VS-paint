--!strict
-- The coloured tile sits inside the hit area so neighbouring tools can be
-- tapped all the way to their edges, including the gaps between their icons.
local Input = game:GetService("UserInputService")
local UI = require(script.Parent.UI)
local Sound = require(script.Parent.Sound)
local P = {}
P.edge = Color3.fromHex("DADDEE")
P.pale = Color3.fromHex("F1F3FB")
P.blue = Color3.fromHex("465ADB")
P.sky = Color3.fromHex("DDE7FF")
P.rose = Color3.fromHex("F04C73")
P.muted = Color3.fromHex("737996")

function P.card(root: Instance, r: any, name: string): Frame
	local body = UI.box(root, r.x, r.y, r.w, r.h, UI.white, 16)
	body.Name = name
	UI.outline(body, 2, UI.ink)
	local shadow = UI.box(root, r.x + 1, r.y + 3, r.w, r.h, UI.ink, 16)
	shadow.BackgroundTransparency = 0.75
	shadow.ZIndex = body.ZIndex - 1
	body:GetPropertyChangedSignal("Visible"):Connect(function()
		shadow.Visible = body.Visible
	end)
	return body
end

function P.hit(root: Instance, name: string, x: number, y: number, w: number, h: number, action: () -> ()): TextButton
	local b = Instance.new("TextButton")
	b.Name = name
	UI.place(b, x, y, w, h)
	b.Text = ""
	b.BackgroundTransparency = 1
	b.BorderSizePixel = 0
	b.AutoButtonColor = false
	b.Activated:Connect(function()
		Sound.play("click")
		action()
	end)
	b.Parent = root
	return b
end

function P.tile(
	root: Instance,
	name: string,
	r: any,
	symbol: string?,
	label: string?,
	tint: Color3,
	action: () -> ()
): any
	local b = P.hit(root, name, r.x, r.y, r.w, r.h, action)
	local pad = if r.w >= 52 then 3 else 2
	local w, h = r.w - pad * 2, r.h - pad * 2
	local face = UI.box(b, pad, pad, w, h, P.pale, math.min(12, h * 0.28))
	local edge = UI.outline(face, 1, P.edge)
	local text = if label then UI.text(face, label, 2, 0, w - 4, h, math.min(15, h * 0.35), UI.ink) else nil
	local glyph = nil
	if symbol then
		local withLabel = text and h >= 39
		local line = if withLabel then math.min(18, math.floor(h * 0.36)) else 0
		local s = math.max(12, math.min(30, w - 8, math.floor((h - line) * 0.79)))
		glyph = UI.mark(face, symbol, (w - s) / 2, (h - line - s) / 2, s, tint)
		if text then
			text.Visible = withLabel == true
			UI.place(text, 1, h - line - 1, w - 2, line)
		end
	end
	local on, hover, enabled = false, false, true
	local function color()
		face.BackgroundColor3 = if on then P.sky elseif hover and enabled then Color3.fromHex("E6EBF9") else P.pale
		edge.Thickness = if on then 2 else 1
		edge.Color = if on then P.blue else P.edge
		if text then
			text.TextColor3 = if on then P.blue else UI.ink
		end
	end
	b.MouseEnter:Connect(function()
		hover = Input.MouseEnabled
		color()
	end)
	b.MouseLeave:Connect(function()
		hover = false
		color()
	end)
	local overlay = UI.box(face, 0, 0, w, h, UI.white, 10)
	overlay.Name = "Disabled"
	overlay.BackgroundTransparency = 0.38
	overlay.Visible = false
	local function set(active: boolean, available: boolean?)
		local allowed = available ~= false
		if on == active and enabled == allowed then
			return
		end
		on, enabled = active, allowed
		b.Interactable = enabled
		overlay.Visible = not enabled
		color()
	end
	return { button = b, face = face, label = text, glyph = glyph, set = set }
end

-- One captured mouse or finger for the whole panel, released on blur or unmount.
function P.dragger()
	local held: InputObject? = nil
	local update: ((Vector3) -> ())? = nil
	local function stop()
		held = nil
		update = nil
	end
	local function bind(area: GuiObject, onDrag: (Vector3) -> ())
		area.Active = true
		area.InputBegan:Connect(function(input)
			if held then
				return
			end
			local kind = input.UserInputType
			if kind == Enum.UserInputType.Touch or kind == Enum.UserInputType.MouseButton1 then
				held = input
				update = onDrag
				onDrag(input.Position)
			end
		end)
	end
	local move = Input.InputChanged:Connect(function(input)
		local trigger, pointer = update, held
		if
			trigger
			and pointer
			and (
				input == pointer
				or (
					pointer.UserInputType == Enum.UserInputType.MouseButton1
					and input.UserInputType == Enum.UserInputType.MouseMovement
				)
			)
		then
			trigger(input.Position)
		end
	end)
	local release = Input.InputEnded:Connect(function(input)
		local pointer = held
		if
			pointer
			and (
				input == pointer
				or (
					pointer.UserInputType == Enum.UserInputType.MouseButton1
					and input.UserInputType == pointer.UserInputType
				)
			)
		then
			stop()
		end
	end)
	local blur = Input.WindowFocusReleased:Connect(stop)
	local function cleanup()
		move:Disconnect()
		release:Disconnect()
		blur:Disconnect()
		stop()
	end
	return bind, cleanup
end
return P
