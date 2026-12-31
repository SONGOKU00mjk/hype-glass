#!/usr/bin/env python3
"""Live game-mode checks for Hypr Glass: manual toggle, app hooks, restore."""
import importlib.util, json, os, re, shutil, subprocess, sys, time, traceback
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
HOME = Path.home()
CONF = HOME / ".config" / "hypr"
BIN = HOME / ".local" / "bin" / "hypr-rice"
EVID = ROOT / "tests" / "evidence" / "phase7-live"
WTYPE = ROOT / "tests" / "nested" / "tools" / "wtype" / "build" / "wtype"
ORIGINAL_WS_FILE = ROOT / "tests" / "evidence" / "phase6-live" / "original-workspace.txt"
STATE_DIR = CONF / "rice" / "state"
SNAP = STATE_DIR / ".game-snapshot"
TOKEN = STATE_DIR / ".game-dnd-token"
BADGE = CONF / "waybar" / "scripts" / "game-badge.sh"
TITLE = "GameTest"
OPTIONS = [
    "decoration:rounding",
    "general:border_size",
    "general:gaps_in",
    "general:gaps_out",
    "animations:enabled",
    "decoration:shadow:enabled",
    "decoration:blur:enabled",
    "misc:vrr",
    "general:allow_tearing",
]
EXPECT_ON = {
    "decoration:rounding": 0,
    "general:border_size": 0,
    "general:gaps_in": "0 0 0 0",
    "general:gaps_out": "0 0 0 0",
    "animations:enabled": False,
    "decoration:shadow:enabled": False,
    "decoration:blur:enabled": False,
    "misc:vrr": 3,
    "general:allow_tearing": True,
}
EXPECT_BASE = {
    "decoration:rounding": 14,
    "general:border_size": 2,
    "general:gaps_in": "8 8 8 8",
    "general:gaps_out": "16 16 16 16",
    "animations:enabled": True,
    "decoration:shadow:enabled": True,
    "decoration:blur:enabled": False,
    "misc:vrr": 3,
    "general:allow_tearing": True,
}

spec = importlib.util.spec_from_file_location("theme_matrix_helpers", ROOT / "tests" / "live" / "theme-matrix.py")
tm = importlib.util.module_from_spec(spec)
spec.loader.exec_module(tm)

failures = []
def fail(where, msg):
    failures.append(where + ": " + msg)
    print("FAIL " + where + ": " + msg)

def chk(rec, name, cond, detail=""):
    rec["checks"][name] = {"ok": bool(cond), "detail": str(detail)}
    if not cond:
        fail(rec["phase"], name + " (" + str(detail) + ")")

def plugin_names():
    txt = tm.hctl("plugin", "list").stdout
    return set(re.findall(r"Plugin (\S+) by", txt))

def status_text():
    return tm.sh([str(BIN), "status"], timeout=10).stdout

def status_lines():
    return [l.strip() for l in status_text().splitlines()]

def glass_current():
    m = re.search(r"^glass:\s*(.+)$", status_text(), re.M)
    return m.group(1) if m else ""

def glass_features():
    try:
        return json.loads(tm.sh(["hyprctl", "-j", "hyprglass", "status"]).stdout)
    except Exception:
        return {}

def read_state():
    try:
        return (STATE_DIR / "game-mode").read_text().strip()
    except Exception:
        return ""

def opt(name):
    r = tm.sh(["hyprctl", "-j", "getoption", name], timeout=10)
    try:
        d = json.loads(r.stdout)
    except Exception:
        return "PARSE:" + r.stdout.strip() + ":" + r.stderr.strip()
    for key in ("int", "bool", "float", "css", "str"):
        if key in d:
            return d[key]
    return d.get("value", d)

def mako_list_raw():
    return tm.sh(["makoctl", "list", "-j"], timeout=8).stdout

def mako_dnd():
    out = tm.sh(["makoctl", "mode"], timeout=5).stdout
    return any(line.strip() == "do-not-disturb" for line in out.splitlines())

def badge_json():
    out = tm.sh(["bash", str(BADGE)], timeout=5).stdout
    try:
        return json.loads(out)
    except Exception:
        return {"text": "<invalid>", "raw": out}

def waybar_visible():
    in_top = False
    for line in tm.layers_text().splitlines():
        if re.match(r"\s*Layer level \d+", line):
            in_top = "Layer level 2 (top):" in line
        elif in_top and "namespace: waybar" in line:
            return True
    return False

def pids():
    return {"waybar": tm.pgrep_x("waybar"), "mako": tm.pgrep_x("mako")}

def configerrors():
    return tm.hctl("configerrors").stdout.strip()

def token_exists():
    return TOKEN.exists()

def snapshot_text():
    try:
        return SNAP.read_text()
    except Exception:
        return ""

def focus_and_verify(title):
    tm.focus_ws("9"); time.sleep(0.15)
    tm.dispatch('hl.dsp.focus({ window = "title:%s" })' % title)
    ok = tm.wait_until(lambda: (tm.active_window() or {}).get("title") == title, 2.0)
    aw = tm.active_window() or {}
    ws = tm.active_ws_id()
    return bool(ok and aw.get("title") == title and str(ws) == "9"), {"title": aw.get("title"), "ws": ws}

def set_resolve(value):
    expr = "hl.config({ input = { resolve_binds_by_sym = %s } })" % ("true" if value else "false")
    r = tm.sh(["hyprctl", "eval", expr], timeout=10)
    ok = tm.wait_until(lambda: opt("input:resolve_binds_by_sym") is value, 2.5)
    return bool(r.returncode == 0 and ok), {"rc": r.returncode, "out": (r.stdout + r.stderr).strip(), "value": opt("input:resolve_binds_by_sym")}

def inject_game_chord():
    return tm.sh([str(WTYPE), "-M", "logo", "-M", "shift", "-s", "60", "-P", "g", "-s", "60", "-p", "g", "-s", "60", "-m", "shift", "-m", "logo"], timeout=6)

def close_game(p):
    if tm.find_win(TITLE) is not None:
        tm.dispatch('hl.dsp.window.close({ window = "title:%s" })' % TITLE)
        tm.wait_until(lambda: tm.find_win(TITLE) is None, 3.0)
    if p is not None and p.poll() is None:
        try:
            p.terminate(); p.wait(timeout=1.5)
        except Exception:
            try: p.kill()
            except Exception: pass
    tm.wait_until(lambda: tm.find_win(TITLE) is None, 2.0)

def sample_toggle_on():
    t0 = time.monotonic()
    events = []
    last = {}
    def note(event, value, t):
        if last.get(event) != value:
            events.append({"t": round(t, 3), "event": event, "value": value})
            last[event] = value
    first_toast = None
    first_toast_raw = None
    waybar_stopped = None
    mako_stopped = None
    samples = 0
    while time.monotonic() - t0 < 8.5:
        t = time.monotonic() - t0
        st = read_state()
        wp = pids()
        wb = waybar_visible()
        raw = mako_list_raw() if wp["mako"] else ""
        note("state", st, t)
        note("waybar_visible", wb, t)
        note("waybar_running", bool(wp["waybar"]), t)
        note("mako_running", bool(wp["mako"]), t)
        samples += 1
        if "GAME ON" in raw and first_toast is None:
            first_toast = t
            first_toast_raw = raw[:1200]
            note("toast_game_on", True, t)
        if waybar_stopped is None and not wp["waybar"]:
            waybar_stopped = t
            note("waybar_stopped", True, t)
        if mako_stopped is None and not wp["mako"]:
            mako_stopped = t
            note("mako_stopped", True, t)
        if st == "on" and first_toast is not None and waybar_stopped is not None and mako_stopped is not None:
            break
        time.sleep(0.05)
    return {
        "events": events,
        "first_toast": first_toast,
        "first_toast_raw": first_toast_raw,
        "waybar_stopped": waybar_stopped,
        "mako_stopped": mako_stopped,
        "samples": samples,
        "duration": round(time.monotonic() - t0, 3),
    }

def main():
    if not os.environ.get("HYPRLAND_INSTANCE_SIGNATURE"):
        print("HYPRLAND_INSTANCE_SIGNATURE is not set", file=sys.stderr)
        return 2
    if read_state() != "off":
        print("baseline game-mode is not off; refusing to run", file=sys.stderr)
        return 2
    EVID.mkdir(parents=True, exist_ok=True)
    results = {"phases": [], "values": {}, "final": {}}
    original_ws = ORIGINAL_WS_FILE.read_text().strip() if ORIGINAL_WS_FILE.exists() else str(tm.active_ws_id())
    results["values"]["original_ws"] = original_ws
    p = None
    resolve_changed = False
    attempted_toggle = False

    def phase(name):
        rec = {"phase": name, "checks": {}, "values": {}}
        results["phases"].append(rec)
        print("=== " + name + " ===")
        return rec

    try:
        # Clean up only a leftover disposable test window.
        if tm.find_win(TITLE) is not None:
            tm.dispatch('hl.dsp.window.close({ window = "title:%s" })' % TITLE)
            tm.wait_until(lambda: tm.find_win(TITLE) is None, 3.0)
        pids0 = pids()
        names0 = plugin_names()
        base_opts = {name: opt(name) for name in OPTIONS}
        resolve0 = opt("input:resolve_binds_by_sym")
        results["values"]["initial_pids"] = pids0
        results["values"]["baseline_plugins"] = sorted(names0)
        results["values"]["baseline_options"] = base_opts
        print("initial pids", pids0, "original_ws", original_ws, "plugins", sorted(names0))

        # ---- Baseline ----
        rec = phase("baseline")
        st_lines = status_lines()
        rec["values"]["status"] = st_lines
        chk(rec, "state_off", read_state() == "off", read_state())
        chk(rec, "status_game_off", "game-mode: off" in st_lines, st_lines)
        chk(rec, "current_in_sync", any(l.startswith("current:") and "(in sync)" in l for l in st_lines), st_lines)
        chk(rec, "configerrors_empty", configerrors() == "", configerrors()[:200])
        chk(rec, "waybar_visible", waybar_visible(), tm.layers_text()[:300])
        chk(rec, "mako_dnd_off", not mako_dnd(), mako_dnd())
        chk(rec, "badge_empty", badge_json().get("text") == "", badge_json())
        chk(rec, "no_game_toast", "GAME ON" not in mako_list_raw(), "GAME ON" in mako_list_raw())
        feats0 = glass_features()
        f0 = feats0.get("features", {})
        rec["values"]["hyprglass_status"] = feats0
        chk(rec, "glass_layers_enabled", f0.get("layers", {}).get("enabled") is True, f0.get("layers"))
        chk(rec, "glass_popups_enabled", f0.get("popups", {}).get("enabled") is True, f0.get("popups"))
        chk(rec, "baseline_options", base_opts == EXPECT_BASE, {"actual": base_opts, "expected": EXPECT_BASE})
        chk(rec, "resolve_binds_by_sym_false", resolve0 is False, resolve0)
        chk(rec, "plugins_expected", {"scrolloverview", "hyprglass"} <= names0, sorted(names0))
        chk(rec, "no_hyprliquid", "hyprliquid" not in names0, sorted(names0))
        chk(rec, "snapshot_absent", not SNAP.exists(), snapshot_text())
        chk(rec, "dnd_token_absent", not token_exists(), token_exists())
        chk(rec, "waybar_pid_stable", pids()["waybar"] == pids0["waybar"], pids())
        chk(rec, "mako_pid_stable", pids()["mako"] == pids0["mako"], pids())

        # ---- Test window ----
        rec = phase("test-window")
        tm.focus_ws("9"); time.sleep(0.2)
        foot = shutil.which("foot")
        if not foot:
            raise RuntimeError("foot is not on PATH")
        p = subprocess.Popen([
            foot, "-c", str(CONF / "foot" / "foot.ini"), "-a", "RiceGame", "-T", TITLE, "-e", "sleep", "600",
        ], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, cwd=str(HOME))
        found = tm.wait_until(lambda: tm.find_win(TITLE) is not None, 4.0)
        chk(rec, "window_found", found, found)
        if not found:
            raise RuntimeError("GameTest window did not open")
        win = tm.find_win(TITLE) or {}
        rec["values"]["window"] = {"class": win.get("class"), "title": win.get("title"), "at": win.get("at"), "size": win.get("size"), "floating": win.get("floating")}
        chk(rec, "window_title", win.get("title") == TITLE, win.get("title"))
        chk(rec, "window_tiled", not win.get("floating", False), win.get("floating"))
        chk(rec, "window_process_alive", p.poll() is None, p.poll())
        ok_focus, fdet = focus_and_verify(TITLE)
        rec["values"]["focus"] = fdet
        chk(rec, "focused_on_test_window", ok_focus, fdet)
        if not ok_focus:
            raise RuntimeError("could not focus GameTest: " + str(fdet))

        # ---- Game on via Super+Shift+G ----
        rec = phase("game-on")
        resolve_changed = True
        ok_res, det = set_resolve(True)
        rec["values"]["resolve_set_true"] = det
        chk(rec, "resolve_binds_by_sym_true", ok_res, det)
        if not ok_res:
            raise RuntimeError("could not enable resolve_binds_by_sym: " + str(det))
        ok_focus, fdet = focus_and_verify(TITLE)
        rec["values"]["focus_before_inject"] = fdet
        chk(rec, "focused_before_inject", ok_focus, fdet)
        if not ok_focus:
            raise RuntimeError("could not focus GameTest before injection: " + str(fdet))
        attempted_toggle = True
        ir = inject_game_chord()
        rec["values"]["wtype"] = {"rc": ir.returncode, "out": (ir.stdout + ir.stderr).strip()}
        chk(rec, "wtype_chord_exit", ir.returncode == 0, rec["values"]["wtype"])
        if ir.returncode != 0:
            raise RuntimeError("wtype chord failed")
        timeline = sample_toggle_on()
        rec["values"]["timeline"] = timeline
        tm.wait_until(lambda: read_state() == "on" and not pids()["waybar"] and not pids()["mako"] and token_exists() and SNAP.exists(), 6.0)
        print("game-on timeline", json.dumps(timeline, ensure_ascii=False))
        st_lines = status_lines()
        rec["values"]["status"] = st_lines
        feats = glass_features()
        f = feats.get("features", {})
        rec["values"]["hyprglass_status"] = feats
        opts_on = {name: opt(name) for name in OPTIONS}
        rec["values"]["options"] = opts_on
        bj = badge_json()
        rec["values"]["badge"] = bj
        snap = snapshot_text()
        rec["values"]["snapshot_text"] = snap
        chk(rec, "state_on", read_state() == "on", read_state())
        chk(rec, "status_game_on", "game-mode: on" in st_lines, st_lines)
        chk(rec, "current_in_sync", any(l.startswith("current:") and "(in sync)" in l for l in st_lines), st_lines)
        chk(rec, "configerrors_empty", configerrors() == "", configerrors()[:200])
        chk(rec, "waybar_stopped", not pids()["waybar"], pids())
        chk(rec, "mako_stopped", not pids()["mako"], pids())
        chk(rec, "badge_on", bj.get("text") == "󰓏 GAME" and bj.get("class") == "on", bj)
        chk(rec, "glass_layers_disabled", f.get("layers", {}).get("enabled") is False, f.get("layers"))
        chk(rec, "glass_popups_disabled", f.get("popups", {}).get("enabled") is False, f.get("popups"))
        chk(rec, "glass_windows_inactive", f.get("windows", {}).get("active") is False, f.get("windows"))
        chk(rec, "options_game_on", opts_on == EXPECT_ON, {"actual": opts_on, "expected": EXPECT_ON})
        chk(rec, "snapshot_waybar_running", "waybar_running=yes" in snap, snap)
        chk(rec, "snapshot_waybar_visible", "waybar_visible=yes" in snap, snap)
        chk(rec, "snapshot_mako_running", "mako_running=yes" in snap, snap)
        chk(rec, "snapshot_mako_dnd_off", "mako_dnd=no" in snap, snap)
        chk(rec, "dnd_token_present", token_exists(), token_exists())
        chk(rec, "test_window_alive", tm.find_win(TITLE) is not None and p.poll() is None, tm.find_win(TITLE))
        names = plugin_names()
        rec["values"]["plugins"] = sorted(names)
        chk(rec, "plugins_expected", {"scrolloverview", "hyprglass"} <= names, sorted(names))
        chk(rec, "no_hyprliquid", "hyprliquid" not in names, sorted(names))
        chk(rec, "toast_seen", timeline["first_toast"] is not None, timeline["first_toast"])
        chk(rec, "waybar_stopped_seen", timeline["waybar_stopped"] is not None, timeline["waybar_stopped"])
        chk(rec, "mako_stopped_after_toast", timeline["mako_stopped"] is not None and timeline["first_toast"] is not None and timeline["mako_stopped"] > timeline["first_toast"], timeline)

        # ---- Game off via Super+Shift+G ----
        rec = phase("game-off")
        chk(rec, "pre_state_on", read_state() == "on", read_state())
        resolve_changed = True
        ok_res, det = set_resolve(True)
        rec["values"]["resolve_set_true"] = det
        chk(rec, "resolve_binds_by_sym_true", ok_res, det)
        if not ok_res:
            raise RuntimeError("could not enable resolve_binds_by_sym for off: " + str(det))
        ok_focus, fdet = focus_and_verify(TITLE)
        rec["values"]["focus_before_inject"] = fdet
        chk(rec, "focused_before_inject", ok_focus, fdet)
        if not ok_focus:
            raise RuntimeError("could not focus GameTest before off injection: " + str(fdet))
        ir = inject_game_chord()
        rec["values"]["wtype"] = {"rc": ir.returncode, "out": (ir.stdout + ir.stderr).strip()}
        chk(rec, "wtype_chord_exit", ir.returncode == 0, rec["values"]["wtype"])
        if ir.returncode != 0:
            raise RuntimeError("wtype chord failed for off")
        settled = tm.wait_until(lambda: read_state() == "off" and not token_exists() and bool(pids()["waybar"]) and bool(pids()["mako"]) and not mako_dnd() and waybar_visible(), 8.0)
        rec["values"]["settle_off"] = settled
        def off_reload_settled():
            ff = glass_features().get("features", {})
            return (ff.get("layers", {}).get("enabled") is True
                    and opt("input:resolve_binds_by_sym") is False
                    and opt("decoration:rounding") == base_opts["decoration:rounding"])
        settled2 = tm.wait_until(off_reload_settled, 3.0)
        rec["values"]["settle_reload"] = settled2
        chk(rec, "settled_off", settled, settled)
        chk(rec, "reload_settled", settled2, settled2)
        st_lines = status_lines()
        rec["values"]["status"] = st_lines
        feats = glass_features()
        f = feats.get("features", {})
        rec["values"]["hyprglass_status"] = feats
        opts_off = {name: opt(name) for name in OPTIONS}
        rec["values"]["options"] = opts_off
        bj = badge_json()
        rec["values"]["badge"] = bj
        names = plugin_names()
        rec["values"]["plugins"] = sorted(names)
        chk(rec, "state_off", read_state() == "off", read_state())
        chk(rec, "status_game_off", "game-mode: off" in st_lines, st_lines)
        chk(rec, "current_in_sync", any(l.startswith("current:") and "(in sync)" in l for l in st_lines), st_lines)
        chk(rec, "configerrors_empty", configerrors() == "", configerrors()[:200])
        chk(rec, "waybar_visible_restored", waybar_visible(), tm.layers_text()[:300])
        chk(rec, "mako_dnd_off", not mako_dnd(), mako_dnd())
        chk(rec, "badge_empty", bj.get("text") == "", bj)
        chk(rec, "glass_layers_enabled", f.get("layers", {}).get("enabled") is True, f.get("layers"))
        chk(rec, "glass_popups_enabled", f.get("popups", {}).get("enabled") is True, f.get("popups"))
        chk(rec, "options_restored", opts_off == base_opts, {"actual": opts_off, "baseline": base_opts})
        chk(rec, "resolve_binds_by_sym_false", opt("input:resolve_binds_by_sym") is False, opt("input:resolve_binds_by_sym"))
        chk(rec, "snapshot_absent", not SNAP.exists(), snapshot_text())
        chk(rec, "dnd_token_absent", not token_exists(), token_exists())
        chk(rec, "test_window_alive", tm.find_win(TITLE) is not None and p.poll() is None, tm.find_win(TITLE))
        chk(rec, "waybar_restarted", bool(pids()["waybar"]) and pids()["waybar"] != pids0["waybar"], pids())
        chk(rec, "mako_restarted", bool(pids()["mako"]) and pids()["mako"] != pids0["mako"], pids())
        chk(rec, "plugins_expected", {"scrolloverview", "hyprglass"} <= names, sorted(names))
        chk(rec, "no_hyprliquid", "hyprliquid" not in names, sorted(names))
        chk(rec, "resolve_reset_by_reload", opt("input:resolve_binds_by_sym") is False, opt("input:resolve_binds_by_sym"))

        # ---- Cleanup and final ----
        close_game(p)
        p = None
        ok_res, det = set_resolve(False)
        results["values"]["final_resolve"] = det
        tm.focus_ws(original_ws); time.sleep(0.35)
        st_lines = status_lines()
        feats = glass_features()
        f = feats.get("features", {})
        names = plugin_names()
        final_opts = {name: opt(name) for name in OPTIONS}
        bj = badge_json()
        final_ws = tm.active_ws_id()
        results["final"] = {
            "status": st_lines,
            "configerrors": configerrors(),
            "plugins": sorted(names),
            "glass": glass_current(),
            "state": read_state(),
            "waybar_visible": waybar_visible(),
            "mako_dnd": mako_dnd(),
            "badge": bj,
            "options": final_opts,
            "resolve_binds_by_sym": opt("input:resolve_binds_by_sym"),
            "active_ws": final_ws,
            "snapshot_exists": SNAP.exists(),
            "token_exists": token_exists(),
            "test_windows": [c.get("title") for c in tm.clients() if c.get("title") == TITLE],
        }
        if read_state() != "off": fail("final", "game-mode not off")
        if "game-mode: off" not in st_lines: fail("final", "status game-mode not off")
        if not any(l.startswith("current:") and "(in sync)" in l for l in st_lines): fail("final", "current not in sync")
        if not any("violet-bloom" in l for l in st_lines): fail("final", "theme not violet-bloom")
        if glass_current() != "hyprglass": fail("final", "glass not hyprglass")
        if configerrors() != "": fail("final", "configerrors not empty")
        if waybar_visible() is not True: fail("final", "waybar not visible")
        if mako_dnd(): fail("final", "mako DND still on")
        if bj.get("text") != "": fail("final", "badge not empty")
        if final_opts != base_opts: fail("final", "options not restored to baseline")
        if opt("input:resolve_binds_by_sym") is not False: fail("final", "resolve_binds_by_sym not false")
        if "GAME ON" in mako_list_raw(): fail("final", "GAME ON toast still listed")
        if SNAP.exists() or token_exists(): fail("final", "game snapshot/token left behind")
        if not ({"scrolloverview", "hyprglass"} <= names): fail("final", "expected plugins missing")
        if "hyprliquid" in names: fail("final", "hyprliquid unexpectedly loaded")
        if results["final"]["test_windows"]: fail("final", "test windows left: " + str(results["final"]["test_windows"]))
        if str(final_ws) != original_ws: fail("final", "workspace not restored to " + original_ws)
        final_pids = pids()
        if not final_pids["waybar"] or not final_pids["mako"]: fail("final", "waybar/mako not running: " + str(final_pids))

        (EVID / "game-live.json").write_text(json.dumps(results, indent=2, ensure_ascii=False) + "\n")
        print("=== summary ===")
        for rec in results["phases"]:
            ok = all(v["ok"] for v in rec["checks"].values())
            print("%-12s %s" % (rec["phase"], "PASS" if ok else "FAIL"))
        print("final state=%s glass=%s plugins=%s configerrors_empty=%s ws=%s" % (
            read_state(), glass_current(), sorted(names), configerrors() == "", final_ws))
        if failures:
            print("FAILURES (%d):" % len(failures))
            for fmsg in failures: print("  - " + fmsg)
            return 1
        print("ALL CHECKS PASSED")
        return 0
    finally:
        try:
            if attempted_toggle and read_state() == "on":
                print("cleanup: restoring game-mode off")
                tm.sh([str(BIN), "game", "set", "off"], timeout=45)
                tm.wait_until(lambda: read_state() == "off", 5.0)
            close_game(p)
            if resolve_changed:
                print("cleanup: restoring resolve_binds_by_sym false")
                set_resolve(False)
            tm.focus_ws(original_ws)
            tm.wait_until(lambda: str(tm.active_ws_id()) == original_ws, 2.0)
        except Exception:
            traceback.print_exc()

if __name__ == "__main__":
    rc = 2
    try:
        rc = main()
    except Exception:
        traceback.print_exc()
    sys.exit(rc)
