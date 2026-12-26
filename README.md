# Warband Together — Édition Coop Campagne Native (Wave 7)

Fork de **Night1099/WarbandTogether** poussé vers la parité complète avec la campagne solo native de *Mount & Blade: Warband* (**Waves 1 à 7**, 100 % UI/assets du jeu de base, zéro modification C/C++).

Voir [COOP_PARITY_CHANGELOG.md](COOP_PARITY_CHANGELOG.md) pour la liste détaillée des ajouts (marqueur `(In Battle)` + choix de l'un des 2 camps en cliquant sur un combat en cours, rencontres 3D face-à-face joueur-vs-joueur & seigneurs IA, PvP, allégeance, dons d'or, quêtes, tavernes, entreprises, sièges, fiefs, campement, rapports, etc.).

## Transfert & Installation rapide sur un autre PC

### Méthode 1 — 1 clic (Jouer directement, sans Git ni Python)
1. Télécharger `WarbandTogether-CoopParity-Wave7.zip` depuis la page [Releases](https://github.com/TheoPec/WarbandTogether/releases/latest).
2. Extraire tout le contenu **directement dans le dossier Steam `MountBlade Warband\`** (à côté de `mb_warband.exe`).
3. Lancer `coop_launch_all.bat` (pour héberger + jouer) ou `mb_warband_wse2.exe` en choisissant le module **`NativeCoop`** (pour rejoindre).

### Méthode 2 — Cloner le repo complet (jouer ou continuer à coder)
Les 32 fichiers compilés `.txt` de la Wave 7 sont déjà inclus dans `compiled/NativeCoop/`.

```powershell
git clone https://github.com/TheoPec/WarbandTogether.git
cd WarbandTogether
.\deploy_to_warband.ps1 -InstallFullMod
```

*(Si le mod de base `WarbandTogether v0.0.91` est déjà installé dans `Modules\NativeCoop`, lance simplement `.\deploy_to_warband.ps1`.)*

### Recompiler après modification du code (`.py`)
```powershell
.\tools\bootstrap_python27.ps1
python .\tools\verify_coop_module.py
```

---

## Upstream Warband Together

A co-op campaign mod for Mount & Blade: Warband, built on WSE2. Players share one campaign map with their own persistent characters and fight battles together. The goal is full parity with the native singleplayer campaign.

[![Roadmap status](https://warbandtogether.dev/progress.svg)](https://warbandtogether.dev)

The project is in early alpha. The [roadmap](https://warbandtogether.dev) tracks what works in co-op, feature by feature.

- **Upstream release:** [Night1099/WarbandTogether releases](https://github.com/Night1099/WarbandTogether/releases/latest) — [install guide](docs/INSTALL.md).
- **Build from source:** see the [build guide](docs/BUILD.md).
- **Contribute:** see [CONTRIBUTING.md](CONTRIBUTING.md). Third-party licenses are in [THIRD_PARTY_LICENSES.md](THIRD_PARTY_LICENSES.md).
