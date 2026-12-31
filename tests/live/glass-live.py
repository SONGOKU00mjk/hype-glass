#!/usr/bin/env python3
"""Live glass-mode checks for Hypr Glass: off, hyprliquid, hyprglass + tiled targets."""
import importlib.util, json, os, re, signal, subprocess, sys, time, traceback
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
HOME = Path.home()
CONF = HOME / ".config" / "hypr"
BIN = HOME / ".local" / "bin" / "hypr-rice"
EVID = ROOT / "tests" / "evidence" / "phase6-live"
WTYPE = ROOT / "tests" / "nested" / "tools" / "wtype" / "build" / "wtype"
FOOT_SWATCH = ROOT / "tests" / "live" / "foot-swatch.sh"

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

def glass_current():
    m = re.search(r"^glass:\s*(.+)$", status_text(), re.M)
    return m.group(1) if m else ""

def glass_features():
    try:
        return json.loads(tm.sh(["hyprctl", "-j", "hyprglass", "status"]).stdout)
    except Exception:
        return {}

def glass_stats_line():
    out = tm.sh(["hyprctl", "hyprglass", "stats"], timeout=10).stdout
    for line in out.splitlines():
        p = line.split()
        if p and (p[0] == "DP-1" or p[0].startswith("WAYLAND")):
            return {"monitor": p[0], "frames": int(p[1]), "win_draws": int(p[2]), "layer_draws": int(p[8]), "raw": line.strip()}
    return None

def focus_title(title):
    tm.focus_ws("9")
    time.sleep(0.15)
    tm.dispatch('hl.dsp.focus({ window = "title:%s" })' % title)
    time.sleep(0.25)

def type_key_to_test(title, text):
    """Send a harmless character into our own test window to force a repaint."""
    focus_title(title)
    aw = tm.active_window()
    if aw.get("title") != title:
        return False
    tm.sh([str(WTYPE), text], timeout=5, check=False)
    time.sleep(0.25)
    return True

def close_custom(p, title):
    if tm.find_win(title) is not None:
        tm.dispatch('hl.dsp.window.close({ window = "title:%s" })' % title)
        tm.wait_until(lambda: tm.find_win(title) is None, 3.0)
    if p is not None and p.poll() is None:
        try:
            p.terminate(); p.wait(timeout=1.5)
        except Exception:
            try: p.kill()
            except Exception: pass

def launch_foot_app(app_id, title):
    p = subprocess.Popen(
        ["foot", "-c", str(CONF / "foot" / "foot.ini"), "-a", app_id, "-T", title,
         "-e", "bash", str(FOOT_SWATCH)],
        stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
        start_new_session=True,
    )
    if not tm.wait_until(lambda: tm.find_win(title) is not None, 6.0):
        raise RuntimeError("foot window did not appear: " + title)
    time.sleep(0.35)
    return p, tm.find_win(title)

def check_surfaces(rec, prefix, theme):
    """Launch/verify foot, waybar, mako, Foto in the current glass mode."""
    tm.focus_ws("9")
    time.sleep(0.2)
    assets = tm.theme_assets(theme)
    rec["values"]["expected"] = assets
    foot_p, foot_win = tm.launch_foot()
    try:
        sh_path = EVID / (prefix + ".png")
        r = tm.sh(["grim", str(sh_path)], timeout=10)
        chk(rec, "screenshot", r.returncode == 0 and sh_path.exists(), str(sh_path))
        if sh_path.exists():
            bar = tm.sample_counts(sh_path, (0, 0, 1920, 36))
            c = bar.get(tm.hex_rgb(assets["waybar_accent"]), 0)
            rec["values"]["waybar_accent_px"] = c
            chk(rec, "waybar_visible_and_themed", c > 0, assets["waybar_accent"])
            at = (foot_win.get("at") or [0, 0]) + [0, 0]
            sz = (foot_win.get("size") or [0, 0]) + [0, 0]
            fc = tm.sample_counts(sh_path, (at[0], at[1], sz[0], sz[1]))
            for k in ("regular1", "regular2", "regular3"):
                n = fc.get(tm.hex_rgb(assets["foot"][k]), 0)
                rec["values"]["foot_" + k + "_px"] = n
                chk(rec, "foot_visible_and_themed_" + k, n > 0, assets["foot"][k])

        tm.sh(["notify-send", "-a", "RiceTest", "-u", "normal", "-t", "4000",
               "Glass mode test", prefix + " solid mako"], timeout=5, check=False)
        chk(rec, "mako_layer", tm.wait_until(lambda: tm.layer_geometry("notifications") is not None, 2.5), "")
        time.sleep(0.35)
        mg = tm.layer_geometry("notifications")
        mshot = EVID / (prefix + "-mako.png")
        tm.sh(["grim", str(mshot)], timeout=10, check=False)
        if mshot.exists() and mg:
            mc = tm.sample_counts(mshot, mg)
            for k, name in (("bg", "mako_bg"), ("text", "mako_text"), ("border", "mako_border")):
                n = mc.get(tm.hex_rgb(assets["mako"][k]), 0)
                rec["values"][name + "_px"] = n
                chk(rec, name + "_visible", n > 0, assets["mako"][k])
        else:
            chk(rec, "mako_screenshot", False, "mako layer/screenshot missing")
        tm.sh(["makoctl", "dismiss", "-a"], timeout=5, check=False)
        tm.wait_until(lambda: tm.layer_geometry("notifications") is None, 2.0)

        foto_p, fgeom = tm.launch_foto()
        if fgeom is None:
            chk(rec, "foto_layer", False, "foto layer missing")
            try: foto_p.terminate(); foto_p.wait(timeout=1.5)
            except Exception:
                try: foto_p.kill()
                except Exception: pass
        else:
            chk(rec, "foto_layer", True, str(fgeom))
            time.sleep(0.2)
            fshot = EVID / (prefix + "-foto.png")
            tm.sh(["grim", str(fshot)], timeout=10, check=False)
            if fshot.exists():
                fc = tm.sample_counts(fshot, fgeom)
                fct = tm.sample_counts(fshot, fgeom, tol=3)
                for k in ("bg", "fg", "sel", "border"):
                    col = assets["foto"].get(k)
                    if k == "bg" and col:
                        rgb = tm.hex_rgb(col)
                        n = fct.get((rgb[0] // 4, rgb[1] // 4, rgb[2] // 4), 0)
                    else:
                        n = fc.get(tm.hex_rgb(col), 0) if col else 0
                    rec["values"]["foto_" + k + "_px"] = n
                    chk(rec, "foto_" + k + "_visible", n > 0, col)
            chk(rec, "foto_closed", tm.close_foto(foto_p), "closed via Escape")
    finally:
        tm.close_foot(foot_p)

def check_mako_not_glassed(rec):
    state = (CONF / "rice" / "current" / "state.lua").read_text()
    mako = (CONF / "rice" / "current" / "mako-theme.conf").read_text()
    m = re.search(r"^background-color=(#[0-9a-fA-F]{6})\s*$", mako, re.M)
    chk(rec, "mako_solid_theme_no_alpha", bool(m), m.group(1) if m else "missing")
    chk(rec, "mako_absent_from_hyprglass_layer_rules", 'hg.layer("mako"' not in state, "")
    chk(rec, "mako_absent_from_hyprliquid_layer_rules", 'mako' not in "\n".join(l for l in state.splitlines() if "hyprliquid" in l), "")

def main():
    if not os.environ.get("HYPRLAND_INSTANCE_SIGNATURE"):
        print("HYPRLAND_INSTANCE_SIGNATURE is not set", file=sys.stderr)
        return 2
    original_ws_path = EVID / "original-workspace.txt"
    original_ws = original_ws_path.read_text().strip() if original_ws_path.exists() else "2"
    results = {"phases": [], "values": {}, "final": {}}

    # Make sure no disposable test windows remain from the previous run.
    for title in ("RiceTestFoot", "RiceOpaque"):
        if tm.find_win(title) is not None:
            tm.dispatch('hl.dsp.window.close({ window = "title:%s" })' % title)
    tm.wait_until(lambda: tm.find_win("RiceTestFoot") is None and tm.find_win("RiceOpaque") is None, 3.0)
    pids0 = {"waybar": tm.pgrep_x("waybar"), "mako": tm.pgrep_x("mako")}
    results["values"]["initial_pids"] = pids0
    print("initial pids", pids0, "original_ws", original_ws, "state", glass_current())

    def phase(name):
        rec = {"phase": name, "checks": {}, "values": {}}
        results["phases"].append(rec)
        print("=== " + name + " ===")
        return rec

    def assert_mode(rec, mode, expect_plugins, forbid_plugins):
        st = status_text()
        rec["values"]["status"] = st.strip().splitlines()
        chk(rec, "status_glass_" + mode, ("glass: " + mode) in st, st.split("glass:")[-1].splitlines()[0].strip() if "glass:" in st else st)
        names = plugin_names()
        rec["values"]["plugins"] = sorted(names)
        chk(rec, "plugins_expected", set(expect_plugins) <= names, sorted(names))
        chk(rec, "plugins_forbidden", not (set(forbid_plugins) & names), sorted(names))
        ce = tm.hctl("configerrors").stdout.strip()
        chk(rec, "configerrors_empty", ce == "", ce[:200])
        pids = {"waybar": tm.pgrep_x("waybar"), "mako": tm.pgrep_x("mako")}
        rec["values"]["pids"] = pids
        chk(rec, "waybar_pid_stable", pids["waybar"] == pids0["waybar"], pids["waybar"])
        chk(rec, "mako_pid_stable", pids["mako"] == pids0["mako"], pids["mako"])

    # ---- Phase: glass off ----
    rec = phase("glass-off")
    r = tm.sh([str(BIN), "glass", "set", "off"], timeout=40)
    time.sleep(0.6)
    chk(rec, "glass_set_exit", r.returncode == 0, r.stderr.strip()[:200])
    assert_mode(rec, "off", ["scrolloverview"], ["hyprglass", "hyprliquid"])
    check_surfaces(rec, "glass-off", "violet-bloom")
    check_mako_not_glassed(rec)

    # Theme switch under glass-off must stay glass-off and keep all surfaces live.
    t_r = tm.sh([str(BIN), "theme", "set", "tokyo-night"], timeout=40)
    time.sleep(0.55)
    chk(rec, "theme_switch_under_off_exit", t_r.returncode == 0, t_r.stderr.strip()[:200])
    tm.focus_ws("9"); time.sleep(0.2)
    chk(rec, "glass_stays_off_after_theme_switch", glass_current() == "off", glass_current())
    chk(rec, "no_glass_plugin_after_theme_switch", not ({"hyprglass", "hyprliquid"} & plugin_names()), sorted(plugin_names()))
    ce = tm.hctl("configerrors").stdout.strip()
    chk(rec, "configerrors_empty_after_theme_switch", ce == "", ce[:200])
    shot = EVID / "glass-off-tokyo.png"
    tm.sh(["grim", str(shot)], timeout=10, check=False)
    if shot.exists():
        ta = tm.theme_assets("tokyo-night")["waybar_accent"]
        bc = tm.sample_counts(shot, (0, 0, 1920, 36))
        n = bc.get(tm.hex_rgb(ta), 0)
        rec["values"]["tokyo_bar_accent_px"] = n
        chk(rec, "waybar_updates_under_glass_off", n > 0, ta)
    t_r = tm.sh([str(BIN), "theme", "set", "violet-bloom"], timeout=40)
    time.sleep(0.55)
    tm.focus_ws("9"); time.sleep(0.2)
    chk(rec, "theme_restore_under_off_exit", t_r.returncode == 0, t_r.stderr.strip()[:200])
    chk(rec, "glass_stays_off_after_theme_restore", glass_current() == "off", glass_current())

    # ---- Phase: hyprliquid ----
    rec = phase("hyprliquid")
    r = tm.sh([str(BIN), "glass", "set", "hyprliquid"], timeout=40)
    time.sleep(0.7)
    chk(rec, "glass_set_exit", r.returncode == 0, r.stderr.strip()[:200])
    assert_mode(rec, "hyprliquid", ["scrolloverview", "hyprliquid"], ["hyprglass"])
    check_surfaces(rec, "glass-hyprliquid", "violet-bloom")
    check_mako_not_glassed(rec)

    # ---- Phase: hyprglass restore + tiled target checks ----
    rec = phase("hyprglass")
    r = tm.sh([str(BIN), "glass", "set", "hyprglass"], timeout=40)
    time.sleep(0.7)
    chk(rec, "glass_set_exit", r.returncode == 0, r.stderr.strip()[:200])
    assert_mode(rec, "hyprglass", ["scrolloverview", "hyprglass"], ["hyprliquid"])
    feats = glass_features()
    rec["values"]["hyprglass_status"] = feats
    chk(rec, "hyprglass_version_matches", feats.get("versionCheck") == "match", feats.get("versionCheck"))

    # Tiled non-foot must stay opaque (zero glass window draws).
    tm.focus_ws("9"); time.sleep(0.2)
    p_op, w_op = launch_foot_app("RiceOpaque", "RiceOpaque")
    rec["values"]["opaque_client"] = {"class": w_op.get("class"), "title": w_op.get("title"), "at": w_op.get("at"), "size": w_op.get("size")}
    try:
        chk(rec, "opaque_app_class", w_op.get("class") == "RiceOpaque", w_op.get("class"))
        chk(rec, "opaque_app_tiled", not w_op.get("floating", False), w_op.get("floating"))
        focus_title("RiceOpaque")
        tm.sh(["hyprctl", "hyprglass", "stats", "reset"], timeout=10, check=False)
        typed = type_key_to_test("RiceOpaque", "x")
        time.sleep(0.9)
        st = glass_stats_line()
        rec["values"]["opaque_stats"] = st
        chk(rec, "opaque_repaint_frames", bool(st and st["frames"] > 0), st["frames"] if st else "no line")
        chk(rec, "opaque_zero_win_draws", bool(st and st["win_draws"] == 0), st["win_draws"] if st else "no line")
        f = glass_features()
        winfeat = f.get("features", {}).get("windows", {})
        rec["values"]["opaque_windows_feature"] = winfeat
        # windows.active is a global feature flag: it stays true while any tagged
        # window exists (the user's workspace-1 foot is class foot). The decisive
        # per-window check is opaque_zero_win_draws above. enabled=false confirms
        # window glass is a tag whitelist, not enabled by default.
        chk(rec, "opaque_windows_whitelist_mode", winfeat.get("enabled") is False, winfeat)
        shot = EVID / "glass-tiled-opaque.png"
        tm.sh(["grim", str(shot)], timeout=10, check=False)
    finally:
        close_custom(p_op, "RiceOpaque")

    # Tiled foot (class foot) gets glass and must show window glass draws.
    p_gl, w_gl = launch_foot_app("foot", "RiceTestFoot")
    rec["values"]["glass_client"] = {"class": w_gl.get("class"), "title": w_gl.get("title")}
    try:
        chk(rec, "glass_app_class", w_gl.get("class") == "foot", w_gl.get("class"))
        focus_title("RiceTestFoot")
        tm.sh(["hyprctl", "hyprglass", "stats", "reset"], timeout=10, check=False)
        type_key_to_test("RiceTestFoot", "y")
        time.sleep(1.0)
        st = glass_stats_line()
        rec["values"]["glass_stats"] = st
        chk(rec, "glass_repaint_frames", bool(st and st["frames"] > 0), st["frames"] if st else "no line")
        chk(rec, "glass_foot_win_draws_positive", bool(st and st["win_draws"] > 0), st["win_draws"] if st else "no line")
        f = glass_features()
        winfeat = f.get("features", {}).get("windows", {})
        rec["values"]["glass_windows_feature"] = winfeat
        chk(rec, "glass_windows_feature_active", winfeat.get("active") is True, winfeat)
        check_mako_not_glassed(rec)
        shot = EVID / "glass-tiled-foot.png"
        tm.sh(["grim", str(shot)], timeout=10, check=False)
    finally:
        close_custom(p_gl, "RiceTestFoot")

    # ---- Final state and workspace restore ----
    st = status_text()
    ce = tm.hctl("configerrors").stdout.strip()
    names = plugin_names()
    results["final"] = {
        "status": st,
        "configerrors": ce,
        "plugins": sorted(names),
        "glass": glass_current(),
        "theme": next((l for l in st.splitlines() if l.startswith("theme:")), ""),
        "wallpaper": next((l for l in st.splitlines() if l.startswith("wallpaper:")), ""),
        "test_windows": [c.get("title") for c in tm.clients() if c.get("title") in ("RiceTestFoot", "RiceOpaque")],
    }
    if glass_current() != "hyprglass": fail("final", "glass not restored to hyprglass")
    if "(violet-bloom)" not in st: fail("final", "theme not violet-bloom")
    if ce != "": fail("final", "configerrors not empty")
    if "hyprglass" not in names or "hyprliquid" in names or "scrolloverview" not in names:
        fail("final", "final plugin set wrong: " + str(sorted(names)))
    if results["final"]["test_windows"]:
        fail("final", "test windows left: " + str(results["final"]["test_windows"]))
    tm.focus_ws(original_ws); time.sleep(0.35)
    results["final"]["active_ws"] = tm.active_ws_id()
    if str(results["final"]["active_ws"]) != str(original_ws):
        fail("final", "workspace not restored to " + str(original_ws))

    (EVID / "glass-live.json").write_text(json.dumps(results, indent=2) + "\n")
    print("=== summary ===")
    for rec in results["phases"]:
        ok = all(v["ok"] for v in rec["checks"].values())
        print("%-12s %s" % (rec["phase"], "PASS" if ok else "FAIL"))
    print("final glass=%s theme_ok=%s plugins=%s configerrors_empty=%s ws=%s" % (
        glass_current(), "(violet-bloom)" in st, sorted(names), ce == "", results["final"]["active_ws"]))
    if failures:
        print("FAILURES (%d):" % len(failures))
        for f in failures: print("  - " + f)
        return 1
    print("ALL CHECKS PASSED")
    return 0

if __name__ == "__main__":
    rc = 2
    try:
        rc = main()
    except Exception:
        traceback.print_exc()
        rc = 1
    finally:
        # Best-effort restore of the default glass engine and workspace if something failed.
        try:
            if os.environ.get("HYPRLAND_INSTANCE_SIGNATURE"):
                if glass_current() != "hyprglass":
                    tm.sh([str(BIN), "glass", "set", "hyprglass"], timeout=40, check=False)
                    time.sleep(0.6)
                for title in ("RiceTestFoot", "RiceOpaque"):
                    if tm.find_win(title) is not None:
                        tm.dispatch('hl.dsp.window.close({ window = "title:%s" })' % title)
                orig = EVID / "original-workspace.txt"
                if orig.exists():
                    tm.focus_ws(orig.read_text().strip())
        except Exception:
            traceback.print_exc()
    raise SystemExit(rc)
