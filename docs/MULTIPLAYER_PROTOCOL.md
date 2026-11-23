# Protocolo Multiplayer & Esquema de Dados — SUPER QUIZ

## 1. Arquitetura Autoritativa Nakama
- **Autenticação**: Device ID / Custom ID / Email + Password via Nakama `/v2/account/authenticate/*`.
- **Segurança**: Nenhuma chave administrativa fica no cliente; apenas a server key padrão pública do cliente para login inicial, com validação por JWT Bearer token nas chamadas RPC e WebSocket.
- **Rate limiting e validação**: Todas as RPCs e mensagens de partida passam por validação de schema, estado da partida e tempo no servidor Nakama.

## 2. Opcodes Realtime Match (WebSocket)
| Opcode | Direção | Descrição |
|---|---|---|
| `1` | C -> S | `PLAYER_READY` — Jogador pronto no lobby |
| `2` | C -> S | `START_MATCH` — Anfitrião solicita início da partida |
| `3` | C -> S | `SUBMIT_ANSWER` — `{ question_index, choice_index }` (servidor ignora timestamp do cliente e mede no tick) |
| `4` | C -> S | `USE_LIFELINE` — `{ question_index, lifeline: "5050" | "audience" | "skip" }` |
| `5` | C -> S | `PLAYER_REACTION` — `{ anim: "celebrate" | "confused" | "sad" | "surprise" }` |
| `6` | C -> S | `UPDATE_LOADOUT` — Atualiza personagem/acessórios no lobby |
| `7` | C -> S | `PLAY_AGAIN` — Voto/pedido para reiniciar sala após pódio |
| `10` | S -> C | `LOBBY_STATE` — Estado completo da sala, código, anfitrião, jogadores e status de conexão |
| `11` | S -> C | `MATCH_STARTED` — Modo, total de perguntas, lista de jogadores |
| `12` | S -> C | `QUESTION_PUSH` — Pergunta atual, 4 alternativas, categoria, tempo máximo, vidas/rodada |
| `13` | S -> C | `TIMER_SYNC` — Tempo restante autoritativo + contagem de quem já respondeu |
| `14` | S -> C | `ANSWER_LOCKED` — Confirmação ao cliente que sua resposta foi registrada |
| `15` | S -> C | `LIFELINE_RESULT` — Resultado de `50:50`, `Público` ou `Pular` |
| `16` | S -> C | `QUESTION_REVEAL` — Resposta certa, explicação, acertos/erros, pontos ganhos e reações sincronizadas |
| `17` | S -> C | `ROUND_SCOREBOARD` — Placar ordenado da rodada, acertos, erros, sequência e vidas |
| `18` | S -> C | `MATCH_ENDED` — Pódio final (1º, 2º, 3º), estatísticas completas, XP e moedas ganhas |
| `19` | S -> C | `PLAYER_CONNECTION` — Notificação de desconexão/reconexão de jogador |
| `20` | S -> C | `ERROR_NOTICE` — Erro validado pelo servidor (ex.: sala já iniciada, ajuda esgotada) |

## 3. Persistência no PostgreSQL (via Nakama Storage + Leaderboards + Tabela SQL dedicada)
- **Nakama Users & Accounts**: `id`, `username`, `display_name`, `avatar_url`, `metadata`.
- **Storage Collection `player_profile`**:
  - `level`, `xp`, `coins`, `wins`, `matches_played`, `total_score`, `correct_count`, `wrong_count`, `avg_response_ms`
  - `equipped`: `{ character_id, outfit_id, hair_id, glasses_id, hat_id, victory_anim_id, effect_id }`
  - `unlocked_items`: lista de IDs comprados/desbloqueados
- **Storage Collection `match_history`**:
  - Registros por partida (`match_id`, `mode`, `date`, `rank`, `score`, `correct`, `wrong`, `players`)
- **Storage Collection `room_codes`**:
  - Mapeamento `CODE (ex: 4827)` -> `{ match_id, mode, host_id, status, max_players, is_private }`
- **Leaderboards**:
  - `super_quiz_global_score`: Ranking global cumulativo (atualizado autoritativamente pelo servidor no fim de cada partida).
  - `super_quiz_weekly_wins`: Ranking de vitórias.
