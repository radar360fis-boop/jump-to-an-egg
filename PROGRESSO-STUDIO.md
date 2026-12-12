# Progresso no Roblox Studio — Jump to an Egg!

## Status da Conexão MCP
**Data:** 2026-12-12  
**Status:** ❌ **Falha na conexão** — MCP Server `Roblox_Studio` retornou erro: `"Server's protocol version is not supported: 2026-07-28"`

## Estratégia Alternativa
Como o MCP não conectou, vamos:
1. ✅ Completar o projeto **Rojo-style** em `~/workspace/roblox-game/jump-to-an-egg/` com todos os scripts Luau
2. ✅ Documentar toda a estrutura para importação manual no Studio
3. ✅ Criar `default.project.json` para Rojo
4. ✅ O usuário poderá abrir no Studio, instalar Rojo plugin e sincronizar

---

## Arquivos Existentes em `src/` (Já Criados)
- `src/ReplicatedStorage/Shared/Constants.luau` — Constantes do jogo
- `src/ReplicatedStorage/Shared/Types.luau` — Definições de tipos TypeScript-style
- `src/ReplicatedStorage/Shared/Utils.luau` — Funções utilitárias compartilhadas
- `src/ReplicatedStorage/Shared/EggData.luau` — Definições de ovos/criaturas (10 biomas, 7 raridades)

---

## Próximas Etapas (Trabalhando no Sistema de Arquivos)

### Fase 1: Estrutura Base do Projeto Rojo
- [ ] `default.project.json` — Configuração do projeto Rojo
- [ ] `src/ServerScriptService/` — Scripts do servidor
- [ ] `src/ReplicatedStorage/` — Remotes, Shared, Client modules
- [ ] `src/StarterPlayerScripts/` — Scripts do cliente (locomoção sapo, UI)
- [ ] `src/StarterGui/` — ScreenGuis principais
- [ ] `src/ServerStorage/` — Módulos de servidor (DataStore, MapBuilder, etc.)

### Fase 2: Sistemas Principais (Servidor)
- [ ] `GameManager` — Loop principal, inicialização
- [ ] `PlayerDataManager` — DataStore com fallback memória
- [ ] `MapBuilder` — Geração procedural de plataformas/biomas por código
- [ ] `EggSystem` — Spawn, coleta, chocagem, respawn de ovos
- [ ] `TrainingSystem` — Agachamento (squat) com pesos nas pernas
- [ ] `CreatureSystem` — Fusão 3→1, índice, renda $/s
- [ ] `BiomeSystem` — Progressão vertical (céu → prédio → galáxia)
- [ ] `ChaserSystem` — Perseguidores por área (águia, gárgula, alien)
- [ ] `DisasterSystem` — Meteoros, vento, lava, terremotos
- [ ] `StealingSystem` — Roubo de ovos entre jogadores
- [ ] `GamepassSystem` — Gamepasses placeholder 79-499 Robux
- [ ] `RebirthSystem` — Rebirth com multiplicadores

### Fase 3: Cliente (StarterPlayerScripts)
- [ ] `FrogLocomotion` — Locomoção 100% por saltos de sapo
- [ ] `SquatTraining` — Animação agachar/levantar, contador, UI feedback
- [ ] `MainUI` — HUD grande, colorida, mobile-first (botões 100×100)
- [ ] `EggUI` — Mostrar ovos, raridade, renda, chocagem
- [ ] `BiomeUI` — Progressão de áreas, gate de atributos
- [ ] `CollectionUI` — Índice de criaturas, fusão, raridades
- [ ] `NotificationSystem` — Feedback visual imediato

### Fase 4: MapBuilder (Mundo por Código)
- [ ] Plataformas de pulo escalonadas por altura
- [ ] 3 Áreas principais: Céu (nuvens), Prédio (topos), Galáxia (espaço)
- [ ] Ninhos por área com ovos específicos
- [ ] Bases dos jogadores (chocadeiras, treino)
- [ ] Zonas de treino (agachamento)
- [ ] Partículas/efeitos por bioma

### Fase 5: Integração e Testes
- [ ] Configurar Remotes (RemoteEvents/RemoteFunctions)
- [ ] Testar fluxo completo: Pular → Pegar ovo → Fugir → Chocar → Treinar → Próxima área
- [ ] Verificar odds de raridade exibidas (regra Brasil)
- [ ] Validar mobile-first: touch, botões grandes, UI responsiva

---

## Log de Execução

### 2026-12-12 — Início
- Lido brief completo (`JUMP-TO-AN-EGG.md`)
- Lidos 4 arquivos existentes em `src/ReplicatedStorage/Shared/`
- Tentativa de conexão MCP Roblox_Studio → **FALHOU** (protocol version mismatch)
- Criado este arquivo de progresso
- **Próximo:** Criar `default.project.json` e expandir estrutura `src/`