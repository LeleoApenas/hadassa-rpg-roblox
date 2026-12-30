--!strict
-- Remotes.luau
-- Centraliza a criação (no servidor) e obtenção (no cliente) dos RemoteEvents do jogo.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Remotes = {}

local REMOTE_NAMES = {
	"RequestSwitchCharacter", -- Client -> Server (slotName: "Hadassa" | "Ozzy" | ...)
	"PartyUpdated",           -- Server -> Client (state table: activeId, members, inCombat, vetEquipped)
	"RequestAttack",          -- Client -> Server (actionType: "Basic" | "SkillQ" | "SkillE" | "Dash", aimPos: Vector3)
	"CombatFeedback",         -- Server -> Client (eventType: "Damage" | "Heal" | "Cooldown" | "SkillVFX" | "ToxicHit", payload)
	"DialogueShow",           -- Server -> Client (lines: {DialogueLine})
	"ObjectiveUpdate",        -- Server -> Client (title: string, subtitle: string, waypointPos: Vector3?)
	"ZoneChanged",            -- Server -> Client (zoneName: "Bedroom" | "Village")
	"MusicStateChanged",      -- Server -> Client (state: "Bedroom" | "VillageMist" | "Battle" | "VillagePurified")
	"PlaySFX",                -- Server -> Client (sfxName: string)
	"ShowWorldMap",           -- Server -> Client (unlockedRegions: {string})
}

function Remotes.GetFolder(): Folder
	local folder = ReplicatedStorage:FindFirstChild("Remotes")
	if not folder then
		if RunService:IsServer() then
			folder = Instance.new("Folder")
			folder.Name = "Remotes"
			folder.Parent = ReplicatedStorage
		else
			folder = ReplicatedStorage:WaitForChild("Remotes")
		end
	end

	if RunService:IsServer() then
		for _, name in ipairs(REMOTE_NAMES) do
			if not folder:FindFirstChild(name) then
				local re = Instance.new("RemoteEvent")
				re.Name = name
				re.Parent = folder
			end
		end
	end

	return folder :: Folder
end

function Remotes.Get(name: string): RemoteEvent
	local folder = Remotes.GetFolder()
	if RunService:IsServer() then
		local existing = folder:FindFirstChild(name)
		if existing then
			return existing :: RemoteEvent
		end
		local re = Instance.new("RemoteEvent")
		re.Name = name
		re.Parent = folder
		return re
	else
		return folder:WaitForChild(name) :: RemoteEvent
	end
end

return Remotes
