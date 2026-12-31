#!/usr/bin/env python3
"""Live seven-theme surface matrix for the Hypr Glass rice.

Drives only the deployed state engine and disposable test surfaces (foot window
titled RiceTestFoot, mako test notification, real Foto layer), captures evidence
under tests/evidence/phase6-live, and returns the desktop to Violet Bloom and
the pre-test workspace. Requires the live Hyprland session environment.
"""
import json, os, re, signal, subprocess, sys, time
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
HOME = Path.home()
CONF = HOME / ".config" / "hypr"
BIN = HOME / ".local" / "bin" / "hypr-rice"
EVID = ROOT / "tests" / "evidence" / "phase6-live"
WTYPE = ROOT / "tests" / "nested" / "tools" / "wtype" / "build" / "wtype"
FOOT_SWATCH = ROOT / "tests" / "live" / "foot-swatch.sh"

EVID.mkdir(parents=True, exist_ok=True)

def sh(args, timeout=15, check=False):
    try:
        r = subprocess.run(args, text=True, capture_output=True, timeout=timeout)
    except subprocess.TimeoutExpired as e:
        raise RuntimeError("timeout: " + " ".join(map(str, args))) from e
    if check and r.returncode != 0:
        raise RuntimeError("command failed: " + " ".join(map(str, args)) + "\n" + r.stderr)
    return r

def hctl(*args):
    return sh(["hyprctl", *args], check=False)

def hjson(*args):
    r = hctl(*args, "-j")
    try:
        return json.loads(r.stdout)
    except Exception:
        return {}

def clients():
    d = hjson("clients")
    return d if isinstance(d, list) else []

def active_window():
    d = hjson("activewindow")
    return d if isinstance(d, dict) else {}

def active_ws_id():
    d = hjson("activeworkspace")
    return d.get("id") if isinstance(d, dict) else None

def wait_until(pred, timeout=5.0, interval=0.12):
    end = time.time() + timeout
    while time.time() < end:
        if pred():
            return True
        time.sleep(interval)
    return bool(pred())

def dispatch(lua):
    return hctl("dispatch", lua)

def focus_ws(ws):
    dispatch('hl.dsp.focus({ workspace = "%s" })' % ws)

def find_win(title):
    for c in clients():
        if c.get("title") == title:
            return c
    return None

def layers_text():
    return hctl("layers").stdout

def layer_geometry(ns):
    for line in layers_text().splitlines():
        if ("namespace: " + ns) in line:
            m = re.search(r"xywh:\s+(-?\d+)\s+(-?\d+)\s+(\d+)\s+(\d+)", line)
            if m:
                return tuple(int(x) for x in m.groups())
    return None

def hex_rgb(s):
    s = s.strip().lstrip("#")
    return tuple(int(s[i:i+2], 16) for i in (0, 2, 4))

def sample_counts(path, region, tol=0):
    im = Image.open(path).convert("RGB")
    x, y, w, h = [int(v) for v in region]
    crop = im.crop((x, y, x + w, y + h))
    cols = crop.getcolors(maxcolors=crop.width * crop.height + 1)
    out = {}
    if tol == 0:
        for count, color in cols or []:
            out[color] = count
        return out
    for count, color in cols or []:
        out[color] = out.get(color, 0) + count
    merged = {}
    for color, count in out.items():
        r, g, b = color
        key = (r // (tol + 1), g // (tol + 1), b // (tol + 1))
        merged[key] = merged.get(key, 0) + count
    return merged

def parse_mako(text):
    section = None
    bg = tc = border = normal_border = None
    for raw in text.splitlines():
        line = raw.strip()
        if line.startswith("[") and line.endswith("]"):
            section = line[1:-1]
            continue
        if line.startswith("background-color=") and section is None:
            bg = line.split("=", 1)[1]
        elif line.startswith("text-color=") and section is None:
            tc = line.split("=", 1)[1]
        elif line.startswith("border-color=") and section is None:
            border = line.split("=", 1)[1]
        elif section == "urgency=normal" and line.startswith("border-color="):
            normal_border = line.split("=", 1)[1]
    return {"bg": bg, "text": tc, "border": normal_border or border}

def parse_foto(text):
    out = {}
    for key in ("bg", "fg", "sel", "accent", "border"):
        m = re.search(r"@define-color\s+" + key + r"\s+(#[0-9a-fA-F]{6});", text)
        out[key] = m.group(1) if m else None
    return out

def parse_foot(text):
    out = {}
    for i in (1, 2, 3):
        m = re.search(r"^regular" + str(i) + r"=([0-9a-fA-F]{6})\s*$", text, re.M)
        out["regular" + str(i)] = "#" + m.group(1) if m else None
    return out

def parse_state_colors(text):
    out = {}
    for key in ("active_border", "inactive_border"):
        m = re.search(key + r'\s*=\s*"rgb\(([0-9a-fA-F]{6})\)"', text)
        out[key] = "#" + m.group(1) if m else None
    return out

def pgrep_x(name):
    r = sh(["pgrep", "-x", name], check=False)
    return sorted(int(x) for x in r.stdout.split() if x.strip().isdigit())

def launch_foot():
    p = subprocess.Popen(
        ["foot", "-c", str(CONF / "foot" / "foot.ini"), "-T", "RiceTestFoot",
         "-e", "bash", str(FOOT_SWATCH)],
        stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
        start_new_session=True,
    )
    if not wait_until(lambda: find_win("RiceTestFoot") is not None, 6.0):
        raise RuntimeError("test foot window did not appear")
    time.sleep(0.35)
    win = find_win("RiceTestFoot")
    if win is None:
        raise RuntimeError("test foot window disappeared")
    return p, win

def close_foot(p):
    if find_win("RiceTestFoot") is not None:
        dispatch('hl.dsp.window.close({ window = "title:RiceTestFoot" })')
        wait_until(lambda: find_win("RiceTestFoot") is None, 3.0)
    if p is not None and p.poll() is None:
        try:
            p.terminate()
            p.wait(timeout=1.5)
        except Exception:
            try:
                p.kill()
            except Exception:
                pass

def launch_foto():
    p = subprocess.Popen(
        ["foto", "--config", str(CONF / "foto" / "config.toml")],
        stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
        start_new_session=True,
    )
    if not wait_until(lambda: layer_geometry("foto") is not None, 5.0):
        return p, None
    time.sleep(0.35)
    return p, layer_geometry("foto")

def close_foto(p):
    if layer_geometry("foto") is None:
        return True
    sh([str(WTYPE), "-P", "Escape", "-p", "Escape"], timeout=5, check=False)
    if wait_until(lambda: p.poll() is not None, 3.0) and layer_geometry("foto") is None:
        return True
    sh([str(WTYPE), "-P", "Escape", "-p", "Escape"], timeout=5, check=False)
    if wait_until(lambda: p.poll() is not None, 1.5) and layer_geometry("foto") is None:
        return True
    try:
        p.terminate(); p.wait(timeout=1.5)
    except Exception:
        try:
            p.kill()
        except Exception:
            pass
    return False

def get_gradient(name):
    out = hctl("getoption", name).stdout
    m = re.search(r"gradient data:\s*ff([0-9a-fA-F]{6})", out)
    return ("#" + m.group(1)) if m else None

def theme_assets(theme_id):
    cur = CONF / "rice" / "current"
    wb = (cur / "waybar.css").read_text()
    m = re.search(r"@define-color\s+accent\s+(#[0-9a-fA-F]{6});", wb)
    waybar_accent = m.group(1) if m else None
    foot = parse_foot((cur / "foot.ini").read_text())
    mako = parse_mako((cur / "mako-theme.conf").read_text())
    foto = parse_foto((cur / "foto.rasi").read_text())
    state = parse_state_colors((cur / "state.lua").read_text())
    return {"waybar_accent": waybar_accent, "foot": foot, "mako": mako, "foto": foto, "state": state}

def main():
    if not os.environ.get("HYPRLAND_INSTANCE_SIGNATURE"):
        print("HYPRLAND_INSTANCE_SIGNATURE is not set", file=sys.stderr)
        return 2
    if not WTYPE.exists():
        print("wtype binary missing: " + str(WTYPE), file=sys.stderr)
        return 2
    original_ws_path = EVID / "original-workspace.txt"
    original_ws = original_ws_path.read_text().strip() if original_ws_path.exists() else "2"

    index = []
    for line in (CONF / "rice" / "themes" / "index.tsv").read_text().splitlines():
        if line.strip():
            fields = line.split("\t")
            if len(fields) >= 4:
                index.append({"id": fields[0], "name": fields[1], "wallpaper": fields[3]})

    results = {"themes": [], "final": {}}
    failures = []
    def fail(where, msg):
        failures.append(where + ": " + msg)
        print("FAIL " + where + ": " + msg)

    # Clean only our disposable test window and isolate workspace 9.
    if find_win("RiceTestFoot") is not None:
        dispatch('hl.dsp.window.close({ window = "title:RiceTestFoot" })')
        wait_until(lambda: find_win("RiceTestFoot") is None, 3.0)
    focus_ws("9")
    time.sleep(0.25)

    waybar_pids0 = pgrep_x("waybar")
    mako_pids0 = pgrep_x("mako")
    wally_pids0 = pgrep_x("wally")
    print("initial pids waybar=%s mako=%s wally=%s original_ws=%s" % (waybar_pids0, mako_pids0, wally_pids0, original_ws))
    if not waybar_pids0: fail("baseline", "waybar not running")
    if not mako_pids0: fail("baseline", "mako not running")

    prev_foot, prev_win = launch_foot()
    print("pre-loop survivor foot pid=%s" % prev_foot.pid)

    for t in index:
        tid = t["id"]
        rec = {"theme": tid, "name": t["name"], "checks": {}, "values": {}}
        def chk(name, cond, detail=""):
            rec["checks"][name] = {"ok": bool(cond), "detail": str(detail)}
            if not cond:
                fail(tid, name + " (" + str(detail) + ")")
        print("=== theme " + tid + " ===")
        # Switch theme while the previous foot window remains open.
        r = sh([str(BIN), "theme", "set", tid], timeout=35)
        chk("theme_set_exit", r.returncode == 0, r.stderr.strip()[:200])
        time.sleep(0.55)
        survived = (prev_foot is not None and find_win("RiceTestFoot") is not None and prev_foot.poll() is None)
        chk("foot_survived_theme_switch", survived, "window and process still present")
        close_foot(prev_foot)
        prev_foot = None

        focus_ws("9")
        time.sleep(0.2)
        foot_p, foot_win = launch_foot()
        rec["values"]["foot_geometry"] = {"at": foot_win.get("at"), "size": foot_win.get("size")}

        # status / state / configerrors
        st = sh([str(BIN), "status"], timeout=10)
        rec["values"]["status_theme_line"] = next((l for l in st.stdout.splitlines() if l.startswith("theme:")), "")
        rec["values"]["status_current_line"] = next((l for l in st.stdout.splitlines() if l.startswith("current:")), "")
        chk("status_theme", ("(" + tid + ")") in st.stdout, rec["values"]["status_theme_line"])
        chk("status_current_in_sync", "(in sync)" in st.stdout, rec["values"]["status_current_line"])
        ce = hctl("configerrors").stdout.strip()
        chk("configerrors_empty", ce == "", ce[:200])

        # live view state
        rec["values"]["waybar_pids"] = pgrep_x("waybar")
        rec["values"]["mako_pids"] = pgrep_x("mako")
        rec["values"]["wally_pids"] = pgrep_x("wally")
        chk("waybar_pid_stable", rec["values"]["waybar_pids"] == waybar_pids0, rec["values"]["waybar_pids"])
        chk("mako_pid_stable", rec["values"]["mako_pids"] == mako_pids0, rec["values"]["mako_pids"])

        assets = theme_assets(tid)
        rec["values"]["expected"] = assets

        wa = assets["waybar_accent"]
        active = assets["state"]["active_border"]
        inactive = assets["state"]["inactive_border"]
        rec["values"]["live_active_border"] = get_gradient("general:col.active_border")
        rec["values"]["live_inactive_border"] = get_gradient("general:col.inactive_border")
        chk("active_border_matches", str(rec["values"]["live_active_border"]).lower() == str(active).lower(), active)
        chk("inactive_border_matches", str(rec["values"]["live_inactive_border"]).lower() == str(inactive).lower(), inactive)

        # wallpaper via wally and expected theme asset
        expected_wp = HOME / "Pictures" / "Wallpapers" / t["wallpaper"]
        wq = sh(["wally", "query"], check=False, timeout=10).stdout.strip()
        rec["values"]["wally_query"] = wq
        chk("wallpaper_file_exists", expected_wp.is_file(), str(expected_wp))
        chk("wallpaper_applied", str(expected_wp) in wq, wq)

        # notification + combined themed screenshot (waybar + foot + mako)
        sh(["notify-send", "-a", "RiceTest", "-u", "normal", "-t", "4000",
            "Theme test", tid + " live surface check"], timeout=5, check=False)
        chk("mako_layer", wait_until(lambda: layer_geometry("notifications") is not None, 2.5), "")
        time.sleep(0.35)
        mako_geom = layer_geometry("notifications")
        rec["values"]["mako_geometry"] = mako_geom
        shot = EVID / ("theme-" + tid + ".png")
        gr = sh(["grim", str(shot)], timeout=10)
        chk("screenshot", gr.returncode == 0, str(shot))

        if shot.exists():
            bar_counts = sample_counts(shot, (0, 0, 1920, 36))
            c_wa = bar_counts.get(hex_rgb(wa), 0) if wa else 0
            rec["values"]["waybar_accent_px"] = c_wa
            chk("waybar_accent_visible", c_wa > 0, wa)
            fg = (foot_win.get("at") or [0, 0]) + [0, 0]
            fs = (foot_win.get("size") or [0, 0]) + [0, 0]
            foot_counts = sample_counts(shot, (fg[0], fg[1], fs[0], fs[1]))
            for k in ("regular1", "regular2", "regular3"):
                c = foot_counts.get(hex_rgb(assets["foot"][k]), 0)
                rec["values"]["foot_" + k + "_px"] = c
                chk("foot_" + k + "_visible", c > 0, assets["foot"][k])
            if mako_geom:
                mk = sample_counts(shot, mako_geom)
                for k, sk in (("bg", "mako_bg"), ("text", "mako_text"), ("border", "mako_border")):
                    c = mk.get(hex_rgb(assets["mako"][k]), 0)
                    rec["values"][sk + "_px"] = c
                    chk(sk + "_visible", c > 0, assets["mako"][k])
            else:
                chk("mako_geometry_found", False, "notifications layer missing from screenshot")

        sh(["makoctl", "dismiss", "-a"], timeout=5, check=False)
        wait_until(lambda: layer_geometry("notifications") is None, 2.0)

        # Real Foto UI under the current theme
        foto_p, foto_geom = launch_foto()
        if foto_geom is None:
            chk("foto_layer", False, "foto layer did not appear")
            try:
                foto_p.terminate(); foto_p.wait(timeout=1.5)
            except Exception:
                try:
                    foto_p.kill()
                except Exception:
                    pass
        else:
            chk("foto_layer", True, str(foto_geom))
            time.sleep(0.2)
            fshot = EVID / ("theme-" + tid + "-foto.png")
            sh(["grim", str(fshot)], timeout=10, check=False)
            if fshot.exists():
                fc = sample_counts(fshot, foto_geom)
                fcb = sample_counts(fshot, foto_geom, tol=3)
                for k in ("bg", "fg", "sel", "border"):
                    col = assets["foto"].get(k)
                    if k == "bg" and col:
                        rgb = hex_rgb(col)
                        key = (rgb[0] // 4, rgb[1] // 4, rgb[2] // 4)
                        c = fcb.get(key, 0)
                    else:
                        c = fc.get(hex_rgb(col), 0) if col else 0
                    rec["values"]["foto_" + k + "_px"] = c
                    chk("foto_" + k + "_visible", c > 0, col)
            closed = close_foto(foto_p)
            chk("foto_closed_on_escape", closed, "layer gone and process exited")

        rec["values"]["foot_pid"] = foot_p.pid
        results["themes"].append(rec)
        print("  checks:", ", ".join(("ok" if v["ok"] else "FAIL:") + " " + k for k, v in rec["checks"].items()))
        prev_foot, prev_win = foot_p, foot_win
        # Keep prev_foot open for the next theme switch; do not close here.
        # (The loop closes it after verifying it survived the next switch.)

    # Restore default theme, verify the live foot survives one more switch, then clean up.
    r = sh([str(BIN), "theme", "set", "violet-bloom"], timeout=35)
    time.sleep(0.55)
    final_survived = (prev_foot is not None and find_win("RiceTestFoot") is not None and prev_foot.poll() is None)
    if not final_survived:
        fail("final", "foot did not survive restore theme switch")
    close_foot(prev_foot)
    sh(["makoctl", "dismiss", "-a"], timeout=5, check=False)

    st = sh([str(BIN), "status"], timeout=10).stdout
    wq = sh(["wally", "query"], check=False, timeout=10).stdout.strip()
    ce = hctl("configerrors").stdout.strip()
    final_assets = theme_assets("violet-bloom")
    results["final"] = {
        "status": st,
        "wally_query": wq,
        "configerrors": ce,
        "expected": final_assets,
        "active_border": get_gradient("general:col.active_border"),
        "active_ws": active_ws_id(),
        "foot_survived_restore_switch": final_survived,
        "foot_windows_left": [c.get("title") for c in clients() if c.get("title") == "RiceTestFoot"],
        "foto_left": pgrep_x("foto"),
    }
    if "(violet-bloom)" not in st: fail("final", "status is not violet-bloom")
    if "(in sync)" not in st: fail("final", "current not in sync")
    if ce != "": fail("final", "configerrors not empty")
    if "/Pictures/Wallpapers/91.png" not in wq: fail("final", "wallpaper not restored to 91.png")
    if results["final"]["foot_windows_left"]: fail("final", "test foot window left open")
    if results["final"]["foto_left"]: fail("final", "foto process left running")

    # Return to the user's pre-test workspace.
    focus_ws(original_ws)
    time.sleep(0.35)
    results["final"]["active_ws"] = active_ws_id()
    if str(results["final"]["active_ws"]) != str(original_ws):
        fail("final", "did not restore workspace " + str(original_ws) + " (now " + str(results["final"]["active_ws"]) + ")")
    if prev_foot is not None:
        close_foot(prev_foot)

    (EVID / "theme-matrix.json").write_text(json.dumps(results, indent=2) + "\n")
    print("=== summary ===")
    for rec in results["themes"]:
        ok = all(v["ok"] for v in rec["checks"].values())
        print("%-12s %s" % (rec["theme"], "PASS" if ok else "FAIL"))
    print("final status: theme ok=%s current ok=%s configerrors ok=%s wallpaper ok=%s ws=%s" % (
        "(violet-bloom)" in st, "(in sync)" in st, ce == "",
        "/Pictures/Wallpapers/91.png" in wq, results["final"]["active_ws"]))
    if failures:
        print("FAILURES (%d):" % len(failures))
        for f in failures:
            print("  - " + f)
        return 1
    print("ALL CHECKS PASSED")
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
