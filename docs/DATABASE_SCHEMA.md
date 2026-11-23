# Esquema de Banco de Dados (PostgreSQL + Nakama)

## 1. Persistência Nakama + PostgreSQL
O Nakama gerencia nativamente em PostgreSQL:
- `users` (id UUID, username, display_name, avatar_url, create_time, update_time)
- `user_device` / `user_email` (credenciais vinculadas)
- `storage` (objetos JSON versionados por `collection`, `key`, `user_id` com controle de permissões de leitura/escrita)
- `leaderboard` e `leaderboard_record` (ranking global e de vitórias)

## 2. Coleções Estruturadas
### Coleção `player_profile` (key: `profile`, permission_read: 2, permission_write: 0 — escrita exclusiva pelo servidor!)
```json
{
  "user_id": "uuid",
  "username": "Jogador",
  "level": 1,
  "xp": 0,
  "coins": 250,
  "wins": 0,
  "matches_played": 0,
  "total_score": 0,
  "correct_count": 0,
  "wrong_count": 0,
  "total_response_ms": 0,
  "equipped": {
    "character_id": "char_leo",
    "outfit_id": "outfit_host_suit",
    "hair_id": "hair_curly",
    "glasses_id": "none",
    "hat_id": "hat_crown",
    "victory_anim_id": "Celebrate",
    "effect_id": "fx_confetti_gold"
  },
  "unlocked_items": [
    "char_leo", "char_luna", "char_rafa", "char_mika",
    "outfit_host_suit", "outfit_hoodie_black", "hair_curly", "hat_crown",
    "Celebrate", "fx_confetti_gold"
  ]
}
```

### Coleção `match_history` (key: `match_<timestamp>_<id>`, permission_read: 1, permission_write: 0)
```json
{
  "match_id": "uuid",
  "mode": "classic",
  "finished_at": 1795000000,
  "player_count": 4,
  "rank": 1,
  "score": 1120,
  "correct": 9,
  "wrong": 1,
  "avg_response_ms": 2340,
  "coins_earned": 120,
  "xp_earned": 180,
  "standings": [
    { "username": "Você", "score": 1120, "rank": 1 }
  ]
}
```

### Coleção `room_codes` (user_id: system `00000000-0000-0000-0000-000000000000`, key: `<code>`)
```json
{
  "code": "4827",
  "match_id": "nakama-match-id",
  "mode": "classic",
  "is_private": false,
  "host_id": "uuid",
  "host_name": "Você",
  "status": "lobby",
  "player_count": 1,
  "max_players": 8,
  "created_at": 1795000000
}
```
