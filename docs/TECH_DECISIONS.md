# SUPER QUIZ 3D Multiplayer — Decisões Técnicas e Arquitetura (Etapa 1)

## 1. Visão Geral
**SUPER QUIZ** é um jogo multiplayer 3D multiplataforma em tempo real com estética de programa de auditório televisivo futurista ("As perguntas mais fáceis do mundo, mas as respostas são enroladas e confusas!").

## 2. Stack Tecnológico Definido
- **Motor Principal**: Godot 4 (4.7.2.stable compatível com export templates instalados) + GDScript modular.
- **Renderização 3D**: Forward+ / Mobile renderer compatível com Desktop (Windows/Linux/macOS) e Mobile (Android/iOS), com perfis gráficos configuráveis (**Baixa**, **Média**, **Alta**) e controle de FPS (30 / 60 FPS).
- **Modelagem & Animação**: Blender 5.3 com scripts reprodutíveis gerando arquivos fonte `.blend` e exportação `.glb` (glTF 2.0 binário) com materiais PBR, esqueletos (Armature) e animações nomeadas (`Idle`, `Celebrate`, `Sad`, `Surprise`, `Confused`, `Defeat`, `WinPodium`).
- **Backend & Multiplayer Autoritativo**: Nakama Server + PostgreSQL.
  - Comunicação em tempo real via WebSocket (protocolo oficial Nakama Realtime Match).
  - Match handler autoritativo no servidor Nakama (`backend/nakama/modules/index.js`): o servidor sorteia perguntas, controla cronômetro autoritativo por tick, valida respostas, calcula pontuação + bônus de velocidade, aplica regras dos 3 modos (Clássico, Sobrevivência, Batalha Rápida), valida ajudas (`50:50`, `Público`, `Pular`), previne duplicação/trapaça e persiste estatísticas/moedas/histórico.
  - **Cliente Godot Nakama**: Implementação nativa em GDScript (`NakamaClient.gd` + `NakamaSocketClient.gd`) comunicando diretamente via REST HTTP + `WebSocketPeer` com o servidor Nakama, garantindo compatibilidade 100% com Godot 4.7.2 em Android, iOS, Windows, Linux e macOS sem dependências C#/GDExtension externas.

## 3. Estrutura de Pastas do Projeto
```text
SUPER QUIZ/
├── godot_project/           # Projeto Godot 4 completo
│   ├── project.godot
│   ├── export_presets.cfg   # Windows, Android, iOS, Linux, macOS
│   ├── assets/
│   │   ├── models/          # Modelos .glb exportados do Blender
│   │   ├── textures/        # Texturas otimizadas e ícones
│   │   ├── audio/           # BGM e SFX (.wav/.ogg)
│   │   └── themes/          # Temas UI estilo programa de TV
│   ├── data/
│   │   ├── questions_ptbr.json # Banco com 300+ perguntas originais
│   │   └── shop_catalog.json   # Catálogo da loja e customização
│   ├── scenes/
│   │   ├── main/            # AppShell, SceneRouter, LoadingScreen
│   │   ├── stage/           # Palco 3D, iluminação, câmeras, pódio 3D
│   │   ├── characters/      # Personagens 3D e acessórios acopláveis
│   │   └── ui/              # Todas as 15 telas + widgets HUD
│   ├── scripts/
│   │   ├── autoload/        # GameState, NetworkManager, AudioManager, SettingsManager, SceneRouter
│   │   ├── network/         # Nakama REST, WebSocket, Protocolo de partida
│   │   ├── stage/           # Controle de palco, câmera, partículas, luzes
│   │   ├── characters/      # Customização, animações e reações sincronizadas
│   │   ├── data/            # Carregadores e validadores do banco de perguntas e catálogo
│   │   └── ui/              # Controladores individuais por tela
│   └── tests/               # Testes automatizados GDScript (headless)
├── blender/
│   ├── scripts/             # Scripts Blender Python para gerar modelos e animações
│   └── source/              # Arquivos originais .blend
├── backend/
│   ├── nakama/
│   │   ├── docker-compose.yml
│   │   ├── local.yml
│   │   ├── modules/         # Runtime autoritativo Nakama (JS/TS) + banco de perguntas servidor
│   │   └── sql/             # Esquema complementar PostgreSQL e consultas
│   └── tests/               # Testes automatizados de integração multiplayer real (2+ clientes)
└── docs/                    # Documentação técnica, protocolo, banco e exportação
```

## 4. Telas Conectadas (15 Telas Obrigatórias)
1. `SplashScreen` — Abertura animada com logotipo 3D e verificação automática de sessão/servidor.
2. `MainMenu` — Menu 3D interativo com palco e personagem principal no fundo + 8 ações.
3. `CharacterSelect` — Seleção e pré-visualização 3D dos 4 personagens originais + customização rápida.
4. `MultiplayerLobby` — Sala multiplayer 3D com pódios iluminados, código da sala, status de conexão, chat/reação rápida e botão Iniciar (anfitrião).
5. `LoadingScreen` — Transição animada com dicas e carregamento assíncrono.
6. `MatchStage` — Palco 3D da partida com câmera dinâmica e avatares nos pódios.
7. `QuestionHUD` — Overlay responsivo da pergunta, 4 botões coloridos (A dourado, B azul, C roxo, D verde), cronômetro circular, placar e 3 ajudas (`50:50`, `Público`, `Pular`).
8. `AnswerReveal` — Revelação da resposta correta, explicação humorada e reações 3D sincronizadas.
9. `RoundScoreboard` — Placar parcial da rodada com sequência de acertos e posições.
10. `FinalPodium` — Pódio 3D (1º, 2º, 3º), estatísticas completas, animação especial do vencedor, Jogar Novamente / Compartilhar / Menu.
11. `PlayerProfile` — Perfil persistente (ID único, nome, avatar, nível, XP, vitórias, partidas, pontuação acumulada).
12. `MatchHistory` — Histórico de partidas salvas no servidor.
13. `GlobalRanking` — Ranking global e ranking entre amigos via Nakama Leaderboards.
14. `SettingsScreen` — Áudio (BGM/SFX/Mudo), Qualidade Gráfica (Baixa/Média/Alta), FPS (30/60), Controles e Endereço do Servidor.
15. `CustomizationShop` — Loja visual de personagens, roupas, cabelos, óculos, chapéus, animações e efeitos usando moedas virtuais ganhas jogando.
