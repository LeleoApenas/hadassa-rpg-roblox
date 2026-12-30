--!strict
-- PartyManager.luau
-- Revisado e Blindado:
-- - Troca de personagem 100% compatível com PlayerCharacterDestroyBehavior do Roblox (recria o aliado de forma transparente no mesmo CFrame/HP!)
-- - Estados Dead/Ragdoll/FallingDown desabilitados + CollisionGroup "PartyMembers" (aliados nunca empurram um ao outro!)
-- - Watchdog de auto-recuperação: nenhum membro pode sumir, morrer ou cair no vazio!
-- - TeleportParty zera velocidade/MoveTo, EquipVetOutfit protege Destroy com pcall e SyncParty garante HUD/áudio sincronizados no boot!

local Debris = game:GetService("Debris")
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local GameConfig = require(ReplicatedStorage.Shared.GameConfig)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local PartyManager = {}

local PARTY_COLLISION_GROUP = "PartyMembers"

type MemberState = {
	Id: string,
	Model: Model,
	Humanoid: Humanoid,
	Root: BasePart,
	HP: number,
	MaxHP: number,
	LastAIAttack: number,
	LastAISkillQ: number,
	InvulnUntil: number,
}

type PlayerParty = {
	Player: Player,
	ActiveId: string,
	Order: { string },
	Members: { [string]: MemberState },
	InCombat: boolean,
	VetOutfitEquipped: boolean,
	IsSwitching: boolean,
	LastSwitchTime: number,
	LastSafePosition: Vector3,
	ShieldUntil: number,
	CleanseUntil: number,
	SpeedBoostUntil: number,
	SpeedBoostMult: number,
}

local playerParties: { [Player]: PlayerParty } = {}
local combatBasicCallback: ((Player, string, Vector3) -> ())? = nil
local combatSkillQCallback: ((Player, string) -> ())? = nil
local combatStateCallback: ((Player, boolean) -> ())? = nil

local function getPartyFolder(): Folder
	local folder = workspace:FindFirstChild("PartyFolder")
	if folder and folder:IsA("Folder") then
		return folder
	end
	local created = Instance.new("Folder")
	created.Name = "PartyFolder"
	created.Parent = workspace
	return created
end

local function applyPartyCollisionGroup(part: BasePart)
	pcall(function()
		part.CollisionGroup = PARTY_COLLISION_GROUP
	end)
end

local function weld(part0: BasePart, part1: BasePart, c0: CFrame)
	local w = Instance.new("Weld")
	w.Part0 = part0
	w.Part1 = part1
	w.C0 = c0
	w.Parent = part1
end

local function motor6D(name: string, part0: BasePart, part1: BasePart, c0: CFrame): Motor6D
	local m = Instance.new("Motor6D")
	m.Name = name
	m.Part0 = part0
	m.Part1 = part1
	m.C0 = c0
	m.Parent = part1
	return m
end

local function makeVisualPart(name: string, size: Vector3, color: Color3, parent: Instance, shape: Enum.PartType?, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Shape = shape or Enum.PartType.Block
	p.Material = material or Enum.Material.SmoothPlastic
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	applyPartyCollisionGroup(p)
	p.Parent = parent
	return p
end

local function createStylizedModel(charId: string, spawnCF: CFrame, vetOutfit: boolean): (Model, Humanoid, BasePart)
	local cfg = GameConfig.Characters[charId]
	local model = Instance.new("Model")
	model.Name = "Party_" .. charId
	model:SetAttribute("CharId", charId)
	pcall(function()
		model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	end)

	-- Garante altura segura acima do piso e postura perfeitamente reta (somente yaw)
	local safePos = Vector3.new(spawnCF.Position.X, math.max(spawnCF.Position.Y, 3.6), spawnCF.Position.Z)
	local _, yaw, _ = spawnCF:ToOrientation()
	local safeCF = CFrame.new(safePos) * CFrame.Angles(0, yaw, 0)

	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = Vector3.new(2, 2, 1.2)
	root.Transparency = 1
	root.CanCollide = false
	root.CFrame = safeCF
	applyPartyCollisionGroup(root)
	root.Parent = model

	-- Sombra circular coladinha ao chão (HipHeight = 1.6 + metade do root 1.0 = 2.6 studs abaixo do centro)
	local shadow = makeVisualPart("BlobShadow", Vector3.new(0.1, 2.7, 2.7), Color3.fromRGB(20, 25, 22), model, Enum.PartType.Cylinder)
	shadow.Transparency = 0.52
	weld(root, shadow, CFrame.new(0, -2.52, 0) * CFrame.Angles(0, 0, math.rad(90)))

	-- Torso e Head (no CollisionGroup PartyMembers para nunca empurrarem aliados!)
	local torso = makeVisualPart("Torso", Vector3.new(1.5, 1.8, 1.0), Color3.new(1, 1, 1), model)
	local head = makeVisualPart("Head", Vector3.new(1.8, 1.8, 1.8), Color3.new(1, 1, 1), model, Enum.PartType.Ball)

	if charId == "Hadassa" then
		-- Hadassa Meio Chibi: pernas/botas, saia, blusa/jaleco vet, poção brilhante, cabelo castanho escuro e olhos verdes!
		torso.Size = Vector3.new(1.55, 1.75, 1.0)
		torso.Color = if vetOutfit then Color3.fromRGB(248, 252, 250) else Color3.fromRGB(72, 195, 138)
		motor6D("RootTorsoMotor", root, torso, CFrame.new(0, -0.35, 0))

		-- Saia plissada escura
		local skirt = makeVisualPart("Skirt", Vector3.new(1.85, 0.7, 1.35), Color3.fromRGB(48, 52, 60), model)
		weld(torso, skirt, CFrame.new(0, -0.95, 0))

		-- Perninhas + Botas aventureiras marrons
		for _, side in ipairs({ -0.4, 0.4 }) do
			local leg = makeVisualPart("Leg", Vector3.new(0.48, 1.0, 0.5), Color3.fromRGB(245, 218, 198), model)
			weld(torso, leg, CFrame.new(side, -1.55, 0))
			local boot = makeVisualPart("Boot", Vector3.new(0.56, 0.75, 0.72), Color3.fromRGB(122, 76, 46), model)
			weld(leg, boot, CFrame.new(0, -0.45, -0.06))
		end

		-- Rosto delicado + olhos verdes expressivos
		head.Size = Vector3.new(1.9, 1.9, 1.9)
		head.Color = Color3.fromRGB(248, 218, 198)
		weld(torso, head, CFrame.new(0, 1.75, 0))

		for _, side in ipairs({ -0.36, 0.36 }) do
			local eye = makeVisualPart("Eye", Vector3.new(0.28, 0.32, 0.16), Color3.fromRGB(85, 145, 88), model, Enum.PartType.Ball)
			weld(head, eye, CFrame.new(side, 0.05, -0.88))
		end

		-- Cabelo castanho escuro ondulado
		local hairBack = makeVisualPart("HairDarkBrown", Vector3.new(2.15, 2.7, 1.15), Color3.fromRGB(62, 40, 30), model)
		weld(head, hairBack, CFrame.new(0, -0.45, 0.55))
		local hairTop = makeVisualPart("HairTop", Vector3.new(2.05, 1.5, 2.05), Color3.fromRGB(62, 40, 30), model, Enum.PartType.Ball)
		weld(head, hairTop, CFrame.new(0, 0.42, 0.1))

		-- Traje Veterinária Aventureira: detalhes verde-menta + estetoscópio + frasco de poção brilhante!
		if vetOutfit then
			local trim = makeVisualPart("VetTrim", Vector3.new(1.68, 0.3, 1.12), Color3.fromRGB(78, 215, 175), model)
			weld(torso, trim, CFrame.new(0, -0.7, 0))
			local steth = makeVisualPart("Stethoscope", Vector3.new(1.35, 0.25, 1.25), Color3.fromRGB(58, 195, 170), model)
			weld(torso, steth, CFrame.new(0, 0.8, 0))
			local potion = makeVisualPart("HealingPotion", Vector3.new(0.55, 0.55, 0.55), Color3.fromRGB(85, 245, 215), model, Enum.PartType.Ball, Enum.Material.Neon)
			weld(torso, potion, CFrame.new(-0.85, -0.65, -0.35))
		end
	else
		-- Ozzy Osbourne Natalino Gatorino: gato preto esguio, patas apoiadas no chão, rabo, orelhas grandes, olhos âmbar e coleira verde-limão!
		torso.Size = Vector3.new(1.18, 1.38, 0.95)
		torso.Color = Color3.fromRGB(28, 28, 34)
		motor6D("RootTorsoMotor", root, torso, CFrame.new(0, -0.85, 0))

		-- Patinhas fofas alinhadas com a sombra/chão
		for _, side in ipairs({ -0.34, 0.34 }) do
			local paw = makeVisualPart("Paw", Vector3.new(0.42, 0.85, 0.5), Color3.fromRGB(28, 28, 34), model)
			weld(torso, paw, CFrame.new(side, -1.25, 0))
		end

		-- Rabo curvado fofo
		local tail = makeVisualPart("Tail", Vector3.new(0.32, 1.4, 0.32), Color3.fromRGB(28, 28, 34), model)
		weld(torso, tail, CFrame.new(0, -0.35, 0.72) * CFrame.Angles(math.rad(-42), 0, 0))

		head.Size = Vector3.new(1.62, 1.52, 1.52)
		head.Color = Color3.fromRGB(28, 28, 34)
		weld(torso, head, CFrame.new(0, 1.38, 0))

		for _, side in ipairs({ -1, 1 }) do
			local ear = Instance.new("WedgePart")
			ear.Name = "CatEar"
			ear.Size = Vector3.new(0.42, 0.92, 0.48)
			ear.Color = Color3.fromRGB(28, 28, 34)
			ear.CanCollide = false
			ear.CanQuery = false
			ear.CanTouch = false
			ear.Massless = true
			applyPartyCollisionGroup(ear)
			ear.Parent = model
			weld(head, ear, CFrame.new(side * 0.5, 0.84, 0) * CFrame.Angles(0, 0, math.rad(-side * 15)))

			local eye = makeVisualPart("CatEye", Vector3.new(0.34, 0.34, 0.18), Color3.fromRGB(205, 225, 75), model, Enum.PartType.Ball, Enum.Material.Neon)
			weld(head, eye, CFrame.new(side * 0.35, 0.1, -0.7))
		end

		local nose = makeVisualPart("Nose", Vector3.new(0.22, 0.16, 0.16), Color3.fromRGB(165, 95, 105), model, Enum.PartType.Ball)
		weld(head, nose, CFrame.new(0, -0.1, -0.75))

		-- Coleira listrada verde-limão
		local collar = makeVisualPart("LimeCollar", Vector3.new(1.28, 0.24, 1.08), Color3.fromRGB(150, 235, 60), model)
		weld(torso, collar, CFrame.new(0, 0.68, 0))

		if vetOutfit then
			-- Gorro Natalino com borda branca + pom-pom!
			local brim = makeVisualPart("HatBrim", Vector3.new(1.3, 0.32, 1.3), Color3.fromRGB(250, 250, 252), model)
			weld(head, brim, CFrame.new(-0.18, 0.72, 0) * CFrame.Angles(0, 0, math.rad(16)))
			local hat = makeVisualPart("SantaHat", Vector3.new(0.95, 0.85, 0.95), Color3.fromRGB(220, 35, 45), model)
			weld(brim, hat, CFrame.new(-0.08, 0.5, 0))
			local pom = makeVisualPart("HatPom", Vector3.new(0.42, 0.42, 0.42), Color3.fromRGB(255, 255, 255), model, Enum.PartType.Ball)
			weld(hat, pom, CFrame.new(-0.52, 0.35, 0))

			-- Guitarra-machado vermelha (estilo Marceline!)
			local axeBody = makeVisualPart("MarcelineAxeGuitar", Vector3.new(1.65, 1.25, 0.22), Color3.fromRGB(215, 28, 38), model)
			weld(torso, axeBody, CFrame.new(0.25, -0.1, -0.72) * CFrame.Angles(0, 0, math.rad(-32)))
			local bladeEdge = makeVisualPart("AxeBladeEdge", Vector3.new(1.78, 0.22, 0.26), Color3.fromRGB(210, 218, 226), model)
			weld(axeBody, bladeEdge, CFrame.new(0, -0.58, 0))
			local axeNeck = makeVisualPart("GuitarNeck", Vector3.new(2.25, 0.24, 0.18), Color3.fromRGB(40, 35, 38), model)
			weld(axeBody, axeNeck, CFrame.new(1.42, 0, 0))
		end
	end

	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(110, 26)
	bb.StudsOffset = Vector3.new(0, 2.5, 0)
	bb.AlwaysOnTop = true
	bb.Parent = head

	local nameLbl = Instance.new("TextLabel")
	nameLbl.Size = UDim2.fromScale(1, 1)
	nameLbl.BackgroundTransparency = 1
	nameLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	nameLbl.TextStrokeTransparency = 0.35
	nameLbl.Font = Enum.Font.FredokaOne
	nameLbl.TextScaled = true
	nameLbl.Text = cfg.DisplayName
	nameLbl.Parent = bb

	local hum = Instance.new("Humanoid")
	hum.RigType = Enum.HumanoidRigType.R6
	hum.MaxHealth = cfg.MaxHP
	hum.Health = cfg.MaxHP
	hum.WalkSpeed = cfg.WalkSpeed
	hum.HipHeight = 1.6
	hum.AutoRotate = true
	hum.RequiresNeck = false
	hum.BreakJointsOnDeath = false
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.Parent = model

	-- Impede morte acidental, queda em ragdoll ou tropeço físico no servidor!
	hum:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
	hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
	hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)

	model.PrimaryPart = root
	return model, hum, root
end

local function isMemberIntact(m: MemberState?): boolean
	if not m then return false end
	if not m.Model or not m.Model.Parent then return false end
	if not m.Root or not m.Root.Parent then return false end
	if not m.Humanoid or not m.Humanoid.Parent then return false end
	if m.Humanoid.Health <= 0 then return false end
	if m.Root.Position.Y < -30 then return false end
	return true
end

local function rebuildMemberRig(party: PlayerParty, m: MemberState, spawnCF: CFrame, owner: Player?)
	local oldModel = m.Model
	local folder = getPartyFolder()
	local freshModel, freshHum, freshRoot = createStylizedModel(m.Id, spawnCF, party.VetOutfitEquipped)
	m.HP = math.clamp(m.HP, 1, m.MaxHP)
	freshHum.Health = m.HP
	freshModel.Parent = folder

	m.Model = freshModel
	m.Humanoid = freshHum
	m.Root = freshRoot

	pcall(function()
		freshRoot:SetNetworkOwner(owner)
	end)

	if oldModel and oldModel ~= freshModel and oldModel ~= party.Player.Character then
		pcall(function()
			oldModel:Destroy()
		end)
	end
end

local function syncMemberBuffVisuals(party: PlayerParty)
	local now = os.clock()
	local shielded = now < party.ShieldUntil
	local speedMult = if now < party.SpeedBoostUntil then party.SpeedBoostMult else 1.0

	for _, id in ipairs(party.Order) do
		local m = party.Members[id]
		if isMemberIntact(m) then
			local cfg = GameConfig.Characters[id]
			m.Humanoid.WalkSpeed = cfg.WalkSpeed * speedMult

			local existingHalo = m.Model:FindFirstChild("ShieldHalo")
			if shielded then
				if not existingHalo then
					local halo = makeVisualPart("ShieldHalo", Vector3.new(0.22, 3.9, 3.9), Color3.fromRGB(255, 110, 120), m.Model, Enum.PartType.Cylinder, Enum.Material.Neon)
					halo.Transparency = 0.48
					weld(m.Root, halo, CFrame.new(0, -1.8, 0) * CFrame.Angles(0, 0, math.rad(90)))
				end
			elseif existingHalo then
				existingHalo:Destroy()
			end
		end
	end
end

local function broadcastParty(party: PlayerParty)
	local now = os.clock()
	local payload = {
		ActiveId = party.ActiveId,
		InCombat = party.InCombat,
		VetOutfitEquipped = party.VetOutfitEquipped,
		ShieldRemaining = math.max(0, party.ShieldUntil - now),
		CleanseRemaining = math.max(0, party.CleanseUntil - now),
		SpeedRemaining = math.max(0, party.SpeedBoostUntil - now),
		Members = {},
	}
	for _, id in ipairs(party.Order) do
		local m = party.Members[id]
		if m then
			local cfg = GameConfig.Characters[id]
			local dmgCfg = GameConfig.DamageTypes[cfg.DamageType]
			table.insert(payload.Members, {
				Id = id,
				DisplayName = cfg.DisplayName,
				Icon = cfg.Icon or "✨",
				Role = cfg.Role,
				SlotKey = cfg.SlotKey,
				BasicName = cfg.BasicName or "Atacar",
				SkillQName = cfg.SkillQName,
				SkillEName = cfg.SkillEName,
				DamageColor = if dmgCfg then dmgCfg.Color else cfg.AccentColor,
				HP = math.floor(m.HP),
				MaxHP = m.MaxHP,
				AccentColor = cfg.AccentColor,
			})
		end
	end
	Remotes.Get("PartyUpdated"):FireClient(party.Player, payload)
end

function PartyManager.SyncParty(player: Player)
	local party = playerParties[player]
	if party then
		broadcastParty(party)
	end
end

function PartyManager.ApplyShield(player: Player, duration: number)
	local party = playerParties[player]
	if not party or duration <= 0 then return end
	party.ShieldUntil = math.max(party.ShieldUntil, os.clock() + duration)
	syncMemberBuffVisuals(party)
	broadcastParty(party)
end

function PartyManager.ApplyCleanse(player: Player, duration: number)
	local party = playerParties[player]
	if not party or duration <= 0 then return end
	party.CleanseUntil = math.max(party.CleanseUntil, os.clock() + duration)
	broadcastParty(party)
end

function PartyManager.ApplySpeedBoost(player: Player, duration: number, mult: number)
	local party = playerParties[player]
	if not party or duration <= 0 then return end
	party.SpeedBoostUntil = math.max(party.SpeedBoostUntil, os.clock() + duration)
	party.SpeedBoostMult = mult
	syncMemberBuffVisuals(party)
	broadcastParty(party)
end

function PartyManager.IsToxicImmune(player: Player): boolean
	local party = playerParties[player]
	if not party then return false end
	return os.clock() < party.CleanseUntil
end

function PartyManager.SetCombatCallbacks(
	basicFn: (Player, string, Vector3) -> (),
	skillQFn: (Player, string) -> (),
	stateFn: ((Player, boolean) -> ())?
)
	combatBasicCallback = basicFn
	combatSkillQCallback = skillQFn
	combatStateCallback = stateFn
end

function PartyManager.GetParty(player: Player): PlayerParty?
	return playerParties[player]
end

function PartyManager.GetActiveMember(player: Player): MemberState?
	local party = playerParties[player]
	if not party then return nil end
	local m = party.Members[party.ActiveId]
	if not isMemberIntact(m) then return nil end
	return m
end

function PartyManager.SetInvulnerable(player: Player, duration: number)
	local active = PartyManager.GetActiveMember(player)
	if active then
		active.InvulnUntil = os.clock() + duration
	end
end

function PartyManager.TeleportParty(player: Player, targetPos: Vector3)
	local party = playerParties[player]
	if not party then return end
	party.LastSafePosition = targetPos

	-- Garante que o piso de destino já esteja carregado no cliente mesmo se StreamingEnabled estiver ativo!
	if workspace.StreamingEnabled then
		pcall(function()
			player:RequestStreamAroundAsync(targetPos, 2.5)
		end)
	end

	for idx, id in ipairs(party.Order) do
		local m = party.Members[id]
		if m then
			local dest = targetPos + Vector3.new((idx - 1) * 3.5, 0, -(idx - 1) * 2.5)
			if not isMemberIntact(m) then
				rebuildMemberRig(party, m, CFrame.new(dest), if id == party.ActiveId then player else nil)
				if id == party.ActiveId then
					player.Character = m.Model
					pcall(function()
						m.Root:SetNetworkOwner(player)
					end)
				end
			else
				m.Humanoid:Move(Vector3.zero)
				m.Humanoid:MoveTo(dest)
				m.Root.AssemblyLinearVelocity = Vector3.zero
				m.Root.AssemblyAngularVelocity = Vector3.zero
				m.Model:PivotTo(CFrame.new(dest))
			end
		end
	end
end

function PartyManager.EquipVetOutfit(player: Player)
	local party = playerParties[player]
	if not party or party.VetOutfitEquipped then return end
	party.VetOutfitEquipped = true
	party.IsSwitching = true

	local folder = getPartyFolder()
	local oldModels: { Model } = {}

	for idx, id in ipairs(party.Order) do
		local m = party.Members[id]
		if m then
			local cf = if isMemberIntact(m)
				then m.Root.CFrame
				else CFrame.new(party.LastSafePosition + Vector3.new((idx - 1) * 3.5, 0, -(idx - 1) * 2.5))
			local hp = math.max(1, m.HP)
			local newModel, newHum, newRoot = createStylizedModel(id, cf, true)
			newHum.Health = hp
			newModel.Parent = folder

			if m.Model then
				table.insert(oldModels, m.Model)
			end
			m.Model = newModel
			m.Humanoid = newHum
			m.Root = newRoot
			m.HP = hp

			-- Brilho mágico de transformação (limpo automaticamente pelo Debris!)
			local spark = Instance.new("ParticleEmitter")
			spark.Color = ColorSequence.new(Color3.fromRGB(95, 245, 175), Color3.fromRGB(255, 235, 120))
			spark.Rate = 0
			spark.Speed = NumberRange.new(6, 12)
			spark.Lifetime = NumberRange.new(0.5, 0.9)
			spark.Parent = newRoot
			spark:Emit(40)
			Debris:AddItem(spark, 2.0)
		end
	end

	-- Reatribui o Character ANTES de limpar os modelos antigos (evita flicker de câmera!)
	local active = party.Members[party.ActiveId]
	if active and isMemberIntact(active) then
		player.Character = active.Model
		pcall(function()
			active.Root:SetNetworkOwner(player)
		end)
	end
	for _, id in ipairs(party.Order) do
		if id ~= party.ActiveId then
			local ally = party.Members[id]
			if ally and isMemberIntact(ally) then
				pcall(function()
					ally.Root:SetNetworkOwner(nil)
				end)
			end
		end
	end

	for _, oldModel in ipairs(oldModels) do
		pcall(function()
			if oldModel and oldModel.Parent then
				oldModel:Destroy()
			end
		end)
	end

	party.IsSwitching = false
	broadcastParty(party)
end

function PartyManager.SwitchTo(player: Player, targetId: string, forceReassign: boolean?)
	local party = playerParties[player]
	if not party or party.IsSwitching then return end
	if not forceReassign and party.ActiveId == targetId then return end

	local now = os.clock()
	if not forceReassign and now - party.LastSwitchTime < 0.15 then return end

	local target = party.Members[targetId]
	if not target or target.HP <= 0 then return end

	party.IsSwitching = true
	party.LastSwitchTime = now

	local prev = party.Members[party.ActiveId]
	local isSwap = (prev ~= nil and prev.Id ~= targetId)

	-- Salva posição e estado do personagem anterior ANTES de trocar player.Character
	-- (No Roblox atual, trocar player.Character destrói automaticamente o modelo anterior via PlayerCharacterDestroyBehavior!)
	local prevCF: CFrame? = nil
	local prevOldModel: Model? = nil
	if isSwap and prev then
		prevOldModel = prev.Model
		if isMemberIntact(prev) then
			prevCF = prev.Root.CFrame
			prev.Humanoid:Move(Vector3.zero)
			prev.Humanoid:MoveTo(prev.Root.Position)
		else
			prevCF = CFrame.new(party.LastSafePosition + Vector3.new(3, 0, -2))
		end
	end

	-- Garante que o personagem de destino esteja vivo e íntegro no mapa antes de assumir o controle
	if not isMemberIntact(target) then
		local fallbackPos = if prevCF then prevCF.Position + Vector3.new(3.2, 0, -2.0) else party.LastSafePosition
		rebuildMemberRig(party, target, CFrame.new(fallbackPos), player)
	else
		target.Humanoid:Move(Vector3.zero)
		target.Humanoid:MoveTo(target.Root.Position)
		target.Root.AssemblyLinearVelocity = Vector3.zero
		target.Root.AssemblyAngularVelocity = Vector3.zero
	end

	-- Troca o controle para o personagem alvo
	party.ActiveId = targetId
	player.Character = target.Model
	pcall(function()
		target.Root:SetNetworkOwner(player)
	end)

	-- Recria imediatamente o personagem anterior como aliado vivo no mapa exatamente onde ele estava!
	if isSwap and prev and prevCF then
		if prevOldModel and prevOldModel ~= target.Model then
			pcall(function()
				prevOldModel.Parent = nil
			end)
			task.defer(function()
				pcall(function()
					prevOldModel:Destroy()
				end)
			end)
		end

		local folder = getPartyFolder()
		local freshModel, freshHum, freshRoot = createStylizedModel(prev.Id, prevCF, party.VetOutfitEquipped)
		prev.HP = math.clamp(prev.HP, 1, prev.MaxHP)
		freshHum.Health = prev.HP
		freshModel.Parent = folder
		pcall(function()
			freshRoot:SetNetworkOwner(nil)
		end)

		prev.Model = freshModel
		prev.Humanoid = freshHum
		prev.Root = freshRoot
	end

	syncMemberBuffVisuals(party)
	party.IsSwitching = false
	broadcastParty(party)
end

function PartyManager.HealParty(player: Player, amount: number)
	local party = playerParties[player]
	if not party then return end
	for _, id in ipairs(party.Order) do
		local m = party.Members[id]
		if m and m.HP > 0 then
			m.HP = math.min(m.MaxHP, m.HP + amount)
			if isMemberIntact(m) then
				m.Humanoid.Health = m.HP
			end
		end
	end
	broadcastParty(party)
end

function PartyManager.DamageMember(player: Player, memberId: string, amount: number): (boolean, number, boolean)
	local party = playerParties[player]
	if not party then return false, 0, false end
	local m = party.Members[memberId]
	if not m then return false, 0, false end
	local now = os.clock()
	-- Respeita invulnerabilidade (i-frames da Esquiva/Dash!)
	if now < m.InvulnUntil then
		return false, 0, false
	end
	local shielded = now < party.ShieldUntil
	local finalDamage = if shielded then math.max(1, math.floor(amount * 0.5 + 0.5)) else amount
	m.HP = math.max(1, m.HP - finalDamage)
	if isMemberIntact(m) then
		m.Humanoid.Health = m.HP
	end
	broadcastParty(party)
	return true, finalDamage, shielded
end

function PartyManager.SetInCombat(player: Player, inCombat: boolean)
	local party = playerParties[player]
	if not party or party.InCombat == inCombat then return end
	party.InCombat = inCombat
	broadcastParty(party)
	if combatStateCallback then
		combatStateCallback(player, inCombat)
	end
end

function PartyManager.SpawnForPlayer(player: Player)
	local folder = getPartyFolder()

	-- Pré-carrega o quarto em X=-600 caso o lugar no Studio tenha StreamingEnabled ligado (comum via Rojo em Baseplate!)
	if workspace.StreamingEnabled then
		pcall(function()
			player:RequestStreamAroundAsync(GameConfig.Positions.BedroomSpawn, 2.5)
		end)
	end

	local party: PlayerParty = {
		Player = player,
		ActiveId = "Hadassa",
		Order = { "Hadassa", "Ozzy" },
		Members = {},
		InCombat = false,
		VetOutfitEquipped = false,
		IsSwitching = false,
		LastSwitchTime = 0,
		LastSafePosition = GameConfig.Positions.BedroomSpawn,
		ShieldUntil = 0,
		CleanseUntil = 0,
		SpeedBoostUntil = 0,
		SpeedBoostMult = 1.0,
	}

	for idx, id in ipairs(party.Order) do
		local pos = GameConfig.Positions.BedroomSpawn + Vector3.new((idx - 1) * 3.5, 0, -(idx - 1) * 2.5)
		local model, hum, root = createStylizedModel(id, CFrame.new(pos), false)
		model.Parent = folder
		if id ~= "Hadassa" then
			pcall(function()
				root:SetNetworkOwner(nil)
			end)
		end
		party.Members[id] = {
			Id = id,
			Model = model,
			Humanoid = hum,
			Root = root,
			HP = GameConfig.Characters[id].MaxHP,
			MaxHP = GameConfig.Characters[id].MaxHP,
			LastAIAttack = 0,
			LastAISkillQ = 0,
			InvulnUntil = 0,
		}
	end

	playerParties[player] = party
	PartyManager.SwitchTo(player, "Hadassa", true)
end

function PartyManager.Init()
	Players.CharacterAutoLoads = false

	-- Grupo de colisão dedicado: Hadassa e Ozzy nunca empurram nem tropeçam um no outro!
	pcall(function()
		PhysicsService:RegisterCollisionGroup(PARTY_COLLISION_GROUP)
		PhysicsService:CollisionGroupSetCollidable(PARTY_COLLISION_GROUP, PARTY_COLLISION_GROUP, false)
	end)

	Remotes.Get("RequestSwitchCharacter").OnServerEvent:Connect(function(player: Player, targetId: any)
		if typeof(targetId) ~= "string" then return end
		PartyManager.SwitchTo(player, targetId, false)
	end)

	Players.PlayerRemoving:Connect(function(player: Player)
		local party = playerParties[player]
		if party then
			for _, m in pairs(party.Members) do
				pcall(function()
					if m.Model then m.Model:Destroy() end
				end)
			end
			playerParties[player] = nil
		end
	end)

	-- Loop de Watchdog + IA: Garante todos os membros vivos no mapa, batalha ativa e fila indiana!
	local accumulator = 0
	RunService.Heartbeat:Connect(function(dt: number)
		accumulator += dt
		if accumulator < 0.18 then return end
		accumulator = 0

		local enemiesFolder = workspace:FindFirstChild("EnemiesFolder")
		local now = os.clock()

		for _, party in pairs(playerParties) do
			if party.IsSwitching or not party.Player.Parent then continue end

			-- 1. Watchdog de integridade: se qualquer membro sumir, morrer ou cair no vazio, recupera automaticamente!
			local leader = party.Members[party.ActiveId]
			if isMemberIntact(leader) then
				party.LastSafePosition = leader.Root.Position
			else
				for _, id in ipairs(party.Order) do
					local other = party.Members[id]
					if isMemberIntact(other) then
						party.LastSafePosition = other.Root.Position
						break
					end
				end
			end

			for idx, id in ipairs(party.Order) do
				local m = party.Members[id]
				if m and not isMemberIntact(m) then
					local recoverPos = party.LastSafePosition + Vector3.new((idx - 1) * 2.5, 1.5, -(idx - 1) * 2.0)
					local isLeader = (id == party.ActiveId)
					rebuildMemberRig(party, m, CFrame.new(recoverPos), if isLeader then party.Player else nil)
					if isLeader then
						party.Player.Character = m.Model
						pcall(function()
							m.Root:SetNetworkOwner(party.Player)
						end)
					end
				end
			end

			syncMemberBuffVisuals(party)

			leader = party.Members[party.ActiveId]
			if not isMemberIntact(leader) then continue end

			local followers: { MemberState } = {}
			for _, id in ipairs(party.Order) do
				if id ~= party.ActiveId and party.Members[id] then
					table.insert(followers, party.Members[id])
				end
			end

			local nearestEnemyRoot: BasePart? = nil
			local nearestDist = 42
			if enemiesFolder then
				for _, enemyModel in ipairs(enemiesFolder:GetChildren()) do
					local eRoot = enemyModel:FindFirstChild("HumanoidRootPart") :: BasePart?
					local eHum = enemyModel:FindFirstChildOfClass("Humanoid")
					if eRoot and eHum and eHum.Health > 0 then
						local d = (eRoot.Position - leader.Root.Position).Magnitude
						if d < nearestDist then
							nearestDist = d
							nearestEnemyRoot = eRoot
						end
					end
				end
			end

			PartyManager.SetInCombat(party.Player, nearestEnemyRoot ~= nil and party.VetOutfitEquipped)

			local prevInLine: BasePart = leader.Root
			for _, ally in ipairs(followers) do
				if not isMemberIntact(ally) then continue end

				if nearestEnemyRoot and party.VetOutfitEquipped then
					-- MODO BATALHA: IA aliada ajuda ativamente!
					local distToEnemy = (nearestEnemyRoot.Position - ally.Root.Position).Magnitude
					if distToEnemy > 11.5 then
						ally.Humanoid:MoveTo(nearestEnemyRoot.Position)
					else
						ally.Humanoid:MoveTo(ally.Root.Position)
						-- IA usa Especial (Solo Natalino / Pulso Estetoscópio) a cada ~9s!
						if now - ally.LastAISkillQ >= 9.0 and combatSkillQCallback then
							ally.LastAISkillQ = now
							ally.LastAIAttack = now
							combatSkillQCallback(party.Player, ally.Id)
						elseif now - ally.LastAIAttack >= 1.65 then
							ally.LastAIAttack = now
							if ally.Id == "Hadassa" and leader.HP < leader.MaxHP * 0.78 then
								PartyManager.HealParty(party.Player, 22)
								Remotes.Get("CombatFeedback"):FireClient(party.Player, "Heal", {
									Position = leader.Root.Position + Vector3.new(0, 2.2, 0),
									Amount = 22,
									Source = "Hadassa (IA)",
								})
							elseif combatBasicCallback then
								combatBasicCallback(party.Player, ally.Id, nearestEnemyRoot.Position)
							end
						end
					end
				else
					-- MODO EXPLORAÇÃO: Segue em FILA INDIANA fofa!
					local distToPrev = (prevInLine.Position - ally.Root.Position).Magnitude
					if distToPrev > 26 then
						ally.Root.AssemblyLinearVelocity = Vector3.zero
						ally.Model:PivotTo(CFrame.new(prevInLine.Position + Vector3.new(0, 1.5, 0)))
					elseif distToPrev > 4.2 then
						local backOffset = prevInLine.Position - prevInLine.CFrame.LookVector * 3.6
						ally.Humanoid:MoveTo(backOffset)
					else
						ally.Humanoid:MoveTo(ally.Root.Position)
					end
					prevInLine = ally.Root
				end
			end
		end
	end)
end

return PartyManager
