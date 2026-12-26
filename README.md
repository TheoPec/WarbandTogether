# Warband Together — Édition Coop Campagne Native (Waves 1–7)

Fork de **Night1099/WarbandTogether** poussé vers la parité complète avec la campagne solo native de *Mount & Blade: Warband* (**Waves 1 à 7**, **100 % UI et assets du jeu de base**, zéro modification C/C++).

- **Dépôt GitHub :** https://github.com/TheoPec/WarbandTogether
- **Release complète prête à jouer (~40 Mo) :** https://github.com/TheoPec/WarbandTogether/releases/latest
- **Détail complet des ajouts :** [COOP_PARITY_CHANGELOG.md](COOP_PARITY_CHANGELOG.md)

---

## Guide d'installation assistée par IA (Runbook complet pour le gros PC)

> **Prompt rapide à donner à ton IA sur le gros PC :**
> *« Lis le README de https://github.com/TheoPec/WarbandTogether et installe-moi tout le mod coop sur ce PC (via PowerShell, sans navigateur intégré). »*

### 1. Règles critiques pour l'IA (Agent Instructions)
- **NE PAS utiliser de navigateur intégré (webview)** : exécuter toutes les commandes directement en **PowerShell** (`git`, `Invoke-WebRequest`, `Expand-Archive`, etc.).
- **NE PAS installer ni mettre à jour WSE2 séparément** : l'archive `WarbandTogether-CoopParity-Wave7.zip` (ou l'option `-InstallFullMod` de `deploy_to_warband.ps1`) inclut déjà le moteur patché **WSE2 rev-1145**, `warband_coop.asi`, `CoopWSEPlugin.dll`, `winmm.dll`, les lanceurs et les assets statiques.
- **Prérequis :** **Mount & Blade: Warband (Steam, v1.174)** installé sous Windows 10/11. Si le jeu vient d'être installé, le lancer une fois depuis Steam puis le fermer avant d'installer le mod.
- **Ne jamais modifier `src/`, `asi_loader/` ou `enet/`** : tous les ajouts des Vagues 1 à 7 vivent dans `wse2work/Native-Coop-master/` et sont déjà précompilés dans `compiled/NativeCoop/`.

---

### 2. Installation automatisée en PowerShell (choisir Méthode A ou B)

#### Méthode A — Recommandée (clone du repo complet : jeu + code source + `.txt` précompilés)
```powershell
git clone https://github.com/TheoPec/WarbandTogether.git
cd WarbandTogether
.\deploy_to_warband.ps1 -InstallFullMod
```
*(Si `MountBlade Warband` est installé dans un dossier personnalisé non détecté automatiquement, passer explicitement `-GameDir` :)*
```powershell
.\deploy_to_warband.ps1 -GameDir "D:\Chemin\Vers\MountBlade Warband" -InstallFullMod
```
*(Si la base `WarbandTogether v0.0.91` est déjà installée dans `Modules\NativeCoop`, omit `-InstallFullMod` : le script sauvegarde automatiquement les anciens `.txt` dans `backup_<timestamp>` avant de copier les 32 fichiers `.txt` de la Vague 7.)*

#### Méthode B — Installation directe sans Git (téléchargement de la Release tout-en-un)
```powershell
$ErrorActionPreference = "Stop"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

# 1. Détection automatique du dossier MountBlade Warband via Steam
$gameDir = $null
$steamPath = (Get-ItemProperty -Path "HKCU:\Software\Valve\Steam" -ErrorAction SilentlyContinue).SteamPath
$candidates = @()
if ($steamPath) {
    $candidates += Join-Path $steamPath "steamapps\common\MountBlade Warband"
    $vdf = Join-Path $steamPath "steamapps\libraryfolders.vdf"
    if (Test-Path $vdf) {
        Get-Content $vdf | ForEach-Object {
            if ($_ -match '"path"\s+"([^"]+)"') {
                $candidates += Join-Path ($matches[1] -replace '\\\\', '\') "steamapps\common\MountBlade Warband"
            }
        }
    }
}
$candidates += @(
    "C:\Program Files (x86)\Steam\steamapps\common\MountBlade Warband",
    "D:\SteamLibrary\steamapps\common\MountBlade Warband",
    "E:\SteamLibrary\steamapps\common\MountBlade Warband",
    "F:\SteamLibrary\steamapps\common\MountBlade Warband"
)
foreach ($c in $candidates) {
    if (Test-Path (Join-Path $c "mb_warband.exe")) { $gameDir = $c; break }
}
if (-not $gameDir) { throw "MountBlade Warband introuvable — renseigner `$gameDir manuellement." }

# 2. Téléchargement et extraction directe dans le dossier Warband
$zipUrl = "https://github.com/TheoPec/WarbandTogether/releases/download/v0.0.91-wave7/WarbandTogether-CoopParity-Wave7.zip"
$zipPath = Join-Path $env:TEMP "WarbandTogether-CoopParity-Wave7.zip"
$extractDir = Join-Path $env:TEMP "WarbandTogether-Wave7-extract"
Invoke-WebRequest -Uri $zipUrl -OutFile $zipPath -UseBasicParsing
if (Test-Path $extractDir) { Remove-Item $extractDir -Recurse -Force }
Expand-Archive -Path $zipPath -DestinationPath $extractDir -Force

$root = $extractDir
if (-not (Test-Path (Join-Path $root "Modules\NativeCoop"))) {
    $sub = Get-ChildItem $extractDir -Directory | Where-Object { Test-Path (Join-Path $_.FullName "Modules\NativeCoop") } | Select-Object -First 1
    if ($sub) { $root = $sub.FullName }
}
Copy-Item -Path (Join-Path $root "*") -Destination $gameDir -Recurse -Force
Remove-Item $extractDir -Recurse -Force -ErrorAction SilentlyContinue
Remove-Item $zipPath -Force -ErrorAction SilentlyContinue
Write-Host "Installation terminée dans : $gameDir" -ForegroundColor Green
```

---

### 3. Checklist de vérification post-installation (à contrôler par l'IA)
Après installation, vérifier la présence des fichiers suivants dans `<WarbandDir>` :

- **À la racine de `<WarbandDir>\` :**
  - `mb_warband_wse2.exe`
  - `mb_warband_wse2_dedicated.exe`
  - `warband_coop.asi`
  - `CoopWSEPlugin.dll`
  - `winmm.dll`
  - `coop_launch_all.bat`
  - `coop.ini.example`
- **Dans `<WarbandDir>\Modules\NativeCoop\` :**
  - Les **32 fichiers `.txt` compilés** (`menus.txt`, `scripts.txt`, `conversation.txt`, `mission_templates.txt`, `variables.txt`, `troops.txt`, `parties.txt`, `simple_triggers.txt`, etc.) + les dossiers d'assets statiques du module.

Commande de contrôle rapide pour l'IA :
```powershell
$d = "<WarbandDir>"
$req = "mb_warband_wse2.exe","mb_warband_wse2_dedicated.exe","warband_coop.asi","CoopWSEPlugin.dll","winmm.dll","coop_launch_all.bat","coop.ini.example"
$req | ForEach-Object { "$_ : $(Test-Path (Join-Path $d $_))" }
"Modules\NativeCoop *.txt count : $((Get-ChildItem (Join-Path $d 'Modules\NativeCoop') -Filter '*.txt').Count)"
```

---

### 4. Configuration Réseau Coop (`coop.ini`) — Gros PC (Hôte) + PC qui rejoint

#### Option 1 — Par Steam Friends *(recommandée, zéro ouverture de port)*
- **Gros PC (Hôte) uniquement :**
  1. Copier `coop.ini.example` en `coop.ini` *(ne pas écraser un `coop.ini` existant)*.
  2. Dans la section `[Steam]`, décommenter la ligne (enlever `;`) :
     ```ini
     SteamHost=1
     ```
  3. S'assurer que **Steam** est lancé.
- **PC qui rejoint (ex. ton frère) :**
  1. Installer exactement la même version du mod (Méthode A ou B).
  2. Ne pas modifier `coop.ini`.
  3. Lancer Steam, lancer `mb_warband_wse2.exe` en choisissant le module **`NativeCoop`**, puis cliquer **Rejoindre la partie / Join Game** sur le profil Steam de l'hôte.

#### Option 2 — Par LAN / Wi-Fi local / Tailscale
- **Gros PC (Hôte) :**
  1. Ouvrir les ports **UDP `7240-7247`** dans le pare-feu Windows (PowerShell **Administrateur**) :
     ```powershell
     New-NetFirewallRule -DisplayName "Warband Coop" -Direction Inbound -Action Allow -Protocol UDP -LocalPort 7240-7247 -Profile Any
     ```
  2. Relever l'adresse IPv4 locale (`Get-NetIPAddress -AddressFamily IPv4 | Where-Object { $_.InterfaceAlias -notmatch 'Loopback' } | Select-Object InterfaceAlias, IPAddress`).
  3. Laisser `HostIP=127.0.0.1` sur le gros PC.
- **PC qui rejoint :**
  1. Copier `coop.ini.example` en `coop.ini`.
  2. Mettre l'adresse IP du gros PC dans `[Coop]` (obligatoire en LAN pour que le transfert automatique vers les serveurs de bataille `7241/7243/7245/7247` fonctionne) :
     ```ini
     HostIP=<IP_IPV4_DU_GROS_PC>
     ```

*(Optionnel — mot de passe serveur : ajouter `Password=ton_mdp` sous `[Coop]` dans `coop.ini` sur l'hôte et sur les clients.)*

---

### 5. Lancement, Sauvegardes & Rappel des commandes Wave 7

- **Démarrer le serveur et le client sur le gros PC (Hôte) :**
  Exécuter `coop_launch_all.bat` dans `<WarbandDir>` (lance le serveur de campagne sur UDP `7240`, 2 serveurs de bataille sur `7241`/`7243` + IPC `7242`, et le client WSE2). Pour 4 batailles simultanées : `coop_launch_all.bat 4`.
  **Laisser les fenêtres console noires ouvertes** pendant toute la partie.
- **Rejoindre sur un autre PC :**
  Lancer **`mb_warband_wse2.exe`** *(pas `mb_warband.exe`)*, sélectionner le module **`NativeCoop`**.
- **Sauvegardes du monde partagé :**
  - Chemin : `Documents\Mount&Blade Warband WSE2\NativeCoop\Savegames\sg00.sav`
  - Autosave toutes les 20 minutes et à la déconnexion du dernier joueur.
  - Avant de fermer la console du serveur de campagne, taper `campaign_save`.
  - En cas de nouvelle campagne propre ou après une mise à jour majeure : sauvegarder puis supprimer/déplacer `sg00.sav` avant de relancer.
- **Fonctionnalités clés en jeu (Vagues 1 à 7) :**
  - **Combat en cours (`(In Battle)`) :** quand un joueur combat des bandits/seigneurs, la carte reste active pour les autres joueurs ; le groupe engagé affiche `(In Battle)`. Cliquer dessus (ou appuyer sur `B`) ouvre un menu parchemin natif pour rejoindre **l'un ou l'autre des 2 camps** (Équipe 1 Alliés ou Équipe 0 Adversaires/Bandits/Défenseurs).
  - **Rencontre 3D face-à-face sur la carte :** cliquer sur un autre joueur ou un seigneur IA ouvre la scène 3D extérieure native (*Prepare to fight!* PvP armée contre armée, *prêter allégeance*, *don de 100 / 500 / 1 000 deniers*, ou repartir en paix).
  - **Campagne native complète :** quêtes Guilde / Village / Taverne, entreprises (22 villes), tavernes, tournois & arène, campement (`Camp` + lecture de livres), gestion des fiefs, sièges, mercenariat / vassalité / mariage, rapports natifs.
  - **Dépannage rapide :**
    - *Bloqué au menu multijoueur lors d'une bataille* → vérifier `HostIP` dans `coop.ini` (en LAN) et les ports UDP `7240-7247`.
    - *Écran noir ou crash `Invalid Quick String ID`* → vérifier que les **32** fichiers `.txt` proviennent tous d'un même build complet (`compiled/NativeCoop/`).
    - *Déclaration de test :* les ajouts des Vagues 1–7 passent le build complet Python 2.7 et les 6 contrôles statiques (`tools/verify_coop_module.py`) ; ils sont marqués `In testing` dans `ROADMAP.MD` en attente de session réelle à 2 joueurs.

---

### 6. Développement & recompilation sur le gros PC (optionnel)

Si tu veux demander à l'IA de modifier le mod (source unique dans `wse2work/Native-Coop-master/*.py`) :

1. Installer Python 2.7.18 portable (sans polluer Python système), lancer le build complet (29 étapes) + les 6 vérifications, et synchroniser `compiled/NativeCoop/` :
   ```powershell
   .\tools\bootstrap_python27.ps1
   ```
2. Après chaque modification de `.py`, **toujours** lancer la vérification complète avant de déployer (**interdiction** de lancer un `process_*.py` isolé, sinon crash `Invalid Quick String ID`) :
   ```powershell
   python .\tools\verify_coop_module.py
   .\deploy_to_warband.ps1
   ```
3. Contraintes impératives :
   - Préserver les **59 globals C-ABI** dans `variables.txt` (`verify_coop_module.py` échoue si un nom est modifié).
   - Conserver un style **100 % natif Warband** (menus `module_game_menus.py`, dialogues `module_dialogs.py`, aucune UI externe / non-native).

---

## Upstream Warband Together

A co-op campaign mod for Mount & Blade: Warband, built on WSE2. Players share one campaign map with their own persistent characters and fight battles together. The goal is full parity with the native singleplayer campaign.

[![Roadmap status](https://warbandtogether.dev/progress.svg)](https://warbandtogether.dev)

The project is in early alpha. The [roadmap](https://warbandtogether.dev) tracks what works in co-op, feature by feature.

- **Upstream release:** [Night1099/WarbandTogether releases](https://github.com/Night1099/WarbandTogether/releases/latest) — [install guide](docs/INSTALL.md).
- **Build from source:** see the [build guide](docs/BUILD.md).
- **Contribute:** see [CONTRIBUTING.md](CONTRIBUTING.md). Third-party licenses are in [THIRD_PARTY_LICENSES.md](THIRD_PARTY_LICENSES.md).
