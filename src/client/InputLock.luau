--!strict
local Players = game:GetService("Players")
local Actions = game:GetService("ContextActionService")
local Prompts = game:GetService("ProximityPromptService")
local Input = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local localPlayer = Players.LocalPlayer
local Lock = {}
local saved: any = nil
local controls: any = nil
local land: (() -> ())? = nil
local name = "HalfDrawMovement"

-- Roblox camera and player control scripts can load after the GUI.
task.spawn(function()
	local module = localPlayer:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule", 8)
	if module and module:IsA("ModuleScript") then
		local ok, result = pcall(function()
			return require(module):GetControls()
		end)
		if ok then
			controls = result
			if saved then
				controls:Disable()
			end
		end
	end
end)

-- Roblox shades the joystick's touch area grey once as a hint. It reads as a stray box over the island.
local function clearShade(object: Instance)
	if object.Name ~= "DynamicThumbstickFrame" or not object:IsA("Frame") then
		return
	end
	local function clear()
		if object.BackgroundTransparency ~= 1 then
			object.BackgroundTransparency = 1
		end
	end
	object:GetPropertyChangedSignal("BackgroundTransparency"):Connect(clear)
	clear()
end

task.spawn(function()
	local screen = localPlayer:WaitForChild("PlayerGui")
	screen.DescendantAdded:Connect(clearShade)
	for _, object in ipairs(screen:GetDescendants()) do
		clearShade(object)
	end
end)

function Lock.set(on: boolean)
	local camera = workspace.CurrentCamera
	if on and land then
		land()
	end
	if on and not saved and camera then
		saved = {
			kind = camera.CameraType,
			cframe = camera.CFrame,
			subject = camera.CameraSubject,
			mouse = Input.MouseBehavior,
			prompts = Prompts.Enabled,
		}
		camera.CameraType = Enum.CameraType.Scriptable
		Input.MouseBehavior = Enum.MouseBehavior.Default
		Prompts.Enabled = false
		Actions:BindActionAtPriority(name, function()
			return Enum.ContextActionResult.Sink
		end, false, 3500, unpack(Enum.PlayerActions:GetEnumItems()))
		if controls then
			controls:Disable()
		end
	elseif not on and saved then
		Actions:UnbindAction(name)
		if controls then
			controls:Enable()
		end
		if camera then
			camera.CFrame = saved.cframe
			local subject = saved.subject
			local char = localPlayer.Character
			local human = char and char:FindFirstChildOfClass("Humanoid")
			if human then
				camera.CameraSubject = human
			elseif subject and subject.Parent then
				camera.CameraSubject = subject
			end
			camera.CameraType = if saved.kind == Enum.CameraType.Scriptable then Enum.CameraType.Custom else saved.kind
		end
		Input.MouseBehavior = saved.mouse
		Prompts.Enabled = saved.prompts
		saved = nil
	end
end

-- The view behind a newly arrived avatar, and its distance.
local function rest(camera: Camera): (CFrame, number)
	-- Narrow screens need a longer lens distance to fit both portals.
	local v = camera.ViewportSize
	local far = math.clamp(22 / math.max(0.4, v.X / math.max(1, v.Y)), 17, 40)
	-- Roblox keeps this angle and centres the avatar's head, so aim at the head from ten degrees above.
	local found = localPlayer.Character and localPlayer.Character:FindFirstChild("Head")
	local head = if found and found:IsA("BasePart") then found.Position else Vector3.new(0, 5.6, 50)
	local pitch = math.rad(10)
	return CFrame.lookAt(head + Vector3.new(0, math.sin(pitch), math.cos(pitch)) * far, head), far
end

function Lock.spawnView()
	local camera = workspace.CurrentCamera
	if saved or not camera then
		return
	end
	local view, far = rest(camera)
	camera.CFrame = view
	-- Raising the minimum for a moment is the supported way to set the starting zoom.
	localPlayer.CameraMaxZoomDistance = 60
	localPlayer.CameraMinZoomDistance = far
	task.delay(0.3, function()
		localPlayer.CameraMinZoomDistance = 4
	end)
end

-- Plays an opening flight. `view` turns progress from 0 to 1 and the resting view into a camera frame.
-- A round that starts meanwhile ends the flight. The returned function plays the remainder quickly.
function Lock.fly(seconds: number, view: (number, CFrame) -> CFrame, done: () -> ()): () -> ()
	local camera = workspace.CurrentCamera
	local progress, rate = 0, 1 / seconds
	local step: RBXScriptConnection
	local function finish()
		if land then
			land = nil
			step:Disconnect()
			camera.CameraType = Enum.CameraType.Custom
			Lock.spawnView()
			done()
		end
	end
	land = finish
	step = RunService.RenderStepped:Connect(function(dt)
		-- Roblox resets the type when the avatar appears. A long first frame must not skip the view.
		camera.CameraType = Enum.CameraType.Scriptable
		progress = math.min(1, progress + math.min(dt, 0.1) * rate)
		camera.CFrame = view(progress, (rest(camera)))
		if progress >= 1 then
			finish()
		end
	end)
	-- Hands the camera back even if a frame fails.
	task.delay(seconds + 3, finish)
	return function()
		rate = math.max(rate, 2)
	end
end

-- Turns the camera to the player's own face or back, for example right after changing clothes.
function Lock.show(front: boolean)
	local camera = workspace.CurrentCamera
	local character = localPlayer.Character
	local head = character and character:FindFirstChild("Head")
	if saved or not camera or not character or not head or not head:IsA("BasePart") then
		return
	end
	local ahead = character:GetPivot().LookVector
	local flat = Vector3.new(ahead.X, 0, ahead.Z)
	if flat.Magnitude < 0.01 then
		return
	end
	-- The camera scripts keep the direction and use their own zoom distance.
	local way = (if front then flat.Unit else -flat.Unit) + Vector3.new(0, 0.22, 0)
	local away = math.clamp((camera.CFrame.Position - head.Position).Magnitude, 8, 40)
	camera.CFrame = CFrame.lookAt(head.Position + way.Unit * away, head.Position)
end

return Lock
