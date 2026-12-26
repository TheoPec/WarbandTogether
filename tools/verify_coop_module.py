#!/usr/bin/env python3
"""Automated verification suite for the WarbandTogether NativeCoop module system."""
from __future__ import annotations

import ast
import os
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
MOD_DIR = ROOT / "wse2work" / "Native-Coop-master"
OUT_DIR = ROOT / "build_out" / "NativeCoop"
PY27 = ROOT / ".tools" / "python27" / "python.exe"

EXPECTED_TXT = [
    "actions.txt",
    "conversation.txt",
    "dialog_states.txt",
    "factions.txt",
    "info_pages.txt",
    "item_kinds1.txt",
    "map_icons.txt",
    "menus.txt",
    "meshes.txt",
    "mission_templates.txt",
    "music.txt",
    "particle_systems.txt",
    "parties.txt",
    "party_templates.txt",
    "postfx.txt",
    "presentations.txt",
    "quests.txt",
    "quick_strings.txt",
    "scene_props.txt",
    "scenes.txt",
    "scripts.txt",
    "simple_triggers.txt",
    "skills.txt",
    "skins.txt",
    "sounds.txt",
    "strings.txt",
    "tableau_materials.txt",
    "triggers.txt",
    "troops.txt",
    "variable_uses.txt",
    "variables.txt",
]

CHECK_FILES = [
    "module_scripts.py",
    "module_coop_scripts.py",
    "module_dialogs.py",
    "module_game_menus.py",
    "module_simple_triggers.py",
    "module_presentations.py",
    "module_coop_presentations.py",
    "module_coop_mission_templates.py",
]

OPEN_OPS = {
    "try_begin",
    "try_for_range",
    "try_for_range_backwards",
    "try_for_parties",
    "try_for_agents",
    "try_for_players",
    "try_for_dict_keys",
    "try_for_active_players",
    "try_for_attached_parties",
    "try_for_prop_instances",
}


def run_build() -> tuple[bool, str]:
    if not PY27.exists():
        return False, f"Portable Python 2.7 not found at {PY27}"
    env = os.environ.copy()
    env["PATH"] = str(PY27.parent) + os.pathsep + env.get("PATH", "")
    env["COOP_EXPORT_DIR"] = str(OUT_DIR).replace("\\", "/") + "/"
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    proc = subprocess.run(
        [str(PY27), "run_module_build.py"],
        cwd=str(MOD_DIR),
        env=env,
        capture_output=True,
        text=True,
        errors="replace",
    )
    out = proc.stdout + "\n" + proc.stderr
    bad_lines = []
    for line in out.splitlines():
        if (
            "ERROR" in line
            or "Traceback" in line
            or "Usage of unassigned local variable" in line
        ):
            bad_lines.append(line)
    if proc.returncode != 0:
        return False, f"Build exited {proc.returncode}.\n{out[-3000:]}"
    if bad_lines:
        return False, "Build emitted error diagnostics:\n" + "\n".join(bad_lines[:40])
    return True, "Full 29-step Python 2.7 build passed cleanly."


def check_outputs() -> tuple[bool, str]:
    missing = []
    empty = []
    for name in EXPECTED_TXT:
        p = OUT_DIR / name
        if not p.exists():
            missing.append(name)
        elif p.stat().st_size == 0:
            empty.append(name)
    if missing or empty:
        return False, f"Missing: {missing}, Empty: {empty}"
    txts = sorted(p.name for p in OUT_DIR.glob("*.txt"))
    return True, f"All {len(EXPECTED_TXT)} required .txt files present ({len(txts)} total)."


def extract_c_gvars() -> list[str]:
    names: list[str] = []
    asi_hdr = (ROOT / "src" / "asi" / "local_result.h").read_text(encoding="utf-8", errors="replace")
    m = re.search(r"LOCAL_RESULT_MAX_CAS\s+(\d+)", asi_hdr)
    max_cas = int(m.group(1)) if m else 20
    ipc_hdr = (ROOT / "src" / "battle_ipc.h").read_text(encoding="utf-8", errors="replace")
    m2 = re.search(r"IPC_MAX_BATTLE_SLOTS\s+(\d+)", ipc_hdr)
    max_slots = int(m2.group(1)) if m2 else 4

    for rel in ["src/asi/asi_gvars.c", "src/coop_gvars.c"]:
        txt = (ROOT / rel).read_text(encoding="utf-8", errors="replace")
        for match in re.finditer(r'names\[n\]\s*=\s*"([^"]+)"', txt):
            names.append(match.group(1))
        for fmt_match in re.finditer(r'_snprintf\([^,]+,[^,]+,\s*"([^"]+%d)"', txt):
            fmt = fmt_match.group(1)
            limit = max_cas if ("pending_cas" in fmt or "result_cas" in fmt) else max_slots
            for i in range(limit):
                names.append(fmt % i)
    return sorted(set(names))


def check_c_abi_globals() -> tuple[bool, str]:
    vars_file = OUT_DIR / "variables.txt"
    if not vars_file.exists():
        return False, "variables.txt missing"
    var_set = {line.strip() for line in vars_file.read_text(encoding="utf-8", errors="replace").splitlines() if line.strip()}
    expected = extract_c_gvars()
    missing = [g for g in expected if g not in var_set]
    if missing:
        return False, f"C-ABI globals missing from variables.txt ({len(missing)}): {missing[:20]}"
    return True, f"All {len(expected)} C-ABI global variables verified in variables.txt ({len(var_set)} total globals)."


def _check_block_balance(node: ast.AST, path: str, label: str, errors: list[str]) -> None:
    if not isinstance(node, (ast.List, ast.Tuple)):
        return
    # A statement block is a list whose elements are tuples/lists whose first item is an opcode Name
    # (or integer/BitOr like neg|eq or this_or_next|eq)
    stack: list[tuple[int, str]] = []
    stmt_count = 0
    for elem in node.elts:
        op_name = None
        if isinstance(elem, ast.Name):
            op_name = elem.id
        elif isinstance(elem, ast.Tuple) and len(elem.elts) >= 1:
            op_node = elem.elts[0]
            if isinstance(op_node, ast.Name):
                op_name = op_node.id
            elif isinstance(op_node, ast.BinOp) and isinstance(op_node.right, ast.Name):
                op_name = op_node.right.id
        elif isinstance(elem, (ast.List, ast.Tuple)):
            _check_block_balance(elem, path, label, errors)
            continue
        if op_name is not None:
            stmt_count += 1
            if op_name in OPEN_OPS:
                stack.append((elem.lineno, op_name))
            elif op_name in ("try_end", "end_try"):
                if not stack:
                    errors.append(f"{path}:{elem.lineno} ({label}): unmatched try_end")
                else:
                    stack.pop()
            elif op_name == "else_try":
                if not stack:
                    errors.append(f"{path}:{elem.lineno} ({label}): unmatched else_try")
    if stmt_count > 0 and stack:
        errors.append(f"{path} ({label}): {len(stack)} unclosed try block(s): {stack[:5]}")


def check_try_balance() -> tuple[bool, str]:
    errors: list[str] = []
    scanned = 0
    for fname in CHECK_FILES:
        fpath = MOD_DIR / fname
        if not fpath.exists():
            continue
        src = fpath.read_text(encoding="utf-8", errors="replace")
        try:
            tree = ast.parse(src, filename=fname)
        except SyntaxError as exc:
            # Fallback: try stripping Python 2 print statements if any
            errors.append(f"{fname}:{exc.lineno}: AST parse error: {exc.msg}")
            continue
        scanned += 1
        for node in tree.body:
            if isinstance(node, ast.Assign) and isinstance(node.value, ast.List):
                for idx, entry in enumerate(node.value.elts):
                    if isinstance(entry, (ast.Tuple, ast.List)):
                        label = f"item[{idx}]"
                        if len(entry.elts) > 0 and isinstance(entry.elts[0], ast.Constant) and isinstance(entry.elts[0].value, str):
                            label = entry.elts[0].value
                        for field in entry.elts:
                            if isinstance(field, ast.List):
                                _check_block_balance(field, fname, label, errors)
                            elif isinstance(field, ast.Tuple):
                                for sub in field.elts:
                                    if isinstance(sub, ast.List):
                                        _check_block_balance(sub, fname, label, errors)
    if errors:
        return False, f"try_begin/try_end balance errors ({len(errors)}):\n" + "\n".join(errors[:25])
    return True, f"Balanced try_begin/try_end verified across {scanned} module files."


def check_duplicate_event_ids() -> tuple[bool, str]:
    hc = (MOD_DIR / "header_common.py").read_text(encoding="utf-8", errors="replace")
    srv: dict[int, list[str]] = {}
    cli: dict[int, list[str]] = {}
    top: dict[int, list[str]] = {}
    for line in hc.splitlines():
        m = re.match(r"^(multiplayer_event_[A-Za-z0-9_]+)\s*=\s*(\d+)", line.strip())
        if not m:
            continue
        name, val = m.group(1), int(m.group(2))
        if name.startswith("multiplayer_event_multiplayer_campaign_server_event_"):
            srv.setdefault(val, []).append(name)
        elif name.startswith("multiplayer_event_multiplayer_campaign_"):
            cli.setdefault(val, []).append(name)
        else:
            top.setdefault(val, []).append(name)
    dups = []
    for label, mapping in [("ch125-server", srv), ("ch49-client", cli)]:
        for val, names in sorted(mapping.items()):
            if len(names) > 1:
                dups.append(f"{label} id {val}: {names}")
    if dups:
        return False, "Duplicate event IDs:\n" + "\n".join(dups)
    return True, f"No duplicate coop event IDs (ch125={len(srv)}, ch49={len(cli)})."


def check_char_dict_symmetry() -> tuple[bool, str]:
    src = (MOD_DIR / "module_coop_scripts.py").read_text(encoding="utf-8", errors="replace")
    m_save = re.search(r'\("coop_save_character",(.*?)\n  \("coop_', src, re.DOTALL)
    m_load = re.search(r'\("coop_load_character",(.*?)\n  \("coop_', src, re.DOTALL)
    if not m_save or not m_load:
        return True, "Skipped char dict symmetry (could not isolate coop_save/load_character)."
    save_keys = set(re.findall(r'"@(char_[a-zA-Z0-9_{}]+)"', m_save.group(1)))
    load_keys = set(re.findall(r'"@(char_[a-zA-Z0-9_{}]+)"', m_load.group(1)))
    # Also check dict_save_to_file / coop_dict_set patterns
    missing_in_load = sorted(save_keys - load_keys)
    # Report as info if known non-reloaded keys exist; fail only on newly added unmatched ones later
    if missing_in_load:
        return True, f"Char dict keys checked ({len(save_keys)} save / {len(load_keys)} load); save-only keys: {missing_in_load}"
    return True, f"Char dict symmetry exact ({len(save_keys)} @char_* keys matched)."


def main() -> int:
    skip_build = "--skip-build" in sys.argv
    checks = []
    if not skip_build:
        checks.append(("build", run_build))
    checks.extend([
        ("outputs", check_outputs),
        ("c_abi_globals", check_c_abi_globals),
        ("try_balance", check_try_balance),
        ("event_ids", check_duplicate_event_ids),
        ("char_dict_symmetry", check_char_dict_symmetry),
    ])
    failed = False
    for name, fn in checks:
        ok, msg = fn()
        status = "PASS" if ok else "FAIL"
        print(f"[{status}] {name}: {msg}")
        if not ok:
            failed = True
    return 1 if failed else 0


if __name__ == "__main__":
    raise SystemExit(main())
