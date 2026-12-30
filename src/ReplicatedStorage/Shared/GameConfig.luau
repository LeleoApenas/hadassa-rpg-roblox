--!strict
-- GameConfig.luau
-- Configurações centrais do Capítulo 1: Hadassa + Ozzy, tipos de dano, inimigos e coordenadas revisadas.

local GameConfig = {}

GameConfig.DamageTypes = {
	Physical = { Name = "Físico", Color = Color3.fromRGB(255, 145, 50) },
	Sonic = { Name = "Sônico / Gelo", Color = Color3.fromRGB(90, 190, 255) },
	Solar = { Name = "Solar / Luz", Color = Color3.fromRGB(255, 220, 80) },
	Nature = { Name = "Natureza / Vet", Color = Color3.fromRGB(80, 220, 130) },
}

-- Definição dos personagens jogáveis (Party de até 4: Setas ↑ ← → ↓)
GameConfig.Characters = {
	Hadassa = {
		Id = "Hadassa",
		DisplayName = "Hadassa",
		Icon = "💚",
		Role = "Guardiã Veterinária",
		SlotKey = "Up", -- Seta ↑
		DamageType = "Nature",
		MaxHP = 120,
		WalkSpeed = 19,
		BasicName = "Raio Vet",
		BasicDamage = 18,
		BasicRange = 26,
		BasicCooldown = 0.40,
		BasicSplashRadius = 0,
		BasicTeamHeal = 2, -- Cada acerto revigora +2 HP do time!
		SkillQName = "Pulso Estetoscópio",
		SkillQDamage = 38,
		SkillQRadius = 16,
		SkillQCooldown = 5.0,
		SkillQHeal = 18,
		SkillQStun = 0,
		SkillQKnockback = 18,
		SkillEName = "Tratamento Vet",
		SkillEHeal = 50,
		SkillECooldown = 7.0,
		SkillECleanseDuration = 3.0, -- Imune a poças tóxicas por 3s!
		SkillEShieldDuration = 0,
		SkillESpeedBoostDuration = 0,
		AccentColor = Color3.fromRGB(72, 210, 155), -- Verde favorito da Hadassa!
	},
	Ozzy = {
		Id = "Ozzy",
		DisplayName = "Ozzy",
		FullName = "Ozzy Osbourne Natalino Gatorino",
		Icon = "🎸",
		Role = "Bardo do Rock / Natalino",
		SlotKey = "Left", -- Seta ←
		DamageType = "Sonic",
		MaxHP = 110,
		WalkSpeed = 21.5,
		BasicName = "Acorde Rock",
		BasicDamage = 24,
		BasicRange = 22,
		BasicCooldown = 0.34,
		BasicSplashRadius = 6.0, -- Onda sonora acerta inimigos colados no alvo!
		BasicTeamHeal = 0,
		SkillQName = "Solo Natalino",
		SkillQDamage = 52,
		SkillQRadius = 20,
		SkillQCooldown = 6.0,
		SkillQHeal = 0,
		SkillQStun = 2.2, -- Atordoa os micróbios por 2.2s!
		SkillQKnockback = 12,
		SkillEName = "Acorde Protetor",
		SkillEHeal = 15,
		SkillECooldown = 8.0,
		SkillECleanseDuration = 0,
		SkillEShieldDuration = 5.0, -- Reduz 50% do dano recebido pelo time por 5s!
		SkillESpeedBoostDuration = 4.0, -- +25% de velocidade por 4s!
		AccentColor = Color3.fromRGB(235, 65, 78), -- Vermelho da guitarra-machado!
	},
}

-- Inimigos do Capítulo 1 (Vila Natalina do Rock)
GameConfig.Enemies = {
	MicrobioInicial = {
		Name = "Micróbio Esporo",
		MaxHP = 65,
		Damage = 8,
		WalkSpeed = 10.5,
		AttackRange = 5.8,
		AttackCooldown = 1.65,
		Size = Vector3.new(3.2, 3.2, 3.2),
		Color = Color3.fromRGB(115, 235, 110),
		CoreColor = Color3.fromRGB(220, 70, 235),
		DropsPool = false,
	},
	MicrobioAlfa = {
		Name = "Cepa Pioneira (Alfa)",
		MaxHP = 175,
		Damage = 14,
		WalkSpeed = 11.5,
		AttackRange = 7.2,
		AttackCooldown = 2.0,
		Size = Vector3.new(5.5, 5.5, 5.5),
		Color = Color3.fromRGB(70, 220, 175),
		CoreColor = Color3.fromRGB(255, 60, 190),
		DropsPool = true,
	},
}

GameConfig.Combat = {
	DashCooldown = 1.25,
	DashInvulnDuration = 0.5,
	ToxicPoolDuration = 5.5,
	ToxicPoolRadius = 5.2,
	ToxicPoolTickDamage = 6,
}

-- Posições Revisadas (Quarto isolado a 600 studs da Vila + Eixo X alinhado à câmera +Z: +X = Esquerda, -X = Direita!)
local BEDROOM_ORIGIN = Vector3.new(-600, 0, 0)

GameConfig.Positions = {
	BedroomOrigin = BEDROOM_ORIGIN,
	BedroomSpawn = BEDROOM_ORIGIN + Vector3.new(0, 4, -2),
	BedroomDoorReturn = BEDROOM_ORIGIN + Vector3.new(0, 4, 11.5),
	DoorInside = BEDROOM_ORIGIN + Vector3.new(0, 5.5, 16), -- Parede ao fundo (+Z), câmera olha de -Z sem bloqueios
	WardrobePos = BEDROOM_ORIGIN + Vector3.new(13.8, 5.75, 1), -- Esquerda da tela (+X), fiel à instrução da missão!
	DeskPos = BEDROOM_ORIGIN + Vector3.new(-10.0, 2.75, 12.5), -- Direita-fundo (-X), 100% livre da porta!
	VillageSpawn = Vector3.new(10, 4, 62), -- Em frente ao alpendre da Casa Verde da Hadassa (Esquerda da tela: +X)
	DoorOutside = Vector3.new(17.45, 5, 62), -- Rentinha à fachada da Casa Verde
	BattleCenter = Vector3.new(0, 4, 116),
	GatePos = Vector3.new(0, 8, 142),
}

return GameConfig
