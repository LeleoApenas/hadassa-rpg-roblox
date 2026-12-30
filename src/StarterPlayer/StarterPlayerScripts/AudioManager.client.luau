--!strict
-- AudioManager.client.luau
-- Revisado:
-- - 4 faixas de OST com crossfade suave e cancelamento limpo de Tween ao clicar em Mudo!
-- - Fim da sobreposição musical: OzzySolo e Victory usam floreios musicais (arpejos/acordes) sem duplicar a BGM!
-- - Passos adaptativos (madeira no quarto vs. neve na vila) apenas quando o personagem está no chão (sem passos no ar)!

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local sharedFolder = ReplicatedStorage:WaitForChild("Shared")
sharedFolder:WaitForChild("Remotes")
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local player = Players.LocalPlayer

-- IDs configuráveis (troque pelos seus favoritos na Creator Store → Audio do Roblox Studio se quiser!)
local MUSIC_IDS: { [string]: { Id: string, Volume: number } } = {
	Bedroom = { Id = "rbxassetid://1848354536", Volume = 0.26 },
	VillageMist = { Id = "rbxassetid://1837879082", Volume = 0.28 },
	Battle = { Id = "rbxassetid://1838667756", Volume = 0.36 },
	VillagePurified = { Id = "rbxassetid://1845756489", Volume = 0.30 },
}

-- SFX curtos (sem reutilizar músicas inteiras de BGM por cima da própria trilha!)
local SFX_IDS: { [string]: { Id: string, Volume: number, Pitch: number? } } = {
	DoorBell = { Id = "rbxassetid://9114222045", Volume = 0.48, Pitch = 1.1 },
	Transform = { Id = "rbxassetid://9114224721", Volume = 0.58, Pitch = 1.0 },
	SwitchChar = { Id = "rbxassetid://9114221580", Volume = 0.40, Pitch = 1.28 },
	CatMeow = { Id = "rbxassetid://9113870065", Volume = 0.52, Pitch = 1.15 },
	Heal = { Id = "rbxassetid://9114224721", Volume = 0.46, Pitch = 1.32 },
	Hit = { Id = "rbxassetid://9114221580", Volume = 0.30, Pitch = 0.92 },
	Dash = { Id = "rbxassetid://9114221580", Volume = 0.36, Pitch = 1.55 },
	HadassaBasic = { Id = "rbxassetid://9114224721", Volume = 0.30, Pitch = 1.65 },
	OzzyBasic = { Id = "rbxassetid://9114222045", Volume = 0.34, Pitch = 0.78 },
	HadassaPulse = { Id = "rbxassetid://9114224721", Volume = 0.52, Pitch = 1.15 },
	StepWood = { Id = "rbxassetid://9114221580", Volume = 0.14, Pitch = 0.72 },
	StepSnow = { Id = "rbxassetid://9114221580", Volume = 0.16, Pitch = 1.35 },
}

-- Sequências musicais rápidas (Solo Natalino, Acorde Protetor e fanfarra de vitória) sem conflitar com a BGM!
local SFX_SEQUENCES: { [string]: { { Id: string, Volume: number, Pitch: number, Delay: number } } } = {
	OzzySolo = {
		{ Id = "rbxassetid://9114222045", Volume = 0.45, Pitch = 0.92, Delay = 0.00 },
		{ Id = "rbxassetid://9114224721", Volume = 0.50, Pitch = 1.15, Delay = 0.08 },
		{ Id = "rbxassetid://9114222045", Volume = 0.52, Pitch = 1.38, Delay = 0.16 },
	},
	OzzyShield = {
		{ Id = "rbxassetid://9114222045", Volume = 0.45, Pitch = 0.85, Delay = 0.00 },
		{ Id = "rbxassetid://9114222045", Volume = 0.48, Pitch = 1.20, Delay = 0.09 },
	},
	Victory = {
		{ Id = "rbxassetid://9114224721", Volume = 0.48, Pitch = 1.00, Delay = 0.00 },
		{ Id = "rbxassetid://9114222045", Volume = 0.52, Pitch = 1.25, Delay = 0.12 },
		{ Id = "rbxassetid://9114224721", Volume = 0.56, Pitch = 1.50, Delay = 0.24 },
	},
}

local musicFolder = Instance.new("Folder")
musicFolder.Name = "HadassaRPG_Audio"
musicFolder.Parent = SoundService

local currentTrack: Sound? = nil
local currentFadeTween: Tween? = nil
local currentState = ""
local currentZone = "Bedroom"

local function isMuted(): boolean
	return player:GetAttribute("AudioMuted") == true
end

local function crossfadeTo(stateName: string)
	if currentState == stateName then return end
	local cfg = MUSIC_IDS[stateName]
	if not cfg then return end
	currentState = stateName

	if currentFadeTween then
		currentFadeTween:Cancel()
		currentFadeTween = nil
	end

	if currentTrack then
		local oldTrack = currentTrack
		local fadeOut = TweenService:Create(oldTrack, TweenInfo.new(1.2), { Volume = 0 })
		fadeOut:Play()
		fadeOut.Completed:Connect(function()
			oldTrack:Stop()
			oldTrack:Destroy()
		end)
	end

	local s = Instance.new("Sound")
	s.Name = "OST_" .. stateName
	s.SoundId = cfg.Id
	s.Looped = true
	s.Volume = 0
	s.Parent = musicFolder
	pcall(function()
		s:Play()
	end)
	local targetVol = if isMuted() then 0 else cfg.Volume
	local fadeIn = TweenService:Create(s, TweenInfo.new(1.4), { Volume = targetVol })
	currentFadeTween = fadeIn
	fadeIn:Play()
	currentTrack = s
end

local function spawnRawSound(id: string, volume: number, pitch: number)
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = volume
	s.PlaybackSpeed = pitch
	s.Parent = musicFolder
	pcall(function()
		s:Play()
	end)
	s.Ended:Connect(function()
		if s.Parent then s:Destroy() end
	end)
	task.delay(3, function()
		if s.Parent then s:Destroy() end
	end)
end

local function playOneShot(sfxName: string)
	if isMuted() then return end

	local seq = SFX_SEQUENCES[sfxName]
	if seq then
		for _, note in ipairs(seq) do
			if note.Delay > 0 then
				task.delay(note.Delay, function()
					if not isMuted() then
						spawnRawSound(note.Id, note.Volume, note.Pitch)
					end
				end)
			else
				spawnRawSound(note.Id, note.Volume, note.Pitch)
			end
		end
		return
	end

	local cfg = SFX_IDS[sfxName]
	if not cfg then return end
	spawnRawSound(cfg.Id, cfg.Volume, cfg.Pitch or 1)
end

player:GetAttributeChangedSignal("AudioMuted"):Connect(function()
	if currentFadeTween then
		currentFadeTween:Cancel()
		currentFadeTween = nil
	end
	if currentTrack and MUSIC_IDS[currentState] then
		currentTrack.Volume = if isMuted() then 0 else MUSIC_IDS[currentState].Volume
	end
end)

Remotes.Get("ZoneChanged").OnClientEvent:Connect(function(zoneName: string)
	currentZone = zoneName
end)

Remotes.Get("MusicStateChanged").OnClientEvent:Connect(crossfadeTo)
Remotes.Get("PlaySFX").OnClientEvent:Connect(playOneShot)

Remotes.Get("CombatFeedback").OnClientEvent:Connect(function(eventType: string)
	if eventType == "Heal" then
		playOneShot("Heal")
	elseif eventType == "Damage" then
		playOneShot("Hit")
	end
end)

local lastActiveId = ""
Remotes.Get("PartyUpdated").OnClientEvent:Connect(function(state: any)
	if lastActiveId ~= "" and state.ActiveId ~= lastActiveId then
		playOneShot("SwitchChar")
	end
	lastActiveId = state.ActiveId
end)

-- Passos adaptativos suaves (apenas quando no chão e andando normalmente — sem passos no ar ou no dash!)
local stepTimer = 0
RunService.Heartbeat:Connect(function(dt: number)
	local char = player.Character
	local root = if char then char:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
	local hum = if char then char:FindFirstChildOfClass("Humanoid") else nil
	if not root or not hum then return end

	local isGrounded = hum.FloorMaterial ~= Enum.Material.Air
	local horizSpeed = Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z).Magnitude
	if isGrounded and horizSpeed > 3.5 and horizSpeed < 38 then
		stepTimer += dt
		if stepTimer >= 0.34 then
			stepTimer = 0
			playOneShot(if currentZone == "Bedroom" then "StepWood" else "StepSnow")
		end
	else
		stepTimer = 0.25
	end
end)
