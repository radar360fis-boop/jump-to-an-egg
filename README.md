# Jump to an Egg! 🐸🥚

Um jogo tycoon do Roblox em desenvolvimento: você se move **só pulando igual a um sapo**, rouba ovos de ninhos guardados por perseguidores, choca criaturas que geram renda ($/s) e treina agachamento com pesos nas pernas para pular mais longe e alcançar áreas melhores.

*A Roblox tycoon in development: move only by frog-hopping, steal eggs from nests guarded by chasers, hatch creatures that earn $/s, and train squats with leg weights to jump farther and reach better areas.*

## Como funciona / Gameplay loop

1. **Pule** (locomoção 100% por saltos de sapo) pelo corredor que sobe: céu → prédios → galáxia.
2. **Roube um ovo** do ninho — cada área tem um perseguidor dormindo que acorda (águia, gárgula, entidade cósmica).
3. **Fuja** de volta pra sua base (5 bases por servidor) e choque o ovo.
4. **Treine** agachamento na academia para ganhar força/velocidade e desbloquear ovos mais raros.
5. Ovos e criaturas têm raridades visíveis (Common → Secret) com renda $/s exibida.

## Estrutura / Structure

Projeto em estilo [Rojo](https://rojo.space/) (`default.project.json`), código em Luau:

- `src/ServerScriptService/` — sistemas do servidor: `GameManager`, `EggSystem`, `ChaserSystem`, `TrainingSystem`, `CreatureSystem`, `BiomeSystem`, `StealingSystem`, `DisasterSystem`, `GamepassSystem`, `RebirthSystem`, `LeaderboardSystem`, `MapBuilder`, `PlayerDataManager`
- `src/ReplicatedStorage/Shared/` — constantes, tipos, utilidades e dados de ovos/criaturas (`EggData`)
- `src/ReplicatedStorage/ClientModules/` — locomoção do sapo, treino de agachamento e módulos de UI
- `src/ServerStorage/Modules/` — DataStore, raridade e economia

## Status

Em desenvolvimento ativo (dezembro de 2026). O mapa já foi construído e salvo no Roblox Studio (corredor estilo esteira subindo, ninhos, bases, academia de agachamento) e os sistemas principais estão escritos; play-test completo e importação dos modelos 3D ainda estão em andamento. Veja `PROGRESSO-STUDIO.md`.

## Desenvolvimento / Development

Este projeto é construído com assistência de IA (Claude conectado ao Roblox Studio via MCP) sob direção do autor. Contribuições e issues são bem-vindas.

## Licença / License

MIT — veja [LICENSE](LICENSE).
