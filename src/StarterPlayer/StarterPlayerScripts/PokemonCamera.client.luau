--!strict
-- PokemonCamera.client.luau
-- Câmera estilo Pokémon Sun & Moon revisada:
-- Snap instantâneo ao trocar de zona (sem atravessar o vazio), lerp suave ao trocar de personagem (↑/←),
-- clamp relativo a BedroomOrigin, câmera segura contra nil no boot e animação via Motor6D.Transform (zero jitter físico)!

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local sharedFolder = ReplicatedStorage:WaitForChild("Shared")
sharedFolder:WaitForChild("GameConfig")
sharedFolder:WaitForChild("Remotes")
local GameConfig = require(ReplicatedStorage.Shared.GameConfig)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local player = Players.LocalPlayer

local currentZone = "Bedroom"
local snapNextFrame = true
local shakeAmount = 0
local activeAccentColor = Color3.fromRGB(72, 210, 155)

type AttackAnimState = {
	StartTime: number,
	Duration: number,
	Style: string,
}
local attackAnims: { [string]: AttackAnimState } = {}

-- Anel luminoso sutil no chão indicando qual personagem está sob controle (Verde Hadassa / Vermelho Ozzy!)
local activeRing = Instance.new("Part")
activeRing.Name = "ActiveCharRing"
activeRing.Shape = Enum.PartType.Cylinder
activeRing.Size = Vector3.new(0.14, 3.5, 3.5)
activeRing.Color = activeAccentColor
activeRing.Material = Enum.Material.Neon
activeRing.Transparency = 0.42
activeRing.Anchored = true
activeRing.CanCollide = false
activeRing.CanQuery = false
activeRing.CanTouch = false
activeRing.Parent = workspace

-- Offsets estilo Pokémon Sun & Moon: levemente atrás (-Z) e elevado (+Y), olhando para +Z
local ZONE_OFFSETS = {
	Bedroom = Vector3.new(0, 14.0, -17.5),
	Village = Vector3.new(0, 16.5, -22.0),
}

local LOOK_AHEAD = {
	Bedroom = Vector3.new(0, 1.5, 2.5),
	Village = Vector3.new(0, 2.0, 5.5),
}

Remotes.Get("ZoneChanged").OnClientEvent:Connect(function(zoneName: string)
	if ZONE_OFFSETS[zoneName] then
		currentZone = zoneName
		snapNextFrame = true
	end
end)

Remotes.Get("PartyUpdated").OnClientEvent:Connect(function(state: any)
	if typeof(state) ~= "table" or typeof(state.Members) ~= "table" then return end
	for _, m in ipairs(state.Members) do
		if m.Id == state.ActiveId and typeof(m.AccentColor) == "Color3" then
			activeAccentColor = m.AccentColor
			activeRing.Color = activeAccentColor
			break
		end
	end
end)

Remotes.Get("CombatFeedback").OnClientEvent:Connect(function(eventType: string, payload: any)
	if eventType == "Damage" then
		shakeAmount = math.min(0.45, shakeAmount + 0.18)
	elseif eventType == "AttackAnim" and typeof(payload) == "table" and typeof(payload.CharId) == "string" then
		local style = if typeof(payload.Style) == "string" then payload.Style else "Basic"
		local dur = if style == "SkillQ" then 0.42 elseif style == "SkillE" then 0.36 else 0.22
		attackAnims[payload.CharId] = {
			StartTime = os.clock(),
			Duration = dur,
			Style = style,
		}
		if style == "SkillQ" then
			shakeAmount = math.min(0.48, shakeAmount + 0.22)
		end
	end
end)

local elapsed = 0
RunService:BindToRenderStep("HadassaRPG_PokemonCamera", Enum.RenderPriority.Camera.Value + 10, function(dt: number)
	elapsed += dt
	local now = os.clock()

	-- Animação procedural fofa + impulsos de ataque via Motor6D.Transform (zero jitter físico!)
	local partyFolder = workspace:FindFirstChild("PartyFolder")
	if partyFolder then
		for _, member in ipairs(partyFolder:GetChildren()) do
			local root = member:FindFirstChild("HumanoidRootPart") :: BasePart?
			local torso = member:FindFirstChild("Torso") :: BasePart?
			if root and root.Parent and torso then
				local motor = torso:FindFirstChild("RootTorsoMotor")
				if motor and motor:IsA("Motor6D") then
					local speed = Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z).Magnitude
					local baseCF: CFrame
					if speed > 1.5 then
						local bob = math.abs(math.sin(elapsed * 12)) * 0.28
						local tilt = math.sin(elapsed * 12) * math.rad(5)
						baseCF = CFrame.new(0, bob, 0) * CFrame.Angles(0, 0, tilt)
					else
						local breathe = math.sin(elapsed * 3.2) * 0.05
						baseCF = CFrame.new(0, breathe, 0)
					end

					local animCF = CFrame.identity
					local charId = member:GetAttribute("CharId") :: string?
					if charId then
						local anim = attackAnims[charId]
						if anim then
							local p = (now - anim.StartTime) / anim.Duration
							if p >= 1 then
								attackAnims[charId] = nil
							else
								local wave = math.sin(p * math.pi)
								if anim.Style == "Basic" then
									local twist = if charId == "Ozzy" then math.rad(26) * wave else math.rad(-12) * wave
									animCF = CFrame.new(0, wave * 0.18, -wave * 0.55) * CFrame.Angles(math.rad(-14) * wave, twist, 0)
								elseif anim.Style == "SkillQ" then
									if charId == "Ozzy" then
										animCF = CFrame.new(0, wave * 0.95, 0) * CFrame.Angles(math.rad(-10) * wave, math.rad(360 * p), 0)
									else
										animCF = CFrame.new(0, wave * 0.85, 0) * CFrame.Angles(math.rad(-16) * wave, 0, math.sin(p * math.pi * 2) * math.rad(10))
									end
								elseif anim.Style == "SkillE" then
									animCF = CFrame.new(0, wave * 0.65, 0) * CFrame.Angles(math.rad(12) * wave, 0, 0)
								end
							end
						end
					end

					motor.Transform = baseCF * animCF
				end
			end
		end
	end

	local camera = workspace.CurrentCamera
	if not camera then return end

	local char = player.Character
	if not char or not char.Parent then
		activeRing.Transparency = 1
		return
	end
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root or not root.Parent then
		activeRing.Transparency = 1
		return
	end

	-- Atualiza anel indicador do personagem ativo no chão (acima da BlobShadow em -2.52 para zero z-fighting!)
	local pulseDiameter = 3.45 + math.sin(elapsed * 4.5) * 0.22
	activeRing.Size = Vector3.new(0.12, pulseDiameter, pulseDiameter)
	activeRing.Transparency = 0.42
	activeRing.CFrame = CFrame.new(root.Position.X, root.Position.Y - 2.44, root.Position.Z) * CFrame.Angles(0, 0, math.rad(90))

	if camera.CameraType ~= Enum.CameraType.Scriptable then
		camera.CameraType = Enum.CameraType.Scriptable
		camera.FieldOfView = 54
	end

	local offset = ZONE_OFFSETS[currentZone] or ZONE_OFFSETS.Village
	local lookBias = LOOK_AHEAD[currentZone] or LOOK_AHEAD.Village

	local desiredPos = root.Position + offset
	local desiredLook = root.Position + lookBias

	-- Clamp relativo ao BedroomOrigin para nunca sair do enquadramento aconchegante do quarto
	if currentZone == "Bedroom" then
		local origin = GameConfig.Positions.BedroomOrigin
		desiredPos = Vector3.new(
			math.clamp(desiredPos.X, origin.X - 8, origin.X + 8),
			desiredPos.Y,
			math.clamp(desiredPos.Z, origin.Z - 23, origin.Z + 2)
		)
	end

	if shakeAmount > 0.01 then
		desiredPos += Vector3.new((math.random() - 0.5) * shakeAmount, (math.random() - 0.5) * shakeAmount, 0)
		shakeAmount = math.max(0, shakeAmount - dt * 2.4)
	end

	local targetCF = CFrame.lookAt(desiredPos, desiredLook)
	if snapNextFrame then
		camera.CFrame = targetCF
		snapNextFrame = false
	else
		local alpha = math.clamp(dt * 8.0, 0, 1)
		camera.CFrame = camera.CFrame:Lerp(targetCF, alpha)
	end
end)
