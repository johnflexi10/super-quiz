# Publicando o Servidor Multiplayer (Super Quiz • Nakama + PostgreSQL)

## Opção 1 — Oracle Cloud Free Tier (VPS Linux 100% Grátis para sempre)
1. Crie uma instância **Ubuntu 22.04/24.04** (ARM Ampere A1 grátis) e libere nas regras de entrada (Security List) as portas TCP `7350` (e `80`/`443` se for usar domínio SSL).
2. Instale o Docker na VPS:
   ```bash
   curl -fsSL https://get.docker.com | sh
   sudo usermod -aG docker $USER
   ```
3. Copie a pasta `backend/nakama/` para a VPS e crie seu `.env`:
   ```bash
   cd nakama
   cp .env.example .env
   nano .env
   ```
4. Suba o servidor em produção:
   - **Sem domínio (usando IP público direto, porta 7350)**:
     ```bash
     docker compose -f docker-compose.prod.yml up -d
     ```
   - **Com domínio / DuckDNS grátis + HTTPS/WSS automático (porta 443)**:
     ```bash
     docker compose -f docker-compose.prod.yml --profile ssl up -d
     ```
5. No jogo (PC/Android), abra **Configurações → Servidor Nakama**:
   - Sem SSL: Host = `<IP_DA_VPS>`, Porta = `7350`, SSL = **Desmarcado**.
   - Com SSL: Host = `quiz.seudominio.com`, Porta = `443`, SSL = **Marcado**.

---

## Opção 2 — Railway ou Fly.io (Deploy rápido via `Dockerfile`)
1. Crie um banco **PostgreSQL** no Railway/Fly.io.
2. Crie um serviço apontando para `backend/nakama/Dockerfile`.
3. Configure as variáveis de ambiente:
   - `DATABASE_URL`: URL do PostgreSQL (no formato `usuario:senha@host:5432/banco`).
   - `NAKAMA_SERVER_KEY`: `superquiz_client_key` (ou a chave configurada no cliente).
4. Copie o domínio gerado (ex.: `superquiz.up.railway.app`) e conecte no jogo usando **Porta `443` + HTTPS/WSS (SSL) marcado**.

---

## Opção 3 — Wi-Fi Local (PC + Celulares na mesma rede)
1. No PC, inicie os containers locais:
   ```bash
   cd backend/nakama
   docker compose up -d
   ```
2. Abra **Configurações** no SUPER QUIZ do PC para ver o **IP Wi-Fi local** (ex.: `192.168.0.15`) e libere a porta TCP `7350` no Firewall do Windows.
3. Nos celulares no mesmo Wi-Fi, digite esse IP + porta `7350` e toque em **CONECTAR / TESTAR SERVIDOR**.
