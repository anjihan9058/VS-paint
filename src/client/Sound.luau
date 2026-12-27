--!strict
-- Short cues from the sound files that ship with the Roblox client. A missing file stays silent.
local SoundService = game:GetService("SoundService")
local Sound = { enabled = true }

local cues: { [string]: { file: string, volume: number, speed: number } } = {
	click = { file = "clickfast.mp3", volume = 0.35, speed = 1.15 },
	count = { file = "electronicpingshort.mp3", volume = 0.3, speed = 0.9 },
	go = { file = "electronicpingshort.mp3", volume = 0.45, speed = 1.5 },
	hurry = { file = "switch.mp3", volume = 0.45, speed = 1.3 },
	fill = { file = "splat.mp3", volume = 0.3, speed = 1.3 },
	slide = { file = "swoosh.mp3", volume = 0.35, speed = 1 },
	snap = { file = "snap.mp3", volume = 0.6, speed = 1 },
	win = { file = "victory.mp3", volume = 0.35, speed = 1.1 },
	pop = { file = "button.mp3", volume = 0.4, speed = 1.5 },
}
local ready: { [string]: Sound } = {}

function Sound.play(name: string, pitch: number?)
	local cue = cues[name]
	if not Sound.enabled or not cue then
		return
	end
	local sound = ready[name]
	if not sound then
		sound = Instance.new("Sound")
		sound.Name = "HalfDraw_" .. name
		sound.SoundId = "rbxasset://sounds/" .. cue.file
		sound.Volume = cue.volume
		sound.Parent = SoundService
		ready[name] = sound
	end
	sound.PlaybackSpeed = cue.speed * (pitch or 1)
	sound.TimePosition = 0
	sound:Play()
end

return Sound
