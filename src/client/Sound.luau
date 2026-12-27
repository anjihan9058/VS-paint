--!strict
-- Short cues from the sound files that ship with the Roblox client. A missing file stays silent.
-- Music comes from the APM library that Roblox licenses for every experience.
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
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

local tracks: { [string]: { id: string, volume: number } } = {
	plaza = { id = "rbxassetid://9038622067", volume = 0.16 },
	drawing = { id = "rbxassetid://9047837288", volume = 0.12 },
}
local playing: { [string]: Sound } = {}
local current: string? = nil

-- Fade to a track, or to silence with nil.
function Sound.music(name: string?)
	if name == current then
		return
	end
	current = name
	for key, sound in pairs(playing) do
		if key ~= name then
			TweenService:Create(sound, TweenInfo.new(0.8), { Volume = 0 }):Play()
		end
	end
	if not name then
		return
	end
	local track = tracks[name]
	local sound = playing[name]
	if not sound then
		sound = Instance.new("Sound")
		sound.Name = "HalfDrawMusic_" .. name
		sound.SoundId = track.id
		sound.Looped = true
		sound.Volume = 0
		sound.Parent = SoundService
		playing[name] = sound
	end
	if name == "drawing" then
		sound.TimePosition = 0
	end
	sound:Play()
	TweenService:Create(sound, TweenInfo.new(1.2), { Volume = track.volume }):Play()
end

return Sound
