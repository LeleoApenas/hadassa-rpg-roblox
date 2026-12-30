--!strict
-- GameBootstrap.server.luau
-- Ponto de entrada único do servidor: inicializa Remotes, Mapa, Time/IA, Combate e História na ordem certa.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

-- Impede o avatar padrão do Roblox de nascer antes da Hadassa mesmo em lugares Baseplate sincronizados via Rojo!
Players.CharacterAutoLoads = false

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local MapBuilder = require(ServerScriptService.MapBuilder)
local PartyManager = require(ServerScriptService.PartyManager)
local CombatServer = require(ServerScriptService.CombatServer)
local StoryManager = require(ServerScriptService.StoryManager)

Remotes.GetFolder()
local mapHandles = MapBuilder.BuildAll()
PartyManager.Init()
CombatServer.Init(PartyManager)
StoryManager.Init(mapHandles, PartyManager, CombatServer)

print("[HadassaRPG] Capítulo 1 inicializado com sucesso!")
