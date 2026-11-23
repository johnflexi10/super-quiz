# Arquitetura do Sistema — SUPER QUIZ 3D Multiplayer

## 1. Diagrama Geral
```text
[Cliente Godot 4 (Android / iOS / Windows / Linux / macOS)]
   ├── SceneRouter & 15 Telas UI (Tema Programa de Auditório 3D)
   ├── StageController & CameraDirector (Palco 3D, Luzes, Pódios, Partículas)
   ├── CharacterController & Customizer (Rigs GLB, Expressões, Acessórios)
   ├── AudioManager (BGM + SFX + Controle de Volume/Mudo)
   └── NetworkManager (NakamaClient REST + NakamaSocketClient WebSocket)
             │
             ▼ HTTPS / WSS (WebSocket + JSON)
[Servidor Nakama (Runtime Autoritativo JS)]
   ├── Match Handler (super_quiz_match):
   │     • Modos: Clássico (4-8, 10q, 15s), Sobrevivência (3 vidas), Batalha Rápida (2-4, 5q)
   │     • Tick Autoritativo (10 Hz): cronômetro real, timeout, anti-duplicação
   │     • Validação de respostas, cálculo de pontos (100 + até 50 bônus velocidade)
   │     • Ajudas: 50:50, Público, Pular (controladas no servidor)
   │     • Reconexão por presence/session e sincronização de reações
   ├── RPCs Seguras:
   │     • create_room / join_room_by_code / list_public_rooms
   │     • get_player_profile / update_loadout / buy_shop_item
   │     • get_match_history / get_global_ranking / get_friends_ranking
   └── Persistência (Nakama Storage + Leaderboards)
             │
             ▼ SQL
[PostgreSQL 16]
   └── Tabelas nativas Nakama (users, storage, leaderboard_record) + schema super_quiz_stats
```

## 2. Regras de Ouro de Segurança e Multiplataforma
1. **Autoridade no Servidor**: Cliente nunca envia pontuação final, tempo restante ou confirmação de acerto — apenas `{ question_index, choice_index }`.
2. **Cross-play Verdadeiro**: Protocolo único WebSocket JSON sobre TCP/HTTP, sem dependência de LAN/ENet específica de plataforma; códigos de sala de 4 dígitos permitem que Android, iOS e Desktop entrem na mesma partida instantaneamente.
3. **Sem Segredos no Cliente**: Apenas `NAKAMA_CLIENT_KEY` padrão de cliente é usada no handshake inicial; tokens de sessão JWT identificam o usuário autenticado.
4. **Responsividade e Desempenho**:
   - `stretch/mode = "canvas_items"`, `stretch/aspect = "expand"`.
   - Controles compatíveis com toque, mouse e teclado (atalhos 1-4 / A-D / Enter / Esc).
   - 3 perfis gráficos (`Baixa`, `Média`, `Alta`) ajustando MSAA, sombras, brilho/glow e densidade de partículas, além de meta de 30 ou 60 FPS.
