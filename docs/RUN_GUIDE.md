# Guia de Execução Local e Multiplayer — SUPER QUIZ

## 1. Iniciar o Backend Multiplayer (Nakama + PostgreSQL)
Requisitos: Docker Desktop em execução.
```powershell
cd "backend\nakama"
docker compose up -d
```
Verifique os logs:
```powershell
docker compose logs -f nakama
```
Quando aparecer `Startup done`, o servidor estará ativo em:
- HTTP / WebSocket API: `http://127.0.0.1:7350` (ou IP da sua rede local para testes no celular)
- Painel Administrativo Nakama: `http://127.0.0.1:7351` (`admin` / `superquiz_console_admin_change_prod`)
- PostgreSQL: `127.0.0.1:5432` (banco `nakama`)

## 2. Executar o Jogo no Godot
1. Abra o **Godot 4.7.2** e importe a pasta `godot_project/project.godot`.
2. Pressione **F5** (ou execute via terminal):
   ```powershell
   & "C:\Users\felix\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --path godot_project
   ```
3. Para testar **multiplayer entre 2 ou mais janelas no mesmo PC**, abra o executável do jogo (ou duas instâncias com `--position 50,50` e `--position 700,50`).
   - Dica: para usar identidades separadas no mesmo PC durante testes manuais, altere o nome em **Personalizar Personagem** ou vincule contas por email em **Perfil**.
4. Para jogar entre **PC, Android e iOS** na mesma rede Wi-Fi:
   - Descubra o IP local do PC servidor (ex.: `192.168.1.50`).
   - No jogo (celular/PC), abra **Configurações -> Servidor Nakama**, informe esse IP e porta `7350`, clique em **APLICAR E SALVAR** e depois em **CONECTAR / TESTAR SERVIDOR**.
   - Em um dispositivo clique em **CRIAR SALA** (ou **JOGAR COM AMIGOS**), copie o código de 4 dígitos e digite no outro dispositivo em **ENTRAR COM CÓDIGO**.

## 3. Executar a Suíte de Testes Automatizados
- **Validação de Modelos GLB**: `godot --headless --path godot_project --script res://tests/verify_glb_imports.gd`
- **Validação de Palco 3D e 15 Telas**: `godot --headless --path godot_project res://tests/VerifyScenesAndUI.tscn`
- **Validação de Conteúdo (320 Perguntas, Catálogo, Áudio)**: `godot --headless --path godot_project res://tests/UnitMechanicsAndContentTest.tscn`
- **Teste Multiplayer Real (Nakama + 2+ clientes)**: `node backend\tests\test_backend_security.js`
