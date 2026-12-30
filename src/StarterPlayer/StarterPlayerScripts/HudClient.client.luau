--!strict
-- HudClient.client.luau
-- Revisado:
-- - Consumo limpo de Espaço/Clique no diálogo (sem pular nem atacar acidentalmente!)
-- - Barra de habilidades dinâmica mostrando os nomes das skills da Hadassa vs. Ozzy + recargas (cooldown) ao vivo!
-- - Indicador "Em Batalha (IA Ativa)" vs "Exploração (Seguindo em Fila)"
-- - Farol visual luminoso 3D apontando o objetivo atual (nunca se perde!)
-- - Botão de Áudio (Mudo/Som) e atalho [M] para o Mapa dos Reinos dos Sonhos!

local ContextActionService = game:GetService("ContextActionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local sharedFolder = ReplicatedStorage:WaitForChild("Shared")
sharedFolder:WaitForChild("Remotes")
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
player:SetAttribute("DialogueOpen", false)
player:SetAttribute("MapOpen", false)
player:SetAttribute("AudioMuted", false)

local gui = Instance.new("ScreenGui")
gui.Name = "HadassaRPG_HUD"
gui.ResetOnSpawn = false
gui.Parent = playerGui

local function addCorner(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

local function addStroke(parent: Instance, color: Color3, thickness: number)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thickness
	s.Parent = parent
end

-- =========================================================================
-- 1. CARD DE OBJETIVO (Topo Esquerdo — Verde Favorito da Hadassa!)
-- =========================================================================
local objFrame = Instance.new("Frame")
objFrame.Size = UDim2.fromOffset(390, 82)
objFrame.Position = UDim2.new(0, 20, 0, 20)
objFrame.BackgroundColor3 = Color3.fromRGB(22, 42, 34)
objFrame.BackgroundTransparency = 0.1
objFrame.Parent = gui
addCorner(objFrame, 14)
addStroke(objFrame, Color3.fromRGB(95, 225, 165), 2)

local objTitle = Instance.new("TextLabel")
objTitle.Size = UDim2.new(1, -24, 0, 28)
objTitle.Position = UDim2.fromOffset(12, 8)
objTitle.BackgroundTransparency = 1
objTitle.Font = Enum.Font.FredokaOne
objTitle.TextSize = 20
objTitle.TextXAlignment = Enum.TextXAlignment.Left
objTitle.TextColor3 = Color3.fromRGB(115, 245, 185)
objTitle.Text = "Capítulo 1: O Retorno da Lenda"
objTitle.Parent = objFrame

local objSub = Instance.new("TextLabel")
objSub.Size = UDim2.new(1, -24, 0, 40)
objSub.Position = UDim2.fromOffset(12, 36)
objSub.BackgroundTransparency = 1
objSub.Font = Enum.Font.GothamMedium
objSub.TextSize = 14
objSub.TextWrapped = true
objSub.TextXAlignment = Enum.TextXAlignment.Left
objSub.TextColor3 = Color3.fromRGB(240, 250, 245)
objSub.Text = "Converse com o Ozzy e veja o que está acontecendo..."
objSub.Parent = objFrame

-- Botões rápidos no Topo Direito: Som & Mapa [M]
local muteBtn = Instance.new("TextButton")
muteBtn.Size = UDim2.fromOffset(105, 36)
muteBtn.Position = UDim2.new(1, -125, 0, 20)
muteBtn.BackgroundColor3 = Color3.fromRGB(26, 44, 38)
muteBtn.Font = Enum.Font.FredokaOne
muteBtn.TextSize = 15
muteBtn.TextColor3 = Color3.fromRGB(235, 250, 242)
muteBtn.Text = "🔊 Som"
muteBtn.Parent = gui
addCorner(muteBtn, 10)
addStroke(muteBtn, Color3.fromRGB(95, 220, 165), 1.5)

muteBtn.MouseButton1Click:Connect(function()
	local muted = not (player:GetAttribute("AudioMuted") == true)
	player:SetAttribute("AudioMuted", muted)
	muteBtn.Text = if muted then "🔇 Mudo" else "🔊 Som"
end)

local mapBtn = Instance.new("TextButton")
mapBtn.Size = UDim2.fromOffset(115, 36)
mapBtn.Position = UDim2.new(1, -250, 0, 20)
mapBtn.BackgroundColor3 = Color3.fromRGB(26, 44, 38)
mapBtn.Font = Enum.Font.FredokaOne
mapBtn.TextSize = 15
mapBtn.TextColor3 = Color3.fromRGB(235, 250, 242)
mapBtn.Text = "🗺️ Mapa [M]"
mapBtn.Parent = gui
addCorner(mapBtn, 10)
addStroke(mapBtn, Color3.fromRGB(95, 220, 165), 1.5)

-- =========================================================================
-- 2. HUD DO TIME DE 4 EM CRUZ (Canto Inferior Direito — Setas ↑ ← → ↓)
-- =========================================================================
local partyFrame = Instance.new("Frame")
partyFrame.Size = UDim2.fromOffset(250, 200)
partyFrame.Position = UDim2.new(1, -270, 1, -220)
partyFrame.BackgroundTransparency = 1
partyFrame.Parent = gui

local modePill = Instance.new("TextLabel")
modePill.Size = UDim2.fromOffset(244, 24)
modePill.Position = UDim2.fromOffset(3, 0)
modePill.BackgroundColor3 = Color3.fromRGB(26, 46, 38)
modePill.BackgroundTransparency = 0.15
modePill.Font = Enum.Font.GothamBold
modePill.TextSize = 12
modePill.TextColor3 = Color3.fromRGB(130, 245, 185)
modePill.Text = "🐾 Exploração — Seguindo em Fila"
modePill.Parent = partyFrame
addCorner(modePill, 8)

local reqSwitchRemote = Remotes.Get("RequestSwitchCharacter")

local slotConfigs = {
	{ Key = "Up", Arrow = "↑", Pos = UDim2.fromOffset(65, 30), DefaultName = "Hadassa", DefaultId = "Hadassa" },
	{ Key = "Left", Arrow = "←", Pos = UDim2.fromOffset(0, 86), DefaultName = "Ozzy", DefaultId = "Ozzy" },
	{ Key = "Right", Arrow = "→", Pos = UDim2.fromOffset(130, 86), DefaultName = "Bloqueado", DefaultId = "" },
	{ Key = "Down", Arrow = "↓", Pos = UDim2.fromOffset(65, 142), DefaultName = "Bloqueado", DefaultId = "" },
}

local slotCards: { [string]: { Frame: TextButton, NameLbl: TextLabel, HpLbl: TextLabel, HpFill: Frame, Stroke: UIStroke, CharId: string } } = {}

for _, sc in ipairs(slotConfigs) do
	local card = Instance.new("TextButton")
	card.Size = UDim2.fromOffset(118, 52)
	card.Position = sc.Pos
	card.BackgroundColor3 = Color3.fromRGB(28, 34, 40)
	card.BackgroundTransparency = 0.14
	card.Text = ""
	card.AutoButtonColor = false
	card.Parent = partyFrame
	addCorner(card, 10)
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(90, 105, 115)
	stroke.Thickness = 2
	stroke.Parent = card

	local nameLbl = Instance.new("TextLabel")
	nameLbl.Size = UDim2.new(1, -12, 0, 21)
	nameLbl.Position = UDim2.fromOffset(7, 3)
	nameLbl.BackgroundTransparency = 1
	nameLbl.Font = Enum.Font.FredokaOne
	nameLbl.TextSize = 14
	nameLbl.TextXAlignment = Enum.TextXAlignment.Left
	nameLbl.TextColor3 = Color3.fromRGB(235, 240, 245)
	nameLbl.Text = sc.Arrow .. " " .. sc.DefaultName
	nameLbl.Parent = card

	local hpLbl = Instance.new("TextLabel")
	hpLbl.Size = UDim2.new(1, -14, 0, 12)
	hpLbl.Position = UDim2.fromOffset(7, 23)
	hpLbl.BackgroundTransparency = 1
	hpLbl.Font = Enum.Font.GothamBold
	hpLbl.TextSize = 10
	hpLbl.TextXAlignment = Enum.TextXAlignment.Right
	hpLbl.TextColor3 = Color3.fromRGB(190, 215, 205)
	hpLbl.Text = if sc.DefaultId ~= "" then "--/--" else "Cap. 2"
	hpLbl.Parent = card

	local hpBg = Instance.new("Frame")
	hpBg.Size = UDim2.new(1, -14, 0, 8)
	hpBg.Position = UDim2.fromOffset(7, 37)
	hpBg.BackgroundColor3 = Color3.fromRGB(45, 50, 58)
	hpBg.Parent = card
	addCorner(hpBg, 4)

	local hpFill = Instance.new("Frame")
	hpFill.Size = UDim2.fromScale(if sc.DefaultId ~= "" then 1 else 0, 1)
	hpFill.BackgroundColor3 = Color3.fromRGB(85, 225, 155)
	hpFill.Parent = hpBg
	addCorner(hpFill, 4)

	local entry = { Frame = card, NameLbl = nameLbl, HpLbl = hpLbl, HpFill = hpFill, Stroke = stroke, CharId = sc.DefaultId }
	slotCards[sc.Key] = entry

	card.MouseButton1Click:Connect(function()
		if entry.CharId ~= "" and player:GetAttribute("DialogueOpen") ~= true then
			reqSwitchRemote:FireServer(entry.CharId)
		end
	end)
end

-- =========================================================================
-- 3. BARRA DE HABILIDADES TEMÁTICA POR PERSONAGEM + BUFFS + RECARGAS (Inferior Esquerdo)
-- =========================================================================
local skillContainer = Instance.new("Frame")
skillContainer.Size = UDim2.fromOffset(446, 98)
skillContainer.Position = UDim2.new(0, 20, 1, -114)
skillContainer.BackgroundTransparency = 1
skillContainer.Parent = gui

local charBanner = Instance.new("TextLabel")
charBanner.Size = UDim2.fromOffset(250, 24)
charBanner.Position = UDim2.fromOffset(2, 0)
charBanner.BackgroundColor3 = Color3.fromRGB(22, 40, 34)
charBanner.BackgroundTransparency = 0.1
charBanner.Font = Enum.Font.FredokaOne
charBanner.TextSize = 14
charBanner.TextColor3 = Color3.fromRGB(115, 245, 185)
charBanner.Text = "💚 Hadassa — Guardiã Veterinária"
charBanner.Parent = skillContainer
addCorner(charBanner, 8)
local bannerStroke = Instance.new("UIStroke")
bannerStroke.Color = Color3.fromRGB(72, 210, 155)
bannerStroke.Thickness = 1.5
bannerStroke.Parent = charBanner

local buffBanner = Instance.new("TextLabel")
buffBanner.Size = UDim2.fromOffset(188, 24)
buffBanner.Position = UDim2.fromOffset(258, 0)
buffBanner.BackgroundColor3 = Color3.fromRGB(36, 28, 42)
buffBanner.BackgroundTransparency = 0.12
buffBanner.Font = Enum.Font.GothamBold
buffBanner.TextSize = 12
buffBanner.TextColor3 = Color3.fromRGB(255, 225, 145)
buffBanner.Text = "🔒 Vista o traje no Guarda-Roupa"
buffBanner.Visible = true
buffBanner.Parent = skillContainer
addCorner(buffBanner, 8)

local skillFrame = Instance.new("Frame")
skillFrame.Size = UDim2.fromOffset(446, 70)
skillFrame.Position = UDim2.fromOffset(0, 28)
skillFrame.BackgroundColor3 = Color3.fromRGB(20, 28, 34)
skillFrame.BackgroundTransparency = 0.14
skillFrame.Parent = skillContainer
addCorner(skillFrame, 14)
local skillFrameStroke = Instance.new("UIStroke")
skillFrameStroke.Color = Color3.fromRGB(72, 210, 155)
skillFrameStroke.Thickness = 2
skillFrameStroke.Parent = skillFrame

type SkillPill = {
	Box: Frame,
	Title: TextLabel,
	Sub: TextLabel,
	CdFill: Frame,
}

local function makeSkillPill(xPos: number, width: number, keyText: string, labelText: string): SkillPill
	local box = Instance.new("Frame")
	box.Size = UDim2.fromOffset(width, 54)
	box.Position = UDim2.fromOffset(xPos, 8)
	box.BackgroundColor3 = Color3.fromRGB(30, 42, 40)
	box.ClipsDescendants = true
	box.Parent = skillFrame
	addCorner(box, 10)

	local cdFill = Instance.new("Frame")
	cdFill.Size = UDim2.fromScale(0, 1)
	cdFill.BackgroundColor3 = Color3.fromRGB(255, 145, 75)
	cdFill.BackgroundTransparency = 0.72
	cdFill.BorderSizePixel = 0
	cdFill.ZIndex = 1
	cdFill.Parent = box

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -6, 0, 22)
	title.Position = UDim2.fromOffset(3, 4)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.FredokaOne
	title.TextSize = 14
	title.TextColor3 = Color3.fromRGB(130, 245, 185)
	title.Text = keyText
	title.ZIndex = 2
	title.Parent = box

	local sub = Instance.new("TextLabel")
	sub.Size = UDim2.new(1, -8, 0, 24)
	sub.Position = UDim2.fromOffset(4, 26)
	sub.BackgroundTransparency = 1
	sub.Font = Enum.Font.GothamBold
	sub.TextSize = 11
	sub.TextScaled = true
	sub.TextColor3 = Color3.fromRGB(240, 248, 245)
	sub.Text = labelText
	sub.ZIndex = 2
	sub.Parent = box

	return { Box = box, Title = title, Sub = sub, CdFill = cdFill }
end

local basicPill = makeSkillPill(8, 96, "[M1]", "Raio Vet")
local qPill = makeSkillPill(110, 114, "[Q]", "Pulso Estetoscópio")
local ePill = makeSkillPill(230, 114, "[E]", "Tratamento Vet")
local shiftPill = makeSkillPill(350, 88, "[Shift]", "Esquiva")

local activeCharId = "Hadassa"
local activeAccentColor = Color3.fromRGB(72, 210, 155)
local vetOutfitReady = false
local buffShieldEnds = 0
local buffCleanseEnds = 0
local buffSpeedEnds = 0

type CooldownEntry = { EndsAt: number, Duration: number }
local skillCooldownEnds: { [string]: { [string]: CooldownEntry } } = {}

local function getCharCooldowns(charId: string): { [string]: CooldownEntry }
	local bucket = skillCooldownEnds[charId]
	if not bucket then
		bucket = {
			Q = { EndsAt = 0, Duration = 1 },
			E = { EndsAt = 0, Duration = 1 },
			Shift = { EndsAt = 0, Duration = 1 },
		}
		skillCooldownEnds[charId] = bucket
	end
	return bucket
end

local function updateSkillPillCooldown(pill: SkillPill, keyText: string, entry: CooldownEntry, now: number, isLocked: boolean)
	if isLocked then
		pill.Title.Text = "🔒 " .. keyText
		pill.Title.TextColor3 = Color3.fromRGB(145, 155, 160)
		pill.Sub.TextColor3 = Color3.fromRGB(160, 170, 175)
		pill.Box.BackgroundTransparency = 0.45
		pill.CdFill.Size = UDim2.fromScale(0, 1)
		return
	end

	pill.Box.BackgroundTransparency = 0
	pill.Sub.TextColor3 = Color3.fromRGB(242, 248, 246)
	local rem = entry.EndsAt - now
	if rem > 0 then
		pill.Title.Text = string.format("%.1fs", rem)
		pill.Title.TextColor3 = Color3.fromRGB(255, 185, 110)
		local frac = math.clamp(rem / math.max(0.01, entry.Duration), 0, 1)
		pill.CdFill.Size = UDim2.fromScale(frac, 1)
	else
		pill.Title.Text = keyText
		pill.Title.TextColor3 = activeAccentColor
		pill.CdFill.Size = UDim2.fromScale(0, 1)
	end
end

RunService.Heartbeat:Connect(function()
	local now = os.clock()
	local cds = getCharCooldowns(activeCharId)

	-- Atualiza cor e estado de bloqueio das 4 habilidades
	if vetOutfitReady then
		basicPill.Box.BackgroundTransparency = 0
		basicPill.Title.Text = "[M1]"
		basicPill.Title.TextColor3 = activeAccentColor
		basicPill.Sub.TextColor3 = Color3.fromRGB(242, 248, 246)
	else
		basicPill.Box.BackgroundTransparency = 0.45
		basicPill.Title.Text = "🔒 [M1]"
		basicPill.Title.TextColor3 = Color3.fromRGB(145, 155, 160)
		basicPill.Sub.TextColor3 = Color3.fromRGB(160, 170, 175)
	end

	updateSkillPillCooldown(qPill, "[Q]", cds.Q, now, not vetOutfitReady)
	updateSkillPillCooldown(ePill, "[E]", cds.E, now, not vetOutfitReady)
	updateSkillPillCooldown(shiftPill, "[Shift]", cds.Shift, now, false)

	-- Atualiza banner de buffs ativos ou aviso pré-guarda-roupa
	if not vetOutfitReady then
		buffBanner.Visible = true
		buffBanner.Text = "🔒 Vista o traje no Guarda-Roupa"
		buffBanner.TextColor3 = Color3.fromRGB(255, 225, 145)
	else
		local tags: { string } = {}
		if now < buffShieldEnds then
			table.insert(tags, string.format("🛡️ -50%% %.0fs", buffShieldEnds - now))
		end
		if now < buffCleanseEnds then
			table.insert(tags, string.format("💚 Detox %.0fs", buffCleanseEnds - now))
		end
		if now < buffSpeedEnds then
			table.insert(tags, string.format("⚡ Vel+ %.0fs", buffSpeedEnds - now))
		end
		if #tags > 0 then
			buffBanner.Visible = true
			buffBanner.Text = table.concat(tags, " | ")
			buffBanner.TextColor3 = Color3.fromRGB(160, 250, 215)
		else
			buffBanner.Visible = false
		end
	end
end)

-- =========================================================================
-- 4. CAIXA DE DIÁLOGO (Consome Espaço & Clique sem pular, sem atacar e sem interferir em botões!)
-- =========================================================================
local dlgFrame = Instance.new("Frame")
dlgFrame.Size = UDim2.new(0.62, 0, 0, 134)
dlgFrame.Position = UDim2.new(0.19, 0, 1, -242)
dlgFrame.BackgroundColor3 = Color3.fromRGB(20, 28, 34)
dlgFrame.BackgroundTransparency = 0.06
dlgFrame.Visible = false
dlgFrame.Parent = gui
addCorner(dlgFrame, 16)
addStroke(dlgFrame, Color3.fromRGB(110, 235, 175), 2.5)

local dlgSpeaker = Instance.new("TextLabel")
dlgSpeaker.Size = UDim2.new(1, -30, 0, 30)
dlgSpeaker.Position = UDim2.fromOffset(18, 10)
dlgSpeaker.BackgroundTransparency = 1
dlgSpeaker.Font = Enum.Font.FredokaOne
dlgSpeaker.TextSize = 22
dlgSpeaker.TextXAlignment = Enum.TextXAlignment.Left
dlgSpeaker.Parent = dlgFrame

local dlgText = Instance.new("TextLabel")
dlgText.Size = UDim2.new(1, -36, 0, 68)
dlgText.Position = UDim2.fromOffset(18, 42)
dlgText.BackgroundTransparency = 1
dlgText.Font = Enum.Font.GothamMedium
dlgText.TextSize = 18
dlgText.TextWrapped = true
dlgText.TextXAlignment = Enum.TextXAlignment.Left
dlgText.TextYAlignment = Enum.TextYAlignment.Top
dlgText.TextColor3 = Color3.fromRGB(245, 250, 248)
dlgText.Parent = dlgFrame

local dlgHint = Instance.new("TextLabel")
dlgHint.Size = UDim2.new(1, -24, 0, 20)
dlgHint.Position = UDim2.new(0, 12, 1, -24)
dlgHint.BackgroundTransparency = 1
dlgHint.Font = Enum.Font.GothamBold
dlgHint.TextSize = 13
dlgHint.TextXAlignment = Enum.TextXAlignment.Right
dlgHint.TextColor3 = Color3.fromRGB(170, 225, 195)
dlgHint.Text = "Clique ou aperte [Espaço] para continuar ▶"
dlgHint.Parent = dlgFrame

-- Botão invisível na caixa de diálogo permite clicar diretamente nela para avançar
local dlgClickCatcher = Instance.new("TextButton")
dlgClickCatcher.Name = "ClickCatcher"
dlgClickCatcher.Size = UDim2.fromScale(1, 1)
dlgClickCatcher.BackgroundTransparency = 1
dlgClickCatcher.Text = ""
dlgClickCatcher.ZIndex = 5
dlgClickCatcher.Parent = dlgFrame

-- =========================================================================
-- 5. POPUP DO MAPA DOS REINOS DOS SONHOS ([M] ou Botão Topo Direito)
-- =========================================================================
local mapModal = Instance.new("Frame")
mapModal.Size = UDim2.fromOffset(490, 330)
mapModal.Position = UDim2.new(0.5, -245, 0.5, -165)
mapModal.BackgroundColor3 = Color3.fromRGB(22, 36, 32)
mapModal.Active = true
mapModal.Visible = false
mapModal.ZIndex = 10
mapModal.Parent = gui
addCorner(mapModal, 18)
addStroke(mapModal, Color3.fromRGB(105, 235, 170), 3)

local mapTitle = Instance.new("TextLabel")
mapTitle.Size = UDim2.new(1, -24, 0, 40)
mapTitle.Position = UDim2.fromOffset(12, 12)
mapTitle.BackgroundTransparency = 1
mapTitle.Font = Enum.Font.FredokaOne
mapTitle.TextSize = 24
mapTitle.TextColor3 = Color3.fromRGB(125, 250, 185)
mapTitle.Text = "🗺️ Mapa dos Reinos dos Sonhos"
mapTitle.ZIndex = 11
mapTitle.Parent = mapModal

local WORLD_REGIONS = {
	{ Key = "Vila Natalina do Rock", Label = "1. Vila Natalina do Rock (Ozzy)", DefaultIcon = "🎄" },
	{ Key = "Bosque do Caju", Label = "2. Bosque do Caju (Caju & Milo Miloide)", DefaultIcon = "🌿" },
	{ Key = "Templo do Sol", Label = "3. Templo do Sol & da Sabedoria (Atena & Apolo)", DefaultIcon = "☀️" },
	{ Key = "Cidade das Estrelas", Label = "4. Cidade das Estrelas (Madonna & Gamora)", DefaultIcon = "⭐" },
	{ Key = "Fortaleza Real", Label = "5. Fortaleza Real das Sementes (Lord)", DefaultIcon = "🌻" },
	{ Key = "Nuvem do Berçário", Label = "6. Nuvem do Berçário (Otto)", DefaultIcon = "☁️" },
}

local mapBody = Instance.new("TextLabel")
mapBody.Size = UDim2.new(1, -36, 0, 206)
mapBody.Position = UDim2.fromOffset(18, 56)
mapBody.BackgroundTransparency = 1
mapBody.Font = Enum.Font.GothamMedium
mapBody.TextSize = 16
mapBody.TextWrapped = true
mapBody.TextYAlignment = Enum.TextYAlignment.Top
mapBody.TextXAlignment = Enum.TextXAlignment.Left
mapBody.TextColor3 = Color3.fromRGB(240, 250, 245)
mapBody.Text = "🎄 1. Vila Natalina do Rock (Ozzy)\n🌿 2. Bosque do Caju (Caju & Milo Miloide)\n☀️ 3. Templo do Sol & da Sabedoria (Atena & Apolo)\n⭐ 4. Cidade das Estrelas (Madonna & Gamora)\n🌻 5. Fortaleza Real das Sementes (Lord)\n☁️ 6. Nuvem do Berçário (Otto)\n☣️ Arena Final: Patógeno Zero"
mapBody.ZIndex = 11
mapBody.Parent = mapModal

local function syncPromptVisibility()
	player:SetAttribute("MapOpen", mapModal.Visible)
	ProximityPromptService.Enabled = (not dlgFrame.Visible) and (not mapModal.Visible)
end

local function openWorldMap(unlockedRegions: { string }?)
	if unlockedRegions and #unlockedRegions > 0 then
		local lines: { string } = {}
		for _, reg in ipairs(WORLD_REGIONS) do
			local matchedEntry: string? = nil
			for _, entry in ipairs(unlockedRegions) do
				if string.find(entry, reg.Key, 1, true) then
					matchedEntry = entry
					break
				end
			end
			if matchedEntry then
				local isDone = string.find(matchedEntry, "Concluíd", 1, true) ~= nil
				local icon = if isDone then "✅" else "🔓"
				local suffix = if isDone then " — Concluída!" else " — PRÓXIMO!"
				table.insert(lines, icon .. " " .. reg.Label .. suffix)
			else
				table.insert(lines, "🔒 " .. reg.Label)
			end
		end
		table.insert(lines, "☣️ Arena Final: Patógeno Zero")
		mapBody.Text = table.concat(lines, "\n")
	end
	mapModal.Visible = true
	syncPromptVisibility()
end

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.fromOffset(160, 40)
closeBtn.Position = UDim2.new(0.5, -80, 1, -54)
closeBtn.BackgroundColor3 = Color3.fromRGB(72, 205, 145)
closeBtn.Font = Enum.Font.FredokaOne
closeBtn.TextSize = 18
closeBtn.TextColor3 = Color3.fromRGB(18, 32, 24)
closeBtn.Text = "Fechar Mapa"
closeBtn.ZIndex = 11
closeBtn.Parent = mapModal
addCorner(closeBtn, 10)
closeBtn.MouseButton1Click:Connect(function()
	mapModal.Visible = false
	syncPromptVisibility()
end)

mapBtn.MouseButton1Click:Connect(function()
	mapModal.Visible = not mapModal.Visible
	syncPromptVisibility()
end)

player:GetAttributeChangedSignal("ToggleMapRequest"):Connect(function()
	mapModal.Visible = not mapModal.Visible
	syncPromptVisibility()
end)

local dlgQueue: { any } = {}
local dlgIndex = 0
local pendingMapOnClose: { string }? = nil

local SPEAKER_ICONS: { [string]: string } = {
	Hadassa = "💚 ",
	Ozzy = "🎸 ",
	Narrador = "📖 ",
	Caju = "🐾 ",
	["Milo Miloide"] = "🐾 ",
	Apolo = "☀️ ",
}

local function renderDialogue()
	local line = dlgQueue[dlgIndex]
	if not line then
		dlgFrame.Visible = false
		player:SetAttribute("DialogueOpen", false)
		player:SetAttribute("DialogueClosedAt", os.clock())
		if pendingMapOnClose then
			local regions = pendingMapOnClose
			pendingMapOnClose = nil
			openWorldMap(regions)
		end
		syncPromptVisibility()
		return
	end
	dlgFrame.Visible = true
	player:SetAttribute("DialogueOpen", true)
	local icon = SPEAKER_ICONS[line.Speaker] or "🐱 "
	dlgSpeaker.Text = icon .. line.Speaker
	dlgSpeaker.TextColor3 = line.Color or Color3.fromRGB(255, 255, 255)
	dlgText.Text = line.Text
	syncPromptVisibility()
end

local function advanceDialogue()
	if not dlgFrame.Visible then return end
	dlgIndex += 1
	renderDialogue()
end

dlgClickCatcher.MouseButton1Click:Connect(advanceDialogue)

-- Captura Espaço em prioridade alta quando o diálogo está aberto (impede pular!)
ContextActionService:BindActionAtPriority(
	"HadassaRPG_DialogueSpace",
	function(_name: string, state: Enum.UserInputState)
		if dlgFrame.Visible then
			if state == Enum.UserInputState.Begin then
				advanceDialogue()
			end
			return Enum.ContextActionResult.Sink
		end
		return Enum.ContextActionResult.Pass
	end,
	false,
	Enum.ContextActionPriority.High.Value + 60,
	Enum.KeyCode.Space
)

-- Só avança com clique fora de botões da UI (evita pular diálogo ao clicar em Som ou Mapa!)
UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
	if gameProcessed then return end
	if dlgFrame.Visible and input.UserInputType == Enum.UserInputType.MouseButton1 then
		advanceDialogue()
	end
end)

-- =========================================================================
-- 6. FAROL VISUAL DE OBJETIVO 3D (Guia sutil e fofo para nunca se perder!)
-- =========================================================================
local beacon = Instance.new("Part")
beacon.Name = "ObjectiveBeacon"
beacon.Shape = Enum.PartType.Cylinder
beacon.Size = Vector3.new(18, 2.2, 2.2)
beacon.Color = Color3.fromRGB(95, 245, 175)
beacon.Material = Enum.Material.Neon
beacon.Transparency = 0.72
beacon.Anchored = true
beacon.CanCollide = false
beacon.CanQuery = false
beacon.CanTouch = false
beacon.Parent = nil

-- =========================================================================
-- 7. EVENTOS DO SERVIDOR
-- =========================================================================
Remotes.Get("DialogueShow").OnClientEvent:Connect(function(lines: { any }, options: any?)
	dlgQueue = lines
	dlgIndex = 1
	pendingMapOnClose = if typeof(options) == "table" and options.OpenMapOnClose then options.OpenMapOnClose else nil
	renderDialogue()
end)

Remotes.Get("ObjectiveUpdate").OnClientEvent:Connect(function(title: string, subtitle: string, waypointPos: Vector3?)
	objTitle.Text = title
	objSub.Text = subtitle
	if waypointPos then
		beacon.CFrame = CFrame.new(waypointPos.X, waypointPos.Y + 5, waypointPos.Z) * CFrame.Angles(0, 0, math.rad(90))
		beacon.Parent = workspace
	else
		beacon.Parent = nil
	end
end)

Remotes.Get("ShowWorldMap").OnClientEvent:Connect(function(unlockedRegions: { string }?)
	openWorldMap(unlockedRegions)
end)

Remotes.Get("PartyUpdated").OnClientEvent:Connect(function(state: any)
	local now = os.clock()
	if state.ActiveId then
		activeCharId = state.ActiveId
	end
	vetOutfitReady = state.VetOutfitEquipped == true
	buffShieldEnds = now + (state.ShieldRemaining or 0)
	buffCleanseEnds = now + (state.CleanseRemaining or 0)
	buffSpeedEnds = now + (state.SpeedRemaining or 0)

	if state.InCombat then
		modePill.Text = "⚔️ Em Batalha — IA Aliada Ativa"
		modePill.TextColor3 = Color3.fromRGB(255, 165, 120)
	else
		modePill.Text = "🐾 Exploração — Seguindo em Fila"
		modePill.TextColor3 = Color3.fromRGB(130, 245, 185)
	end

	for _, m in ipairs(state.Members) do
		local card = slotCards[m.SlotKey]
		if card then
			local arrow = if m.SlotKey == "Up" then "↑" elseif m.SlotKey == "Left" then "←" elseif m.SlotKey == "Right" then "→" else "↓"
			card.CharId = m.Id
			card.NameLbl.Text = arrow .. " " .. m.DisplayName
			card.HpLbl.Text = tostring(m.HP) .. "/" .. tostring(m.MaxHP)

			local ratio = math.clamp(m.HP / math.max(1, m.MaxHP), 0, 1)
			card.HpFill.Size = UDim2.fromScale(ratio, 1)
			if ratio > 0.55 then
				card.HpFill.BackgroundColor3 = Color3.fromRGB(85, 225, 155)
			elseif ratio > 0.25 then
				card.HpFill.BackgroundColor3 = Color3.fromRGB(245, 195, 75)
			else
				card.HpFill.BackgroundColor3 = Color3.fromRGB(240, 80, 90)
			end

			if m.Id == state.ActiveId then
				local accent = m.AccentColor or Color3.fromRGB(72, 210, 155)
				activeAccentColor = accent
				card.Stroke.Color = accent
				card.Stroke.Thickness = 3
				card.Frame.BackgroundColor3 = if m.Id == "Ozzy" then Color3.fromRGB(54, 28, 36) else Color3.fromRGB(30, 56, 46)

				-- Atualiza toda a identidade visual e nomes da barra de habilidades para o personagem ativo!
				charBanner.Text = (m.Icon or "✨") .. " " .. m.DisplayName .. " — " .. (m.Role or "")
				charBanner.TextColor3 = accent
				charBanner.BackgroundColor3 = if m.Id == "Ozzy" then Color3.fromRGB(46, 22, 30) else Color3.fromRGB(22, 40, 34)
				bannerStroke.Color = accent
				skillFrameStroke.Color = accent

				local pillBg = if m.Id == "Ozzy" then Color3.fromRGB(44, 28, 35) else Color3.fromRGB(26, 42, 38)
				basicPill.Box.BackgroundColor3 = pillBg
				qPill.Box.BackgroundColor3 = pillBg
				ePill.Box.BackgroundColor3 = pillBg
				shiftPill.Box.BackgroundColor3 = pillBg

				basicPill.Sub.Text = m.BasicName or (if m.Id == "Ozzy" then "Acorde Rock" else "Raio Vet")
				qPill.Sub.Text = m.SkillQName or "Especial"
				ePill.Sub.Text = m.SkillEName or "Suporte"
			else
				card.Stroke.Color = Color3.fromRGB(90, 105, 115)
				card.Stroke.Thickness = 1.5
				card.Frame.BackgroundColor3 = Color3.fromRGB(26, 32, 38)
			end
		end
	end
end)

Remotes.Get("CombatFeedback").OnClientEvent:Connect(function(eventType: string, payload: any)
	if typeof(payload) ~= "table" then return end

	if eventType == "Cooldown" and payload.Skill and payload.Duration then
		local targetChar = payload.CharId or activeCharId
		getCharCooldowns(targetChar)[payload.Skill] = {
			EndsAt = os.clock() + payload.Duration,
			Duration = payload.Duration,
		}
		return
	end
	if eventType ~= "Damage" and eventType ~= "Heal" and eventType ~= "Status" then return end
	if typeof(payload.Position) ~= "Vector3" then return end

	local anchor = Instance.new("Part")
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.Transparency = 1
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Position = payload.Position
	anchor.Parent = workspace

	local bb = Instance.new("BillboardGui")
	bb.Size = if eventType == "Status" then UDim2.fromOffset(210, 36) else UDim2.fromOffset(115, 38)
	bb.AlwaysOnTop = true
	bb.Parent = anchor

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.FredokaOne
	lbl.TextScaled = true
	lbl.TextStrokeTransparency = 0.22
	if eventType == "Status" then
		lbl.TextColor3 = payload.Color or Color3.fromRGB(255, 230, 130)
		lbl.Text = tostring(payload.Text or "")
	elseif eventType == "Heal" then
		lbl.TextColor3 = Color3.fromRGB(95, 250, 165)
		lbl.Text = "+" .. tostring(payload.Amount)
	else
		lbl.TextColor3 = payload.Color or Color3.fromRGB(255, 220, 90)
		lbl.Text = "-" .. tostring(payload.Amount) .. (if payload.Shielded then " 🛡️" else "")
	end
	lbl.Parent = bb

	-- Sobe suavemente antes de sumir
	task.spawn(function()
		for _ = 1, 20 do
			if not anchor.Parent then break end
			anchor.Position += Vector3.new(0, 0.11, 0)
			task.wait(0.03)
		end
	end)
	Debris:AddItem(anchor, if eventType == "Status" then 1.05 else 0.8)
end)
