# Guia de Exportação Multiplataforma — SUPER QUIZ

O arquivo `godot_project/export_presets.cfg` já contém as pré-definições para **Windows Desktop**, **Android**, **iOS**, **Linux** e **macOS**.

## 1. Windows (.exe)
```powershell
New-Item -ItemType Directory -Force -Path "builds\windows"
& "C:\Users\felix\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path godot_project --export-release "Windows Desktop" "../builds/windows/SUPER_QUIZ.exe"
```

## 2. Android (.apk / .aab)
Pré-requisitos configurados no sistema:
- Android SDK (`C:\Users\felix\Android\Sdk`)
- OpenJDK 21 (`C:\Program Files\Eclipse Adoptium\jdk-21.0.12.8-hotspot\`)
- Export Templates `4.7.2.stable`

Comando para gerar APK:
```powershell
New-Item -ItemType Directory -Force -Path "builds\android"
& "C:\Users\felix\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path godot_project --export-release "Android" "../builds/android/super_quiz.apk"
```
Para publicar na Google Play Store, altere `gradle_build/export_format=1` (AAB) e assine com sua keystore de produção.

## 3. iOS (Projeto Xcode)
A compilação final do binário iOS (`.ipa`) exige **macOS com Xcode** e certificado Apple Developer.
1. No Windows ou macOS, exporte o projeto Xcode a partir do preset `"iOS"`:
   ```bash
   godot --headless --path godot_project --export-release "iOS" "../builds/ios/super_quiz.ipa"
   ```
   (No Windows, o Godot gera o pacote `.xcarchive`/estrutura de projeto Xcode em `builds/ios/` quando exportado no Mac; a assinatura e geração do `.ipa` final devem ser feitas no Xcode no macOS.)
2. Abra o `.xcodeproj` gerado no macOS, selecione o Team ID em *Signing & Capabilities*, conecte o iPhone/iPad e clique em **Archive / Run**.

## 4. Linux e macOS
```powershell
New-Item -ItemType Directory -Force -Path "builds\linux"
& "C:\Users\felix\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path godot_project --export-release "Linux" "../builds/linux/SUPER_QUIZ.x86_64"
```
E para macOS:
```powershell
New-Item -ItemType Directory -Force -Path "builds\macos"
& "C:\Users\felix\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path godot_project --export-release "macOS" "../builds/macos/SUPER_QUIZ.zip"
```

## 5. Produção Multiplayer
Antes de distribuir o jogo publicamente:
1. Altere todas as senhas e chaves em `backend/nakama/local.yml` e `backend/nakama/docker-compose.yml`.
2. Publique o Nakama atrás de proxy reverso TLS (`https://` e `wss://`) na porta 443 ou 7350.
3. Defina `server_host`, `server_port` e `server_use_ssl = true` em `SettingsManager.gd`.
