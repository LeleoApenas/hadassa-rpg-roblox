--!strict
-- StoryManager.luau
-- Fluxo narrativo revisado do Capítulo 1:
-- Notebook interativo, 5 NPCs gatos da vila com falas antes/depois (demais pets ficam em suas próprias regiões!),
-- música dinâmica entrando automaticamente em Battle no combate, e farol visual de objetivo!

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local DialogueData = require(ReplicatedStorage.Shared.DialogueData)
local GameConfig = require(ReplicatedStorage.Shared.GameConfig)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local MapBuilder = require(ServerScriptService.MapBuilder)

local StoryManager = {}

type StoryState = {
	Step: number, -- 1: IntroQuarto, 2: VerLaFora, 3: BatalhaTutorial, 5: Concluido
	Zone: string,
}

local playerStates: { [Player]: StoryState } = {}

local function setObjective(player: Player, title: string, subtitle: string, waypoint: Vector3?)
	Remotes.Get("ObjectiveUpdate"):FireClient(player, title, subtitle, waypoint)
end

local function showDialogue(player: Player, lines: any, options: any?)
	Remotes.Get("DialogueShow"):FireClient(player, lines, options)
end

local function setMusic(player: Player, stateName: string)
	Remotes.Get("MusicStateChanged"):FireClient(player, stateName)
end

local function playSFX(player: Player, sfxName: string)
	Remotes.Get("PlaySFX"):FireClient(player, sfxName)
end

function StoryManager.Init(mapHandles: any, partyManager: any, combatServer: any)
	-- Conecta callbacks de combate e mudança automática da trilha sonora ao engajar inimigos!
	partyManager.SetCombatCallbacks(
		function(player: Player, allyId: string, targetPos: Vector3)
			combatServer.PerformBasicFrom(player, allyId, targetPos)
		end,
		function(player: Player, allyId: string)
			combatServer.PerformSkillQFrom(player, allyId)
		end,
		function(player: Player, inCombat: boolean)
			local st = playerStates[player]
			if not st or st.Zone ~= "Village" then return end
			if inCombat then
				setMusic(player, "Battle")
			elseif st.Step >= 5 then
				setMusic(player, "VillagePurified")
			else
				setMusic(player, "VillageMist")
			end
		end
	)

	local lastDoorUse: { [Player]: number } = {}

	local function onPlayerAdded(player: Player)
		if playerStates[player] then return end
		playerStates[player] = { Step = 1, Zone = "Bedroom" }
		partyManager.SpawnForPlayer(player)

		task.delay(0.8, function()
			if not player.Parent then return end
			partyManager.SyncParty(player)
			Remotes.Get("ZoneChanged"):FireClient(player, "Bedroom")
			setMusic(player, "Bedroom")
			showDialogue(player, DialogueData.IntroBedroom)
			setObjective(
				player,
				"Capítulo 1: O Retorno da Lenda",
				"Saia do quarto pela porta ao fundo (F) para ver o que houve lá fora.",
				GameConfig.Positions.DoorInside
			)
		end)
	end

	Players.PlayerAdded:Connect(onPlayerAdded)
	-- Garante inicialização mesmo no Play Solo (F5) se o jogador entrou antes do PlayerAdded conectar!
	for _, existingPlayer in ipairs(Players:GetPlayers()) do
		task.spawn(onPlayerAdded, existingPlayer)
	end

	Players.PlayerRemoving:Connect(function(player: Player)
		playerStates[player] = nil
		lastDoorUse[player] = nil
	end)

	-- Notebook no quarto (interação fofa opcional!)
	if mapHandles.LaptopPrompt then
		mapHandles.LaptopPrompt.Triggered:Connect(function(player: Player)
			showDialogue(player, DialogueData.LaptopInspect)
		end)
	end

	-- 5 NPCs Gatos Natalinos e Rockeiros
	for npcId, prompt in pairs(mapHandles.CatNPCPrompts) do
		prompt.Triggered:Connect(function(player: Player)
			local st = playerStates[player]
			local npcLines = DialogueData.CatNPCs[npcId]
			if not npcLines then return end
			playSFX(player, "CatMeow")
			if st and st.Step >= 5 then
				showDialogue(player, npcLines.After)
			else
				showDialogue(player, npcLines.Before)
			end
		end)
	end

	-- Porta do Quarto -> Vila Natalina do Rock
	mapHandles.DoorToVillagePrompt.Triggered:Connect(function(player: Player)
		local st = playerStates[player]
		if not st then return end
		local now = os.clock()
		if now - (lastDoorUse[player] or 0) < 0.5 then return end
		lastDoorUse[player] = now

		st.Zone = "Village"
		playSFX(player, "DoorBell")
		partyManager.TeleportParty(player, GameConfig.Positions.VillageSpawn)
		Remotes.Get("ZoneChanged"):FireClient(player, "Village")

		if st.Step == 1 then
			st.Step = 2
			mapHandles.WardrobePrompt.Enabled = true
			setMusic(player, "VillageMist")
			showDialogue(player, DialogueData.OutsideLegend)
			setObjective(
				player,
				"A Antiga Lenda Voltou!",
				"Volte à casa verde (F) e vista seu jaleco de Veterinária no guarda-roupa! (Fale com os gatos se quiser.)",
				GameConfig.Positions.DoorOutside
			)
		elseif st.Step == 2 then
			setMusic(player, "VillageMist")
			setObjective(
				player,
				"A Antiga Lenda Voltou!",
				"Volte à casa verde à esquerda (F) e vista seu jaleco de Veterinária no guarda-roupa!",
				GameConfig.Positions.DoorOutside
			)
		elseif st.Step == 3 then
			setMusic(player, "VillageMist")
			setObjective(
				player,
				"Proteja a Vila Natalina do Rock",
				"Avance até o portão ao norte e derrote os Micróbios e a Cepa Pioneira (Alfa)!",
				GameConfig.Positions.BattleCenter
			)
		elseif st.Step >= 5 then
			setMusic(player, "VillagePurified")
			setObjective(player, "Capítulo 1 Concluído!", "Converse com os gatos comemorando ou aperte [M] para ver o Mapa dos Reinos dos Sonhos!", nil)
		else
			setMusic(player, "VillageMist")
		end
	end)

	-- Porta da Vila -> Quarto da Hadassa
	mapHandles.DoorToBedroomPrompt.Triggered:Connect(function(player: Player)
		local st = playerStates[player]
		local now = os.clock()
		if now - (lastDoorUse[player] or 0) < 0.5 then return end
		lastDoorUse[player] = now

		if st then st.Zone = "Bedroom" end
		playSFX(player, "DoorBell")
		partyManager.TeleportParty(player, GameConfig.Positions.BedroomDoorReturn)
		Remotes.Get("ZoneChanged"):FireClient(player, "Bedroom")
		setMusic(player, "Bedroom")
		if st and st.Step == 2 then
			setObjective(
				player,
				"Hora de Se Preparar!",
				"Interaja com o guarda-roupa verde-menta à esquerda (F) para vestir sua roupa de Veterinária!",
				GameConfig.Positions.WardrobePos
			)
		elseif st and st.Step == 3 then
			setObjective(
				player,
				"Proteja a Vila Natalina do Rock",
				"Saia pela porta (F) e derrote os Micróbios na frente do portão! (Troque entre Hadassa ↑ e Ozzy ←!)",
				GameConfig.Positions.DoorInside
			)
		end
	end)

	-- Guarda-Roupa: Vestir Roupa de Veterinária + Equipar Ozzy!
	mapHandles.WardrobePrompt.Triggered:Connect(function(player: Player)
		local st = playerStates[player]
		if not st or st.Step ~= 2 then return end

		st.Step = 3
		mapHandles.WardrobePrompt.Enabled = false
		playSFX(player, "Transform")
		partyManager.EquipVetOutfit(player)
		showDialogue(player, DialogueData.OutfitEquipped)
		setObjective(
			player,
			"Proteja a Vila Natalina do Rock",
			"Saia pela porta (F) e derrote os Micróbios na frente do portão! (Troque entre Hadassa ↑ e Ozzy ←!)",
			GameConfig.Positions.DoorInside
		)

		combatServer.SpawnChapter1Wave(function()
			MapBuilder.SetVillageMood(true)
			if mapHandles.SporeBarrier then
				local spores = mapHandles.SporeBarrier:FindFirstChild("BarrierSpores")
				if spores and spores:IsA("ParticleEmitter") then
					spores.Enabled = false
				end
				local purify = Instance.new("ParticleEmitter")
				purify.Color = ColorSequence.new(Color3.fromRGB(105, 255, 185), Color3.fromRGB(255, 232, 115))
				purify.Size = NumberSequence.new(1.2, 0.2)
				purify.Rate = 0
				purify.Speed = NumberRange.new(10, 22)
				purify.Lifetime = NumberRange.new(0.8, 1.5)
				purify.Parent = mapHandles.SporeBarrier
				purify:Emit(65)
				Debris:AddItem(purify, 2.2)
				mapHandles.SporeBarrier.Transparency = 1
				mapHandles.SporeBarrier.CanCollide = false
				mapHandles.SporeBarrier.CanQuery = false
			end

			for _, p in ipairs(Players:GetPlayers()) do
				local pst = playerStates[p]
				if pst and pst.Step == 3 then
					pst.Step = 5
					playSFX(p, "Victory")
					setMusic(p, "VillagePurified")

					-- Abre o Mapa automaticamente só depois que a Hadassa terminar de ler o diálogo de vitória!
					showDialogue(p, DialogueData.Chapter1Victory, {
						OpenMapOnClose = { "Vila Natalina do Rock (Concluída)", "Bosque do Caju (Próximo!)" },
					})
					setObjective(p, "Capítulo 1 Concluído!", "Converse com os gatos comemorando ou aperte [M] para ver o Mapa dos Reinos dos Sonhos!", nil)
				end
			end
		end)
	end)
end

return StoryManager
