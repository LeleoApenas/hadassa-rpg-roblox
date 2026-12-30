--!strict
-- CombatServer.luau
-- Revisado e Expandido:
-- - Kits 100% distintos entre Hadassa (Raio Vet + cura passiva, Pulso Estetoscópio duplo com cura, Tratamento Vet + imunidade tóxica)
--   e Ozzy (Acorde Rock sonoro com splash, Solo Natalino em 3 ondas com ATORDOAMENTO real, Acorde Protetor com Escudo -50% + Velocidade + Knockback)!
-- - VFX animados com TweenService (ondas expansivas suaves), Hit-flash seguro, mira assistida, validação e watchdog completo!

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local GameConfig = require(ReplicatedStorage.Shared.GameConfig)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local CombatServer = {}

local partyManagerRef: any = nil
local onAllEnemiesDefeated: (() -> ())? = nil
local cooldowns: { [string]: number } = {}
local enemyAttackTimes: { [Model]: number } = {}
local enemyStunUntil: { [Model]: number } = {}
local lastLockedHint: { [Player]: number } = {}
local activeWaveRunning = false

type ToxicPoolData = {
	Part: Part,
	Position: Vector3,
	ExpiresAt: number,
	LastTick: number,
}
local activePools: { ToxicPoolData } = {}

local function clearActivePools()
	for i = #activePools, 1, -1 do
		local pool = activePools[i]
		if pool.Part and pool.Part.Parent then
			pool.Part:Destroy()
		end
		table.remove(activePools, i)
	end
end

local function makeVFXPart(shape: Enum.PartType, size: Vector3, color: Color3, material: Enum.Material, transparency: number): Part
	local p = Instance.new("Part")
	p.Shape = shape
	p.Size = size
	p.Color = color
	p.Material = material
	p.Transparency = transparency
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	return p
end

-- Anel expansivo animado suavemente via TweenService
local function spawnExpandingRing(center: Vector3, maxRadius: number, color: Color3, duration: number, yHeight: number?)
	local ring = makeVFXPart(Enum.PartType.Cylinder, Vector3.new(0.45, 2.2, 2.2), color, Enum.Material.Neon, 0.22)
	ring.CFrame = CFrame.new(center.X, yHeight or 1.55, center.Z) * CFrame.Angles(0, 0, math.rad(90))
	ring.Parent = workspace

	local tween = TweenService:Create(ring, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.18, maxRadius * 2, maxRadius * 2),
		Transparency = 1,
	})
	tween:Play()
	Debris:AddItem(ring, duration + 0.08)
	return ring
end

-- Ataque Básico da Hadassa: Raio Vet (esfera esmeralda + feixe luminoso curativo!)
local function spawnHadassaRay(startPos: Vector3, endPos: Vector3, color: Color3)
	local delta = endPos - startPos
	local dist = math.max(1, delta.Magnitude)
	local dir = if delta.Magnitude > 0.05 then delta.Unit else Vector3.new(0, 0, 1)
	local safeEnd = if delta.Magnitude > 0.05 then endPos else (startPos + dir * 2)
	local upVec = if math.abs(dir.Y) > 0.98 then Vector3.new(1, 0, 0) else Vector3.yAxis

	local beam = makeVFXPart(Enum.PartType.Block, Vector3.new(0.32, 0.32, dist), color, Enum.Material.Neon, 0.15)
	beam.CFrame = CFrame.lookAt(startPos, safeEnd, upVec) * CFrame.new(0, 0, -dist * 0.5)
	beam.Parent = workspace
	TweenService:Create(beam, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.06, 0.06, dist),
		Transparency = 1,
	}):Play()
	Debris:AddItem(beam, 0.22)

	local orb = makeVFXPart(Enum.PartType.Ball, Vector3.new(1.05, 1.05, 1.05), Color3.fromRGB(145, 255, 200), Enum.Material.Neon, 0.05)
	orb.Position = startPos
	orb.Parent = workspace
	TweenService:Create(orb, TweenInfo.new(0.14, Enum.EasingStyle.Linear), {
		Position = safeEnd,
		Size = Vector3.new(1.5, 1.5, 1.5),
		Transparency = 0.7,
	}):Play()
	Debris:AddItem(orb, 0.18)
end

-- Ataque Básico do Ozzy: Acorde Rock (onda musical larga vermelho/azul-gelo que cresce viajando + splash!)
local function spawnOzzyChordWave(startPos: Vector3, endPos: Vector3, hitSplash: boolean)
	local delta = endPos - startPos
	local dir = if delta.Magnitude > 0.05 then delta.Unit else Vector3.new(0, 0, 1)
	local safeEnd = if delta.Magnitude > 0.05 then endPos else (startPos + dir * 2)
	local upVec = if math.abs(dir.Y) > 0.98 then Vector3.new(1, 0, 0) else Vector3.yAxis

	local wave = makeVFXPart(Enum.PartType.Block, Vector3.new(2.8, 0.55, 0.65), Color3.fromRGB(245, 65, 80), Enum.Material.Neon, 0.08)
	wave.CFrame = CFrame.lookAt(startPos, safeEnd, upVec)
	wave.Parent = workspace

	local spark = Instance.new("ParticleEmitter")
	spark.Color = ColorSequence.new(Color3.fromRGB(255, 85, 95), Color3.fromRGB(95, 210, 255))
	spark.Size = NumberSequence.new(0.45, 0.1)
	spark.Rate = 40
	spark.Lifetime = NumberRange.new(0.15, 0.3)
	spark.Speed = NumberRange.new(2, 5)
	spark.Parent = wave

	local targetCF = CFrame.lookAt(safeEnd, safeEnd + dir, upVec)
	TweenService:Create(wave, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		CFrame = targetCF,
		Size = Vector3.new(4.8, 0.75, 0.5),
		Transparency = 0.65,
	}):Play()
	Debris:AddItem(wave, 0.22)

	if hitSplash then
		spawnExpandingRing(safeEnd, 5.5, Color3.fromRGB(95, 200, 255), 0.25, safeEnd.Y)
	end
end

-- VFX Especial Q da Hadassa: Pulso Estetoscópio (batimento cardíaco duplo tum-tum!)
local function spawnHadassaPulseVFX(center: Vector3, radius: number)
	local ring1 = spawnExpandingRing(center, radius, Color3.fromRGB(80, 235, 155), 0.45, 1.55)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Rate = 0
	emitter.Speed = NumberRange.new(7, 14)
	emitter.Lifetime = NumberRange.new(0.45, 0.85)
	emitter.Size = NumberSequence.new(0.75, 0.1)
	emitter.Color = ColorSequence.new(Color3.fromRGB(95, 250, 175), Color3.fromRGB(255, 245, 155))
	emitter.Parent = ring1
	emitter:Emit(28)

	task.delay(0.14, function()
		spawnExpandingRing(center, radius * 1.05, Color3.fromRGB(165, 255, 215), 0.42, 1.85)
	end)
end

-- VFX Especial Q do Ozzy: Solo Natalino (3 ondas concêntricas Vermelho -> Neve -> Azul Gelo + neve brilhante!)
local function spawnOzzySoloVFX(center: Vector3, radius: number)
	local colors = {
		Color3.fromRGB(245, 65, 80),
		Color3.fromRGB(245, 252, 255),
		Color3.fromRGB(85, 200, 255),
	}
	for i, col in ipairs(colors) do
		task.delay((i - 1) * 0.09, function()
			local r = spawnExpandingRing(center, radius * (0.85 + i * 0.08), col, 0.52, 1.5 + i * 0.25)
			if i == 1 then
				local emitter = Instance.new("ParticleEmitter")
				emitter.Rate = 0
				emitter.Speed = NumberRange.new(10, 18)
				emitter.Lifetime = NumberRange.new(0.55, 1.0)
				emitter.Size = NumberSequence.new(0.9, 0.15)
				emitter.Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 70, 85)),
					ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 255, 255)),
					ColorSequenceKeypoint.new(1, Color3.fromRGB(90, 200, 255)),
				})
				emitter.Parent = r
				emitter:Emit(42)
			end
		end)
	end
end

-- VFX Suporte E da Hadassa: Cúpula/Pilar Curativo Vet (Verde + Dourado)
local function spawnVetHealVFX(center: Vector3)
	spawnExpandingRing(center, 10, Color3.fromRGB(85, 245, 165), 0.55, 1.55)
	local pillar = makeVFXPart(Enum.PartType.Cylinder, Vector3.new(10, 5.5, 5.5), Color3.fromRGB(120, 255, 195), Enum.Material.Neon, 0.55)
	pillar.CFrame = CFrame.new(center.X, center.Y + 3, center.Z) * CFrame.Angles(0, 0, math.rad(90))
	pillar.Parent = workspace
	local emitter = Instance.new("ParticleEmitter")
	emitter.Rate = 0
	emitter.Speed = NumberRange.new(5, 11)
	emitter.Lifetime = NumberRange.new(0.6, 1.0)
	emitter.Size = NumberSequence.new(0.7, 0.1)
	emitter.Color = ColorSequence.new(Color3.fromRGB(95, 255, 175), Color3.fromRGB(255, 240, 130))
	emitter.Parent = pillar
	emitter:Emit(30)
	TweenService:Create(pillar, TweenInfo.new(0.55, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
		Size = Vector3.new(12, 8.5, 8.5),
		Transparency = 1,
	}):Play()
	Debris:AddItem(pillar, 0.62)
end

-- VFX Suporte E do Ozzy: Acorde Protetor (Onda de Escudo Vermelho-Dourada + notas protetoras!)
local function spawnOzzyShieldVFX(center: Vector3)
	local ring = spawnExpandingRing(center, 13.5, Color3.fromRGB(255, 95, 95), 0.5, 1.65)
	spawnExpandingRing(center, 10.5, Color3.fromRGB(255, 215, 95), 0.45, 2.0)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Rate = 0
	emitter.Speed = NumberRange.new(8, 15)
	emitter.Lifetime = NumberRange.new(0.5, 0.9)
	emitter.Size = NumberSequence.new(0.75, 0.1)
	emitter.Color = ColorSequence.new(Color3.fromRGB(255, 80, 95), Color3.fromRGB(255, 225, 110))
	emitter.Parent = ring
	emitter:Emit(30)
end

local function spawnToxicPool(pos: Vector3)
	local dur = GameConfig.Combat.ToxicPoolDuration
	local rad = GameConfig.Combat.ToxicPoolRadius
	local pool = makeVFXPart(Enum.PartType.Cylinder, Vector3.new(0.25, rad * 2, rad * 2), Color3.fromRGB(165, 55, 225), Enum.Material.Neon, 0.42)
	pool.Name = "ToxicPool"
	pool.CFrame = CFrame.new(pos.X, 1.38, pos.Z) * CFrame.Angles(0, 0, math.rad(90))
	pool.Parent = workspace

	local bubbles = Instance.new("ParticleEmitter")
	bubbles.Color = ColorSequence.new(Color3.fromRGB(185, 75, 255), Color3.fromRGB(105, 240, 125))
	bubbles.Size = NumberSequence.new(0.45, 0.1)
	bubbles.Rate = 12
	bubbles.Lifetime = NumberRange.new(0.7, 1.2)
	bubbles.Speed = NumberRange.new(1.5, 3.5)
	bubbles.Parent = pool

	Debris:AddItem(pool, dur)
	table.insert(activePools, {
		Part = pool,
		Position = Vector3.new(pos.X, 1.5, pos.Z),
		ExpiresAt = os.clock() + dur,
		LastTick = 0,
	})
end

local function createMicrobe(enemyKey: string, spawnPos: Vector3): Model
	local cfg = GameConfig.Enemies[enemyKey]
	local model = Instance.new("Model")
	model.Name = cfg.Name
	model:SetAttribute("EnemyKey", enemyKey)
	model:SetAttribute("HitFlashSeq", 0)

	local hipHeight = math.max(1.1, cfg.Size.Y * 0.42)
	local rootWidth = math.max(2.2, cfg.Size.X * 0.72)

	-- Root invisível tipo Block com colisão real (impede rolar, atravessar paredes ou empilhar!)
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = Vector3.new(rootWidth, 2.2, rootWidth)
	root.Transparency = 1
	root.CanCollide = true
	root.Position = spawnPos
	root.Parent = model

	-- Sombra suave sob o micróbio
	local shadow = Instance.new("Part")
	shadow.Name = "BlobShadow"
	shadow.Shape = Enum.PartType.Cylinder
	shadow.Size = Vector3.new(0.1, cfg.Size.X * 0.95, cfg.Size.Z * 0.95)
	shadow.Color = Color3.fromRGB(28, 18, 38)
	shadow.Transparency = 0.55
	shadow.CanCollide = false
	shadow.CanQuery = false
	shadow.CanTouch = false
	shadow.Massless = true
	shadow.Parent = model
	local wShadow = Instance.new("Weld")
	wShadow.Part0 = root
	wShadow.Part1 = shadow
	wShadow.C0 = CFrame.new(0, -(1.1 + hipHeight - 0.08), 0) * CFrame.Angles(0, 0, math.rad(90))
	wShadow.Parent = shadow

	-- Corpo orgânico translúcido soldado ao Root (mantém CanQuery = true para mira precisa com clique!)
	local shell = Instance.new("Part")
	shell.Name = "BioShell"
	shell.Shape = Enum.PartType.Ball
	shell.Size = cfg.Size
	shell.Color = cfg.Color
	shell.Material = Enum.Material.Glass
	shell.Transparency = 0.25
	shell.CanCollide = false
	shell.Massless = true
	shell.Parent = model
	local wShell = Instance.new("Weld")
	wShell.Part0 = root
	wShell.Part1 = shell
	wShell.Parent = shell

	-- Núcleo de plasmídeo brilhante
	local core = Instance.new("Part")
	core.Name = "PlasmidCore"
	core.Shape = Enum.PartType.Ball
	core.Size = cfg.Size * 0.45
	core.Color = cfg.CoreColor
	core.Material = Enum.Material.Neon
	core.CanCollide = false
	core.CanQuery = false
	core.CanTouch = false
	core.Massless = true
	core.Parent = model
	local wCore = Instance.new("Weld")
	wCore.Part0 = root
	wCore.Part1 = core
	wCore.Parent = core

	-- 4 flagelos estilosos ao redor
	for i = 0, 3 do
		local ang = math.rad(i * 90 + 45)
		local flag = Instance.new("Part")
		flag.Name = "Flagellum"
		flag.Size = Vector3.new(0.28, 0.28, cfg.Size.Z * 0.85)
		flag.Color = cfg.CoreColor
		flag.Material = Enum.Material.Neon
		flag.Transparency = 0.3
		flag.CanCollide = false
		flag.CanQuery = false
		flag.CanTouch = false
		flag.Massless = true
		flag.Parent = model
		local wf = Instance.new("Weld")
		wf.Part0 = root
		wf.Part1 = flag
		wf.C0 = CFrame.Angles(0, ang, 0) * CFrame.new(0, -0.3, cfg.Size.Z * 0.55)
		wf.Parent = flag
	end

	local hum = Instance.new("Humanoid")
	hum.RigType = Enum.HumanoidRigType.R6
	hum.MaxHealth = cfg.MaxHP
	hum.Health = cfg.MaxHP
	hum.WalkSpeed = cfg.WalkSpeed
	hum.HipHeight = hipHeight
	hum.AutoRotate = true
	hum.RequiresNeck = false
	hum.BreakJointsOnDeath = false
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.Parent = model

	-- Impede que o micróbio tombe de lado ou saia rolando em Ragdoll!
	hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
	hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)

	local bb = Instance.new("BillboardGui")
	bb.Name = "OverheadGui"
	bb.Size = UDim2.fromOffset(145, 42)
	bb.StudsOffset = Vector3.new(0, cfg.Size.Y * 0.8 + 1.6, 0)
	bb.AlwaysOnTop = true
	bb.Parent = root

	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.Size = UDim2.fromScale(1, 0.55)
	title.BackgroundTransparency = 1
	title.TextColor3 = Color3.fromRGB(255, 255, 255)
	title.TextStrokeTransparency = 0.3
	title.Font = Enum.Font.FredokaOne
	title.TextScaled = true
	title.Text = cfg.Name
	title.Parent = bb

	local barBg = Instance.new("Frame")
	barBg.Size = UDim2.fromScale(1, 0.32)
	barBg.Position = UDim2.fromScale(0, 0.64)
	barBg.BackgroundColor3 = Color3.fromRGB(35, 35, 45)
	barBg.BorderSizePixel = 0
	barBg.Parent = bb

	local barFill = Instance.new("Frame")
	barFill.Name = "Fill"
	barFill.Size = UDim2.fromScale(1, 1)
	barFill.BackgroundColor3 = Color3.fromRGB(235, 75, 95)
	barFill.BorderSizePixel = 0
	barFill.Parent = barBg

	hum.HealthChanged:Connect(function(newHp: number)
		barFill.Size = UDim2.fromScale(math.clamp(newHp / hum.MaxHealth, 0, 1), 1)
	end)

	model.PrimaryPart = root
	return model
end

local function completeWaveIfEmpty()
	local enemiesFolder = workspace:FindFirstChild("EnemiesFolder")
	if activeWaveRunning and enemiesFolder and #enemiesFolder:GetChildren() == 0 then
		activeWaveRunning = false
		clearActivePools()
		if onAllEnemiesDefeated then
			onAllEnemiesDefeated()
		end
	end
end

local function stunEnemy(player: Player, enemyModel: Model, duration: number)
	if duration <= 0 then return end
	local hum = enemyModel:FindFirstChildOfClass("Humanoid")
	local root = enemyModel:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not hum or not root or hum.Health <= 0 then return end

	enemyStunUntil[enemyModel] = math.max(enemyStunUntil[enemyModel] or 0, os.clock() + duration)
	hum.WalkSpeed = 0
	hum:MoveTo(root.Position)

	local bb = root:FindFirstChild("OverheadGui")
	local title = if bb then bb:FindFirstChild("Title") :: TextLabel? else nil
	if title then
		title.Text = "⭐ ATORDOADO!"
		title.TextColor3 = Color3.fromRGB(130, 225, 255)
	end

	Remotes.Get("CombatFeedback"):FireClient(player, "Status", {
		Position = root.Position + Vector3.new(0, 3.6, 0),
		Text = "⭐ ATORDOADO!",
		Color = Color3.fromRGB(120, 225, 255),
	})
end

local function pushEnemyAway(enemyModel: Model, fromPos: Vector3, force: number)
	if force <= 0 then return end
	local root = enemyModel:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then return end
	local delta = Vector3.new(root.Position.X - fromPos.X, 0, root.Position.Z - fromPos.Z)
	local dir = if delta.Magnitude > 0.1 then delta.Unit else Vector3.new(0, 0, 1)
	root.AssemblyLinearVelocity = Vector3.new(dir.X * force, 8, dir.Z * force)
end

local function damageEnemy(player: Player, enemyModel: Model, amount: number, color: Color3)
	local hum = enemyModel:FindFirstChildOfClass("Humanoid")
	local root = enemyModel:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not hum or not root or hum.Health <= 0 then return end

	-- Hit-flash visual rápido sem jamais ficar preso em branco (usa a cor real de GameConfig + sequência!)
	local shell = enemyModel:FindFirstChild("BioShell") :: BasePart?
	local eKey = enemyModel:GetAttribute("EnemyKey") :: string?
	local cfg = if eKey then GameConfig.Enemies[eKey] else nil
	if shell and cfg then
		local seq = ((enemyModel:GetAttribute("HitFlashSeq") :: number?) or 0) + 1
		enemyModel:SetAttribute("HitFlashSeq", seq)
		shell.Color = Color3.fromRGB(255, 255, 255)
		task.delay(0.09, function()
			if shell and shell.Parent and enemyModel:GetAttribute("HitFlashSeq") == seq then
				shell.Color = cfg.Color
			end
		end)
	end

	hum:TakeDamage(amount)
	Remotes.Get("CombatFeedback"):FireClient(player, "Damage", {
		Position = root.Position + Vector3.new(0, 2.5, 0),
		Amount = amount,
		Color = color,
	})

	if hum.Health <= 0 then
		enemyAttackTimes[enemyModel] = nil
		enemyStunUntil[enemyModel] = nil
		enemyModel:Destroy()
		completeWaveIfEmpty()
	end
end

function CombatServer.PerformBasicFrom(player: Player, charId: string, aimPos: Vector3)
	local party = partyManagerRef.GetParty(player)
	if not party or not party.VetOutfitEquipped then return end
	local member = party.Members[charId]
	if not member or not member.Root or not member.Root.Parent then return end
	local cfg = GameConfig.Characters[charId]
	local dmgType = GameConfig.DamageTypes[cfg.DamageType]

	local safeAimPos = if typeof(aimPos) == "Vector3" then aimPos else (member.Root.Position + member.Root.CFrame.LookVector * 12)
	local enemiesFolder = workspace:FindFirstChild("EnemiesFolder")

	local bestByAim: Model? = nil
	local bestAimDist = 14.0
	local bestByChar: Model? = nil
	local bestCharDist = cfg.BasicRange

	if enemiesFolder then
		for _, enemy in ipairs(enemiesFolder:GetChildren()) do
			local eRoot = enemy:FindFirstChild("HumanoidRootPart") :: BasePart?
			local eHum = enemy:FindFirstChildOfClass("Humanoid")
			if eRoot and eHum and eHum.Health > 0 then
				local distToChar = (eRoot.Position - member.Root.Position).Magnitude
				if distToChar <= cfg.BasicRange then
					local distToAim = (eRoot.Position - safeAimPos).Magnitude
					if distToAim < bestAimDist then
						bestAimDist = distToAim
						bestByAim = enemy :: Model
					end
					if distToChar < bestCharDist then
						bestCharDist = distToChar
						bestByChar = enemy :: Model
					end
				end
			end
		end
	end

	-- Mira assistida inteligente: prioriza o inimigo clicado perto do cursor, senão acerta o mais próximo no alcance!
	local bestEnemy = bestByAim or bestByChar

	local delta = safeAimPos - member.Root.Position
	local dir = if delta.Magnitude > 0.1 then delta.Unit else member.Root.CFrame.LookVector
	local startPos = member.Root.Position + Vector3.new(0, 0.8, 0)
	local visualEnd = if bestEnemy and bestEnemy.PrimaryPart then bestEnemy.PrimaryPart.Position else (member.Root.Position + dir * 14)

	-- Orienta aliados controlados pela IA para encarar o alvo antes de disparar (sem conflitar com posse de rede do jogador!)
	if charId ~= party.ActiveId then
		local flatTarget = Vector3.new(visualEnd.X, member.Root.Position.Y, visualEnd.Z)
		if (flatTarget - member.Root.Position).Magnitude > 0.2 then
			member.Model:PivotTo(CFrame.lookAt(member.Root.Position, flatTarget))
		end
	end

	-- Disparo visual, sonoro e mecânico único de cada personagem!
	Remotes.Get("CombatFeedback"):FireClient(player, "AttackAnim", { CharId = charId, Style = "Basic" })

	if charId == "Ozzy" then
		spawnOzzyChordWave(startPos, visualEnd, bestEnemy ~= nil)
		Remotes.Get("PlaySFX"):FireClient(player, "OzzyBasic")
	else
		spawnHadassaRay(startPos, visualEnd, dmgType.Color)
		Remotes.Get("PlaySFX"):FireClient(player, "HadassaBasic")
	end

	if bestEnemy then
		local hitPos = if bestEnemy.PrimaryPart then bestEnemy.PrimaryPart.Position else visualEnd
		damageEnemy(player, bestEnemy, cfg.BasicDamage, dmgType.Color)

		-- Passiva do Ozzy: Acorde Rock causa dano sônico em área (splash) aos micróbios colados!
		if (cfg.BasicSplashRadius or 0) > 0 and enemiesFolder then
			local splashDmg = math.max(1, math.floor(cfg.BasicDamage * 0.5))
			for _, other in ipairs(enemiesFolder:GetChildren()) do
				if other ~= bestEnemy then
					local oRoot = other:FindFirstChild("HumanoidRootPart") :: BasePart?
					local oHum = other:FindFirstChildOfClass("Humanoid")
					if oRoot and oHum and oHum.Health > 0 and (oRoot.Position - hitPos).Magnitude <= cfg.BasicSplashRadius then
						damageEnemy(player, other :: Model, splashDmg, Color3.fromRGB(95, 200, 255))
					end
				end
			end
		end

		-- Passiva da Hadassa: Raio Vet restaura +2 HP do time a cada acerto!
		if (cfg.BasicTeamHeal or 0) > 0 then
			partyManagerRef.HealParty(player, cfg.BasicTeamHeal)
		end
	end
end

function CombatServer.PerformSkillQFrom(player: Player, charId: string)
	local party = partyManagerRef.GetParty(player)
	if not party or not party.VetOutfitEquipped then return end
	local member = party.Members[charId]
	if not member or not member.Root or not member.Root.Parent then return end
	local cfg = GameConfig.Characters[charId]
	local dmgType = GameConfig.DamageTypes[cfg.DamageType]

	Remotes.Get("CombatFeedback"):FireClient(player, "AttackAnim", { CharId = charId, Style = "SkillQ" })

	if charId == "Ozzy" then
		spawnOzzySoloVFX(member.Root.Position, cfg.SkillQRadius)
		Remotes.Get("PlaySFX"):FireClient(player, "OzzySolo")
	else
		spawnHadassaPulseVFX(member.Root.Position, cfg.SkillQRadius)
		Remotes.Get("PlaySFX"):FireClient(player, "HadassaPulse")
		if (cfg.SkillQHeal or 0) > 0 then
			partyManagerRef.HealParty(player, cfg.SkillQHeal)
			Remotes.Get("CombatFeedback"):FireClient(player, "Heal", {
				Position = member.Root.Position + Vector3.new(0, 2.5, 0),
				Amount = cfg.SkillQHeal,
				Source = cfg.SkillQName,
			})
		end
	end

	local enemiesFolder = workspace:FindFirstChild("EnemiesFolder")
	if enemiesFolder then
		for _, enemy in ipairs(enemiesFolder:GetChildren()) do
			local eRoot = enemy:FindFirstChild("HumanoidRootPart") :: BasePart?
			local eHum = enemy:FindFirstChildOfClass("Humanoid")
			if eRoot and eHum and eHum.Health > 0 and (eRoot.Position - member.Root.Position).Magnitude <= cfg.SkillQRadius then
				local enemyModel = enemy :: Model
				damageEnemy(player, enemyModel, cfg.SkillQDamage, dmgType.Color)
				if enemyModel.Parent then
					if (cfg.SkillQStun or 0) > 0 then
						stunEnemy(player, enemyModel, cfg.SkillQStun)
					end
					if (cfg.SkillQKnockback or 0) > 0 then
						pushEnemyAway(enemyModel, member.Root.Position, cfg.SkillQKnockback)
					end
				end
			end
		end
	end
end

function CombatServer.PerformSkillEFrom(player: Player, charId: string)
	local party = partyManagerRef.GetParty(player)
	if not party or not party.VetOutfitEquipped then return end
	local member = party.Members[charId]
	if not member or not member.Root or not member.Root.Parent then return end
	local cfg = GameConfig.Characters[charId]

	Remotes.Get("CombatFeedback"):FireClient(player, "AttackAnim", { CharId = charId, Style = "SkillE" })

	if (cfg.SkillEHeal or 0) > 0 then
		partyManagerRef.HealParty(player, cfg.SkillEHeal)
		Remotes.Get("CombatFeedback"):FireClient(player, "Heal", {
			Position = member.Root.Position + Vector3.new(0, 2.4, 0),
			Amount = cfg.SkillEHeal,
			Source = cfg.SkillEName,
		})
	end

	if charId == "Ozzy" then
		-- Acorde Protetor do Ozzy: Escudo -50% + Velocidade +25% + empurrão sonoro nos inimigos próximos!
		spawnOzzyShieldVFX(member.Root.Position)
		Remotes.Get("PlaySFX"):FireClient(player, "OzzyShield")
		partyManagerRef.ApplyShield(player, cfg.SkillEShieldDuration or 5.0)
		partyManagerRef.ApplySpeedBoost(player, cfg.SkillESpeedBoostDuration or 4.0, 1.25)
		Remotes.Get("CombatFeedback"):FireClient(player, "Status", {
			Position = member.Root.Position + Vector3.new(0, 3.6, 0),
			Text = "🛡️ ESCUDO ROCK (-50%)!",
			Color = Color3.fromRGB(255, 110, 120),
		})

		local enemiesFolder = workspace:FindFirstChild("EnemiesFolder")
		if enemiesFolder then
			for _, enemy in ipairs(enemiesFolder:GetChildren()) do
				local eRoot = enemy:FindFirstChild("HumanoidRootPart") :: BasePart?
				local eHum = enemy:FindFirstChildOfClass("Humanoid")
				if eRoot and eHum and eHum.Health > 0 and (eRoot.Position - member.Root.Position).Magnitude <= 14 then
					pushEnemyAway(enemy :: Model, member.Root.Position, 26)
				end
			end
		end
	else
		-- Tratamento Vet da Hadassa: Super Cura + Imunidade a Poças Tóxicas (Detox)!
		spawnVetHealVFX(member.Root.Position)
		partyManagerRef.ApplyCleanse(player, cfg.SkillECleanseDuration or 3.0)
		Remotes.Get("CombatFeedback"):FireClient(player, "Status", {
			Position = member.Root.Position + Vector3.new(0, 3.6, 0),
			Text = "💚 IMUNE A TOXINA!",
			Color = Color3.fromRGB(105, 255, 185),
		})
	end
end

function CombatServer.SpawnChapter1Wave(onDefeated: () -> ())
	onAllEnemiesDefeated = onDefeated
	activeWaveRunning = true
	table.clear(enemyAttackTimes)
	table.clear(enemyStunUntil)
	clearActivePools()

	local folder = workspace:FindFirstChild("EnemiesFolder") or Instance.new("Folder")
	folder.Name = "EnemiesFolder"
	folder.Parent = workspace
	folder:ClearAllChildren()

	local center = GameConfig.Positions.BattleCenter
	local spawns = {
		{ Key = "MicrobioInicial", Pos = center + Vector3.new(-10, 3, -6) },
		{ Key = "MicrobioInicial", Pos = center + Vector3.new(10, 3, -6) },
		{ Key = "MicrobioInicial", Pos = center + Vector3.new(0, 3, 4) },
		{ Key = "MicrobioAlfa", Pos = center + Vector3.new(0, 4, 13) },
	}

	for _, s in ipairs(spawns) do
		local m = createMicrobe(s.Key, s.Pos)
		m.Parent = folder
	end
end

function CombatServer.Init(partyManager: any)
	partyManagerRef = partyManager

	Players.PlayerRemoving:Connect(function(player: Player)
		lastLockedHint[player] = nil
		local prefix = tostring(player.UserId) .. "_"
		for key in pairs(cooldowns) do
			if string.sub(key, 1, #prefix) == prefix then
				cooldowns[key] = nil
			end
		end
	end)

	Remotes.Get("RequestAttack").OnServerEvent:Connect(function(player: Player, actionType: any, aimPos: any)
		if typeof(actionType) ~= "string" then return end
		local party = partyManager.GetParty(player)
		if not party then return end
		local active = partyManager.GetActiveMember(player)
		if not active or not active.Root or not active.Root.Parent then return end
		local cfg = GameConfig.Characters[active.Id]
		local now = os.clock()

		local safeAim: Vector3 = if typeof(aimPos) == "Vector3" then aimPos else (active.Root.Position + active.Root.CFrame.LookVector * 12)
		local cdKey = tostring(player.UserId) .. "_" .. active.Id .. "_" .. actionType
		local lastUsed = cooldowns[cdKey] or 0

		if actionType == "Dash" then
			if now - lastUsed < GameConfig.Combat.DashCooldown then return end
			cooldowns[cdKey] = now
			-- Concede i-frames reais durante a esquiva (física suave de LinearVelocity roda no cliente!)
			partyManager.SetInvulnerable(player, GameConfig.Combat.DashInvulnDuration)
			Remotes.Get("CombatFeedback"):FireClient(player, "Cooldown", {
				CharId = active.Id,
				Skill = "Shift",
				Duration = GameConfig.Combat.DashCooldown,
			})
			Remotes.Get("PlaySFX"):FireClient(player, "Dash")
			return
		end

		if not party.VetOutfitEquipped then
			if now - (lastLockedHint[player] or 0) >= 2.2 then
				lastLockedHint[player] = now
				Remotes.Get("CombatFeedback"):FireClient(player, "Status", {
					Position = active.Root.Position + Vector3.new(0, 3.2, 0),
					Text = "🔒 Vista o traje no Guarda-Roupa!",
					Color = Color3.fromRGB(255, 225, 130),
				})
			end
			return
		end

		if actionType == "Basic" then
			if now - lastUsed < cfg.BasicCooldown then return end
			cooldowns[cdKey] = now
			CombatServer.PerformBasicFrom(player, active.Id, safeAim)
		elseif actionType == "SkillQ" then
			if now - lastUsed < cfg.SkillQCooldown then return end
			cooldowns[cdKey] = now
			CombatServer.PerformSkillQFrom(player, active.Id)
			Remotes.Get("CombatFeedback"):FireClient(player, "Cooldown", {
				CharId = active.Id,
				Skill = "Q",
				Duration = cfg.SkillQCooldown,
			})
		elseif actionType == "SkillE" then
			if now - lastUsed < cfg.SkillECooldown then return end
			cooldowns[cdKey] = now
			CombatServer.PerformSkillEFrom(player, active.Id)
			Remotes.Get("CombatFeedback"):FireClient(player, "Cooldown", {
				CharId = active.Id,
				Skill = "E",
				Duration = cfg.SkillECooldown,
			})
		end
	end)

	-- IA dos Micróbios (com suporte a Stun!) + Dano Contínuo Real das Poças Tóxicas + Watchdog
	local enemyTick = 0
	RunService.Heartbeat:Connect(function(dt: number)
		enemyTick += dt
		if enemyTick < 0.3 then return end
		enemyTick = 0

		local now = os.clock()

		-- 1. Atualiza Poças Tóxicas ativas (respeitando imunidade do Tratamento Vet e Escudo Rock!)
		for i = #activePools, 1, -1 do
			local pool = activePools[i]
			if now >= pool.ExpiresAt or not pool.Part.Parent then
				table.remove(activePools, i)
			elseif now - pool.LastTick >= 0.75 then
				local didHitAny = false
				for _, player in ipairs(Players:GetPlayers()) do
					local active = partyManager.GetActiveMember(player)
					if active and active.Root and active.Root.Parent then
						local flatDist = (Vector3.new(active.Root.Position.X, 0, active.Root.Position.Z) - Vector3.new(pool.Position.X, 0, pool.Position.Z)).Magnitude
						if flatDist <= GameConfig.Combat.ToxicPoolRadius then
							didHitAny = true
							if partyManager.IsToxicImmune(player) then
								Remotes.Get("CombatFeedback"):FireClient(player, "Status", {
									Position = active.Root.Position + Vector3.new(0, 2.8, 0),
									Text = "💚 IMUNE",
									Color = Color3.fromRGB(115, 250, 185),
								})
							else
								local hit, finalDmg, shielded = partyManager.DamageMember(player, active.Id, GameConfig.Combat.ToxicPoolTickDamage)
								if hit then
									Remotes.Get("CombatFeedback"):FireClient(player, "Damage", {
										Position = active.Root.Position + Vector3.new(0, 2.6, 0),
										Amount = finalDmg,
										Shielded = shielded,
										Color = Color3.fromRGB(190, 95, 255),
									})
								end
							end
						end
					end
				end
				if didHitAny then
					pool.LastTick = now
				end
			end
		end

		-- 2. Movimentação, Stun, ataque e watchdog dos Micróbios
		local enemiesFolder = workspace:FindFirstChild("EnemiesFolder")
		if not enemiesFolder then return end

		if activeWaveRunning and #enemiesFolder:GetChildren() == 0 then
			completeWaveIfEmpty()
			return
		end

		for _, enemy in ipairs(enemiesFolder:GetChildren()) do
			local eModel = enemy :: Model
			local eRoot = eModel:FindFirstChild("HumanoidRootPart") :: BasePart?
			local eHum = eModel:FindFirstChildOfClass("Humanoid")
			local eKey = eModel:GetAttribute("EnemyKey") :: string?
			if not eRoot or not eHum or eHum.Health <= 0 or not eKey then continue end

			-- Watchdog: se algum micróbio sair da arena/cair, devolve para o centro de batalha!
			if eRoot.Position.Y < -10 then
				eRoot.AssemblyLinearVelocity = Vector3.zero
				eModel:PivotTo(CFrame.new(GameConfig.Positions.BattleCenter + Vector3.new(0, 4, 0)))
				continue
			end

			local cfg = GameConfig.Enemies[eKey]

			-- Respeita Atordoamento (Stun do Solo Natalino do Ozzy!)
			local stunnedUntil = enemyStunUntil[eModel] or 0
			if now < stunnedUntil then
				eHum.WalkSpeed = 0
				eHum:MoveTo(eRoot.Position)
				continue
			elseif stunnedUntil > 0 then
				enemyStunUntil[eModel] = nil
				eHum.WalkSpeed = cfg.WalkSpeed
				local bb = eRoot:FindFirstChild("OverheadGui")
				local title = if bb then bb:FindFirstChild("Title") :: TextLabel? else nil
				if title then
					title.Text = cfg.Name
					title.TextColor3 = Color3.fromRGB(255, 255, 255)
				end
			end

			for _, player in ipairs(Players:GetPlayers()) do
				local active = partyManager.GetActiveMember(player)
				if active and active.Root and active.Root.Parent then
					local d = (active.Root.Position - eRoot.Position).Magnitude
					if d < 46 then
						if d > cfg.AttackRange then
							eHum:MoveTo(active.Root.Position)
						else
							local lastAtk = enemyAttackTimes[eModel] or 0
							if now - lastAtk >= cfg.AttackCooldown then
								enemyAttackTimes[eModel] = now
								local hit, finalDmg, shielded = partyManager.DamageMember(player, active.Id, cfg.Damage)
								if hit then
									Remotes.Get("CombatFeedback"):FireClient(player, "Damage", {
										Position = active.Root.Position + Vector3.new(0, 2.6, 0),
										Amount = finalDmg,
										Shielded = shielded,
										Color = Color3.fromRGB(255, 85, 95),
									})
								end
								if cfg.DropsPool then
									spawnToxicPool(active.Root.Position)
								end
							end
						end
					end
				end
			end
		end
	end)
end

return CombatServer
