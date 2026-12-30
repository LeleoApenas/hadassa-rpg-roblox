--!strict
-- DialogueData.luau
-- Diálogos revisados do Capítulo 1: Prólogo, Antiga Lenda, 5 NPCs Gatos da Vila e Notebook.
-- Os demais companheiros (Caju, Milo, Atena, Apolo, Madonna, Gamora, Lord e Otto) ficam em suas próprias regiões e capítulos!

local DialogueData = {}

export type DialogueLine = {
	Speaker: string,
	Color: Color3,
	Text: string,
}

local COLOR_OZZY = Color3.fromRGB(255, 110, 110)
local COLOR_HADASSA = Color3.fromRGB(95, 230, 165)
local COLOR_NARRATOR = Color3.fromRGB(255, 225, 120)
local COLOR_NPC = Color3.fromRGB(255, 205, 125)

DialogueData.IntroBedroom = {
	{
		Speaker = "Ozzy",
		Color = COLOR_OZZY,
		Text = "Miau! Hadassa, pausa esse Roblox aí agora! Tem alguma coisa muito estranha acontecendo lá fora!",
	},
	{
		Speaker = "Hadassa",
		Color = COLOR_HADASSA,
		Text = "Calma, Ozzy! O que houve? Deixa eu dar uma olhada lá fora...",
	},
	{
		Speaker = "Narrador",
		Color = COLOR_NARRATOR,
		Text = "Use WASD para andar e aperte [F] na porta ao fundo do quarto para sair para a Vila Natalina do Rock.",
	},
}

DialogueData.LaptopInspect = {
	{
		Speaker = "Hadassa",
		Color = COLOR_HADASSA,
		Text = "Meu notebook! Eu tava bem no meio de uma partida de Roblox... Mas os Reinos dos Sonhos precisam de mim agora!",
	},
}

DialogueData.OutsideLegend = {
	{
		Speaker = "Ozzy",
		Color = COLOR_OZZY,
		Text = "Olha o céu e os moradores da nossa vila... uma névoa verde-roxa tomou conta de tudo e bloqueou o portão para os outros reinos!",
	},
	{
		Speaker = "Ozzy",
		Color = COLOR_OZZY,
		Text = "Espera... essa névoa brilhante... não pode ser! É a ANTIGA LENDA DO PATÓGENO ZERO! Se ela voltou aqui, os outros reinos e toda a nossa família também devem estar em perigo!",
	},
	{
		Speaker = "Hadassa",
		Color = COLOR_HADASSA,
		Text = "O Patógeno Zero?! Se ele voltou e espalhou esporos pelos Reinos dos Sonhos, eu preciso agir agora! Vou voltar pro quarto e vestir minha roupa de Veterinária!",
	},
	{
		Speaker = "Ozzy",
		Color = COLOR_OZZY,
		Text = "Boa! Volta pela porta da nossa casa verde, veste o jaleco no guarda-roupa e eu já pego minha guitarra-machado vermelha!",
	},
}

DialogueData.OutfitEquipped = {
	{
		Speaker = "Hadassa",
		Color = COLOR_HADASSA,
		Text = "Jaleco verde-menta pronto, estetoscópio mágico pronto e poções na bolsa! Agora ninguém para a gente.",
	},
	{
		Speaker = "Ozzy",
		Color = COLOR_OZZY,
		Text = "Hehe, olha só essa guitarra-machado vermelha e meu gorro natalino! Bora lá pra fora limpar os micróbios na frente do portão!",
	},
	{
		Speaker = "Narrador",
		Color = COLOR_NARRATOR,
		Text = "Combate Liberado! [M1] Ataque | [Q] Especial | [E] Suporte (Cura Vet / Escudo Rock) | [Shift] Esquiva | [↑/←] ou clique nos cards para trocar!",
	},
}

DialogueData.Chapter1Victory = {
	{
		Speaker = "Ozzy",
		Color = COLOR_OZZY,
		Text = "ISSO AÍ! Mandamos muito bem, Hadassa! A barreira de esporos sumiu e a Vila Natalina do Rock voltou a brilhar!",
	},
	{
		Speaker = "Hadassa",
		Color = COLOR_HADASSA,
		Text = "A nossa vila está salva, mas a névoa se espalhou por todos os Reinos dos Sonhos... Vamos viajar de região em região para encontrar e curar cada um da nossa família, começando pelo Bosque do Caju!",
	},
	{
		Speaker = "Narrador",
		Color = COLOR_NARRATOR,
		Text = "Capítulo 1 Concluído! Aperte [M] a qualquer momento para abrir o Mapa dos Reinos dos Sonhos — próximo destino: Bosque do Caju (Capítulo 2)!",
	},
}

DialogueData.CatNPCs = {
	TioNoelton = {
		Before = {
			{ Speaker = "Tio Noelton", Color = COLOR_NPC, Text = "Ho-ho-miau, Hadassa! Meus bigodes arrepiaram todos! Fazia cem anos que não víamos esses esporos da Lenda do Patógeno Zero..." },
			{ Speaker = "Tio Noelton", Color = COLOR_NPC, Text = "Só uma verdadeira Guardiã Veterinária com aliados unidos pode deter essa praga antiga!" },
		},
		After = {
			{ Speaker = "Tio Noelton", Color = COLOR_NPC, Text = "Você brilhou, doutora Hadassa! O céu estrelado e as luzes dos chalés voltaram a brilhar na neve! Leva meu abraço natalino pro Bosque do Caju!" },
		},
	},
	BibiBaixista = {
		Before = {
			{ Speaker = "Bibi Baixista", Color = COLOR_NPC, Text = "Tentei espantar aqueles micróbios tocando no volume máximo, mas eles se adaptaram ao meu som!" },
			{ Speaker = "Bibi Baixista", Color = COLOR_NPC, Text = "Você e o Ozzy juntos têm a mistura certa — mostra o poder dessa guitarra-machado vermelha!" },
		},
		After = {
			{ Speaker = "Bibi Baixista", Color = COLOR_NPC, Text = "QUE SOLO FOI AQUELE DO OZZY?! Quando vocês voltarem vitoriosos, o show da vitória é por nossa conta!" },
		},
	},
	Baterino = {
		Before = {
			{ Speaker = "Baterino", Color = COLOR_NPC, Text = "Tum-pá! Ouvi dizer que lá longe, no Templo da Atena e do Apolo, existe uma profecia antiga sobre como vencer a Supercepa do Patógeno Zero!" },
		},
		After = {
			{ Speaker = "Baterino", Color = COLOR_NPC, Text = "Tum-dum-tsss! A vila tá salva e o portão abriu! Corre pro Bosque do Caju encontrar a Caju e o Milo Miloide!" },
		},
	},
	DonaCanela = {
		Before = {
			{ Speaker = "Dona Canela", Color = COLOR_NPC, Text = "Que susto, Hadassa! Desde que essa névoa fechou o portão, ficamos sem notícias dos outros reinos — tomara que a Caju, o Milo e toda a família estejam seguros nas regiões deles!" },
			{ Speaker = "Dona Canela", Color = COLOR_NPC, Text = "Toma um leite quentinho aqui na minha barraquinha antes de partir!" },
		},
		After = {
			{ Speaker = "Dona Canela", Color = COLOR_NPC, Text = "O ar da vila já ficou limpinho de novo! Agora que o caminho abriu, boa viagem pelos Reinos dos Sonhos — sempre tem leite quente te esperando aqui!" },
		},
	},
	Riff = {
		Before = {
			{ Speaker = "Riff (Mini-Fã)", Color = COLOR_NPC, Text = "Miau!! O Ozzy vai pegar a guitarra-machado vermelha?! Posso ver vocês dois lutando?!" },
		},
		After = {
			{ Speaker = "Riff (Mini-Fã)", Color = COLOR_NPC, Text = "EU SABIA!! A Hadassa e o Ozzy são a dupla mais épica de todos os Reinos dos Sonhos!!" },
		},
	},
}

return DialogueData
