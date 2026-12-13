# RESUMO DAS CORREÇÕES — Jump to an Egg!

## Visão Geral
Corrigidos 4 bugs críticos identificados na revisão FCC, com edições mínimas e consistentes no código Luau/Rojo.

---

## 1. Bug: ClaimEgg — Cliente envia ID do tipo, servidor espera ID único da instância

### Problema
- O cliente enviava o `eggId` do tipo (ex: `"meadow_common"`) via ProximityPrompt
- O servidor indexava `activeEggs` por ID único de instância (ex: `"1234567890_1234"`)
- Resultado: coleta falhava silenciosamente

### Arquivos Alterados

#### `src/ServerScriptService/EggSystem.luau`
- **SpawnRandomEggInBiome**: 
  - Gera `instanceId` único (`Utils.formatNumber(tick()) .. "_" .. math.random(1000, 9999)`)
  - Armazena `typeId` no `eggData` para lookup confiável no hatch
  - Escreve `instanceId` no `ProximityPrompt.InstanceId` (StringValue)
  - Registra `CurrentInstanceId` no Metadata do ninho
- **ClaimEgg**: 
  - Lookup direto por `instanceId` em `activeEggs`
  - **Fallback**: busca por `typeId` + biome + sem owner (compatibilidade com clientes antigos)

#### `src/ServerScriptService/MapBuilder.luau`
- **createEggNest**: 
  - `prompt.Triggered` lê `InstanceId` do prompt e envia ao servidor
  - Fallback para `eggId` (tipo) se `InstanceId` vazio

#### `src/ReplicatedStorage/ClientModules/EggUI.luau`
- **UpdateEggs**: armazena `currentEggsData` para referência de seleção
- **SelectSlot**: define `selectedEggId` = `currentEggsData[index].id` (ID único da instância)
- **HatchBtn**: envia `"hatch_" .. selectedEggId` (prefixo tratado no servidor)

#### `src/ServerScriptService/GameManager.luau`
- **ClaimEgg.OnServerEvent**: detecta prefixo `"hatch_"` e chama `EggSystem.StartHatching`

---

## 2. Bug: Hatch sempre Common — Derivação do nome falha

### Problema
- `HatchEgg` usava `egg.name:gsub(" ", "_"):lower()` → `"speckled_meadow_egg"`
- Mas `EggData` usa IDs como `"meadow_common"`, `"meadow_uncommon"`
- Lookup falhava → fallback para `creaturePool = { "fluffhop" }` (Common)

### Arquivo Alterado

#### `src/ServerScriptService/EggSystem.luau`
- **SpawnRandomEggInBiome**: adiciona `typeId = eggTypeId` no `eggData`
- **HatchEgg**: usa `egg.typeId` para `EggData.GetEgg(egg.typeId)` — lookup direto e confiável
- Mantém fallback para `name:gsub(...)` se `typeId` ausente (dados legados)

#### `src/ReplicatedStorage/Shared/Types.luau`
- **EggData**: adicionado campo opcional `typeId: string?`

---

## 3. Bug: Squat — Validação no servidor com `os.clock()` rate-limit e tempo mínimo de carga

### Problema
- Servidor confiava no cliente (`isSquatting` boolean)
- Debounce com `tick()` e 0.8s mínimo, mas sem validar duração do agachamento
- Permitia tap-spam (agachar/levantar instantâneo) para farm de força

### Arquivos Alterados

#### `src/ServerScriptService/TrainingSystem.luau`
- **Constantes de validação**:
  - `MIN_SQUAT_DURATION = 0.5` — tempo mínimo segurando agachamento
  - `MAX_SQUAT_DURATION = 3.0` — tempo máximo antes de auto-completar
  - `SQUAT_RATE_LIMIT = 0.8` — intervalo mínimo entre agachamentos completados
- **Estado do jogador**: adicionado `squatStartTime` (marca `os.clock()` no início)
- **HandleSquatInput**: 
  - Aceita novo formato `{ mobileJump = bool, state = "began"|"ended" }` e legado `boolean`
  - No `state = "began"`: registra `squatStartTime = os.clock()`
  - No `state = "ended"`: 
    - Calcula `holdDuration = os.clock() - squatStartTime`
    - Rejeita se `holdDuration < MIN_SQUAT_DURATION`
    - Rejeita se `os.clock() - lastSquatTime < SQUAT_RATE_LIMIT`
    - Limita `holdDuration` a `MAX_SQUAT_DURATION`
    - Chama `ProcessSquat` com `holdDuration` validado
- **ProcessSquat**: 
  - Recebe `holdDuration` validado
  - Bônus leve por hold mais longo (até 1.2x em `MAX_SQUAT_DURATION`)
  - Retorna `holdDuration` validado ao cliente para feedback visual

#### `src/ReplicatedStorage/ClientModules/FrogLocomotion.luau`
- **StartSquat**: envia `{ mobileJump = false, state = "began" }`
- **ReleaseSquat**: envia `{ mobileJump = false, state = "ended" }` (servidor valida tudo)

#### `src/ReplicatedStorage/ClientModules/UIController.luau`
- **Mobile jump button**: já usava formato correto `{ mobileJump = true, state = "began"|"ended" }`

---

## 4. Bug: Ovo some por 300s ao coletar mesmo se jogador for pego antes de entregar

### Problema
- Ao coletar, ninho entrava em cooldown de 5 min (`Constants.EGG_SPAWN_INTERVAL * 5 = 300s`)
- Se jogador morria/era roubado antes de chocar, ovo não voltava ao ninho
- Ninja ficava vazio por 5 minutos

### Arquivos Alterados

#### `src/ServerScriptService/EggSystem.luau`
- **Constante**: `FAST_RESPAWN_DELAY = 10` (segundos)
- **ReturnEggToNest(eggData, reason)**: 
  - Encontra ninho por `CurrentInstanceId` ou `typeId`
  - Reseta visual do ovo (transparência 0, cor por raridade)
  - Reabilita ProximityPrompt
  - Define `RespawnTime = tick() + FAST_RESPAWN_DELAY` (10s)
  - Limpa `CurrentInstanceId`
- **OnPlayerDied(player)**: 
  - Para cada ovo não chocando do jogador: chama `ReturnEggToNest(egg, "player died")`
  - Remove ovos não chocando do inventário do jogador
  - Mantém ovos em incubação (`isHatching`)

#### `src/ServerScriptService/GameManager.luau`
- **onPlayerAdded**: conecta `humanoid.Died` → `EggSystem.OnPlayerDied(player)`

#### `src/ServerScriptService/StealingSystem.luau`
- **CompleteSteal** (sucesso): 
  - Após mover ovo para ladrão, chama `EggSystem.ReturnEggToNest(stolenEgg, "stolen by " .. thief.Name)`
  - Ninho original respawna em 10s

---

## Como Aplicar nos Scripts Monolíticos (Studio)

Se o projeto usa scripts únicos `JumpServer` (ServerScriptService) e `JumpClient` (StarterPlayerScripts) no Roblox Studio em vez da estrutura Rojo:

### JumpServer (ServerScriptService)
1. **Substitua a função de spawn de ovos** pela versão que gera `instanceId` único, armazena `typeId`, escreve `InstanceId` no prompt e `CurrentInstanceId` no Metadata do ninho.
2. **Substitua `ClaimEgg`** pela versão com lookup direto + fallback por `typeId` + biome + sem owner.
3. **Substitua `HatchEgg`** para usar `egg.typeId` no `EggData.GetEgg()`.
4. **Adicione `ReturnEggToNest(eggData, reason)`** e `OnPlayerDied(player)` no módulo EggSystem.
5. **No PlayerAdded**, conecte `humanoid.Died` para chamar `EggSystem.OnPlayerDied`.
6. **No StealingSystem.CompleteSteal**, após roubar ovo, chame `EggSystem.ReturnEggToNest(stolenEgg, "stolen by " .. thief.Name)`.
7. **No TrainingSystem**, substitua `HandleSquatInput`/`ProcessSquat` pela versão com `os.clock()`, `MIN_SQUAT_DURATION`, `MAX_SQUAT_DURATION`, `SQUAT_RATE_LIMIT`, validação de hold duration e rate limit.
8. **Adicione constante** `FAST_RESPAWN_DELAY = 10` no EggSystem.

### JumpClient (StarterPlayerScripts)
1. **No ProximityPrompt do ninho** (criado no MapBuilder), no `Triggered`: leia `prompt.InstanceId.Value` e envie ao servidor via `ClaimEgg:FireServer(instanceId)`.
2. **No FrogLocomotion** (ou script de movimento):
   - `StartSquat`: `SquatProgress:FireServer({ mobileJump = false, state = "began" })`
   - `ReleaseSquat`: `SquatProgress:FireServer({ mobileJump = false, state = "ended" })`
3. **No EggUI**: 
   - `UpdateEggs` armazena `currentEggsData`
   - `SelectSlot` define `selectedEggId = currentEggsData[index].id`
   - Botão de chocar envia `"hatch_" .. selectedEggId`
4. **No UIController** (botão mobile): já envia formato correto `{ mobileJump = true, state = "began"|"ended" }`.

### Shared/Types (ModuleScript em ReplicatedStorage)
- Adicione `typeId: string?` no tipo `EggData`.

---

## Constantes de Ajuste (Tuning)

| Constante | Valor | Local | Descrição |
|-----------|-------|-------|-----------|
| `FAST_RESPAWN_DELAY` | 10 | EggSystem | Tempo de respawn rápido (s) quando ovo retorna |
| `MIN_SQUAT_DURATION` | 0.5 | TrainingSystem | Tempo mínimo segurando agachamento (s) |
| `MAX_SQUAT_DURATION` | 3.0 | TrainingSystem | Tempo máximo antes de auto-completar (s) |
| `SQUAT_RATE_LIMIT` | 0.8 | TrainingSystem | Intervalo mínimo entre agachamentos válidos (s) |

---

## Testes Recomendados

1. **Coleta de ovo**: Aproximar do ninho, pressionar E → ovo entra no inventário, ninho fica vazio, respawn normal em 5 min.
2. **Hatch correto**: Coletar ovo Rare/Epic, iniciar incubação, esperar chocar → criatura deve ter raridade correta (não Common).
3. **Squat validado**: 
   - Tap rápido (agachar/levantar < 0.5s) → sem ganho de força
   - Hold 0.5s+ → ganho normal + bônus progressivo até 3s
   - Spam rápido (< 0.8s entre agachamentos) → apenas primeiro conta
4. **Morte do jogador**: Coletar ovo, morrer (reset/fall damage) → ovo volta ao ninho original, respawn em 10s.
5. **Roubo de ovo**: Ladrão rouba ovo da vítima → ovo vai para ladrão, ninho da vítima respawna em 10s.

---

## Notas de Compatibilidade

- **Clientes antigos** (sem `InstanceId` no prompt): fallback em `ClaimEgg` busca por `typeId` + biome + sem owner.
- **Dados de ovo legados** (sem `typeId`): `HatchEgg` faz fallback para `name:gsub(" ", "_"):lower()`.
- **Formatos de squat legados** (boolean): `HandleSquatInput` aceita ambos formatos para transição suave.

---

*Correções aplicadas em: 2026-12-13*
*Versão do jogo: 1.0.0 (Jump to an Egg!)*