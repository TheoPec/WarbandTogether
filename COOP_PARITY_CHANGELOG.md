# Native Campaign Parity Expansion Changelog (`feat/native-campaign-parity`)

Pure module-system expansion on top of **WarbandTogether** (zero C/C++ binary changes — 100% drop-in compatible with WSE2 rev-1145 + `warband_coop.asi` + `CoopWSEPlugin.dll` + `winmm.dll`).

All UI additions strictly preserve **100% native Mount & Blade: Warband** menus (`module_game_menus.py`), dialogs (`module_dialogs.py`), presentations (`module_presentations.py`), and log messages (`display_message`).

> **Important status note:** All changes below pass the full 29-step Python 2.7 module build and automated static verification (`tools/verify_coop_module.py`). Live two-player runtime verification in Warband + WSE2 is still required — updated items are marked `In testing` in `ROADMAP.MD`.

## Protocol & Slot Extensions (Frozen C-ABI Preserved)
- All 59 C-ABI global variables resolved by `src/asi/asi_gvars.c` and `src/coop_gvars.c` are preserved verbatim.
- `ev 40` (`char_sync_packed_misc`): packed unused `int3` with `honor + 32768`, `faction`, `vassal`, `merc`, `ruler`, and `camping` flags.
- `ch49 ev 42`: `multiplayer_event_multiplayer_campaign_char_creation_town` (starting town picker).
- `ch49 ev 43`: `multiplayer_event_multiplayer_campaign_action` (multiplexed `coop_act_*` 1..39, outbox-aware via `script_coop_client_emit_action`).
- `ch125 ev 67`: `multiplayer_event_multiplayer_campaign_server_event_parity_state` (multiplexed `coop_parity_sync_*` 1..15).
- Safe non-overlapping slots: troop `170..209`, party/center `610..621`, player `74..78`.

## Wave 1 — Core Character, Honor, Party Cap, Companions & Battle Safety
- Background starting renown & honor in `coop_apply_character_creation`.
- Starting region/town picker wired to `ch49 ev 42` (`Praven`, `Reyvadin`, `Tulga`, `Sargoth`, `Jelkala`, `Shariz`).
- Full honor persistence (`@char_honor`), sync (`ev 40 int3` + `coop_change_player_honor`).
- Full durable persistence in `coop_save_character` / `coop_load_character` for allegiance, merc contract expiry, vassal/ruler flags, book reading, spouse/courtship, guild debt, prisoner recruit cooldown, camping, 22 town enterprises, and companion hero equipment (0..9), XP, attributes, and point pools.
- Enforced native party companion size cap (`script_coop_party_get_coop_companion_limit`) on village recruitment.
- Restricted dedicated-server `coop_event_end_battle` to `player_is_admin`.
- Pressing `B` with no battle active prints `"No battle is currently under way."`.
- Battle party freeze/unfreeze (`coop_battle_freeze_party` / `coop_battle_unfreeze_slot_parties`) on battle launch, apply, and abort.
- Dynamic `coop_player_faction` reading per-player `slot_troop_coop_faction`.
- Memoized `coop_update_player_map_icon` (`icon_camp` / `icon_player_horseman` / `icon_player`, broadcast-safe).
- Hourly `coop_parity_hour_tick` (book reading progress & skill bonus, rest healing & lame horse curing, nightly low-morale desertion, enemy lord ransom offers, merc contract expiry, weekly enterprise/fief/merc income).

## Wave 2 — Guild Master, Village Elder, Tavern Quests & Native Camp Menu
- Fixed `qst_deliver_wine` title/description ordering and register population (`s4`, `s6`, `reg5`, `s2` before `setup_quest_text`).
- Fixed `qst_persuade_lords_to_make_peace` granting `+2` honor when refusing gold reward.
- Fixed `qst_troublesome_bandits` kill attribution using `slot_party_coop_quest_target_owner` (fails cleanly if killed by another party).
- Added Guild Master failed/expired quest debt penalty (`+150` denars + `-1` town relation).
- Added `qst_deliver_cattle`, `qst_train_peasants_against_bandits`, and `qst_eliminate_bandits_infesting_village` quest texts/handlers.
- Wired native `mnu_camp`, `mnu_camp_action`, and `mnu_camp_action_read_book` for multiplayer coop (camping icon sync, reading bag books via `script_get_troop_item_amount`, recruiting prisoners, lord ransom offer response, defeated lord capture/release choice, founding kingdom, renouncing oath).

## Wave 3 — Map Encounters, Map Talks, Retreat, Loot & Ongoing Battles
- Expanded `mnu_multiplayer_campaign_encounter` with native options:
  - Auto-resolve (*"Order your troops to attack without you"*), tactics-scaled rearguard retreat, and surrender.
  - Join ongoing multiplayer battle on the map.
  - Cattle herd commands (drive onward / stop / slaughter for meat).
  - Caravan map commands (wait here / follow you / demand toll).
- Wired `coop_grant_battle_loot_item` (valid merchandise items), troublesome-bandit owner victory credit, allied lord battle-aid relation (`+2`), and defeated enemy lord capture/release prompt into `coop_victory_consequences_dedicated` and `coop_victory_consequences_local`.

## Wave 4 — Towns, Taverns, Marketplaces, Enterprises, Arena & Villages
- Fixed `module_dialogs.py` dialogs that hardcoded `trp_player` gold/actions:
  - **Tavern Keeper**: buy drinks round (1,000 denars -> `+1` town relation).
  - **Ransom Broker**: sell regular prisoners in coop visits via outbox/server action.
  - **Tavern Traveller**: pay 30 denars for pretender/companion locations.
  - **Guild Master**: donate 300 denars to poor (`+1` relation + honor), establish 8 native productive enterprises (Mill, Brewery, Ironworks, Oil Press, Winery, Wool Weavery, Tannery, Dyeworks), and sell/liquidate enterprises.
  - **Village Elder**: ask for volunteers and buy 1 or 3 heads of cattle.
  - **Companion Equipment**: emit `coop_act_save_companion_gear` on returning from `change_screen_equip_other`.
- Gated village recruitment & village trade in `mnu_coop_center_encounter` and server `coop_ev_cli_request_recruit` when a village is looted or bandit-infested.
- Added town rest (20 denars), arena melee practice fights, feast tournaments, village cattle purchase, village raiding, marketplace *"Assess the local prices"*, and hostile-town disguise/sneak-in option.

## Wave 5 — Mercenaries, Vassalage, Courtship, Siege Fixes, Fiefs & World News
- Persisted mercenary contracts (`lord_mercenary_service_verify_2`), swearing fealty (`lord_give_oath_10`), courtship (`lady_profess_admiration`), and marriage (`lord_groom_wedding_complete`) via `coop_client_emit_action`.
- Fixed **besieged-player silent troop loss** (`module_scripts.py` detaches waiting coop player parties before AI `inflict_casualties_to_party_group`).
- Fixed **local-siege defender casualties counted as yours** (`module_mission_templates.py` compares `dead_agent_no`'s team against the player agent's actual team instead of hardcoded `agent_is_ally`).
- Added siege camp preparation (`coop_act_siege_prepare`), claiming conquered fiefs (`coop_act_claim_center`), and native `mnu_coop_manage_fief` improvement menu (Manor, Mill, Watch Tower, School, Messenger Post, Prisoner Tower).
- Broadcast native war/peace world announcements (`coop_broadcast_world_event`) in `diplomacy_start_war_between_kingdoms` and `diplomacy_start_peace_between_kingdoms`.

## Wave 6 — Native Reports, Packaging & Portable Verification
- Updated `mnu_reports`, `mnu_character_report`, and `mnu_party_size_report` to read the live MP player troop/party (`script_coop_my_troop`, `script_coop_my_party`, `script_coop_party_get_coop_companion_limit`, `slot_troop_coop_book_item`, owned fiefs & enterprises).
- Made `module_info.py` honor `COOP_EXPORT_DIR` environment variable so builds work portably without hardcoding local paths.
- Added `deploy_to_warband.ps1` one-command installer with automatic timestamped backups.
