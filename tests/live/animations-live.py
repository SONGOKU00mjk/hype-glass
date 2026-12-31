#!/usr/bin/env python3
"""Live Phase 7 animation-preset verification in the real Hyprland session."""
import json, re, subprocess, sys, time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
EVID = ROOT / "tests/evidence/phase7-live"
EVID.mkdir(parents=True, exist_ok=True)
BIN = Path.home() / ".local/bin/hypr-rice"
CONFIG = Path.home() / ".config/hypr"

def run(cmd, timeout=60):
    return subprocess.run(cmd, capture_output=True, text=True, timeout=timeout)

def hypr(*args, timeout=30):
    return run(["hyprctl", *args], timeout=timeout)

def check(rec, name, ok, detail=None):
    rec["checks"][name] = {"ok": bool(ok), "detail": detail}

def parse_animations(text):
    out = {}
    for block in re.split(r"\n\s*\n", text):
        m = re.search(r"name:\s*(\S+)", block)
        if not m:
            continue
        fields = {}
        for key in ("bezier", "enabled", "speed", "style"):
            mm = re.search(rf"^\s*{key}:\s*(.*)$", block, re.M)
            fields[key] = mm.group(1).strip() if mm else None
        out[m.group(1)] = fields
    return out

def expected_leaves(preset):
    text = (CONFIG / "rice/animations" / f"{preset}.lua").read_text()
    exp = {}
    for line in text.splitlines():
        if "hl.animation(" not in line:
            continue
        leaf = re.search(r'leaf\s*=\s*"([^"]+)"', line)
        if not leaf:
            continue
        fields = {}
        for key, val in re.findall(r'(\w+)\s*=\s*("[^"]*"|[0-9.]+|true|false)', line):
            fields[key] = val.strip('"')
        exp[leaf.group(1)] = {
            "enabled": "1" if fields.get("enabled") == "true" else "0",
            "speed": f"{float(fields.get('speed', '0')):.2f}",
            "bezier": ("spring:" + fields["spring"]) if "spring" in fields else fields.get("bezier", ""),
            "style": fields.get("style", ""),
        }
    return exp

def main():
    rec = {"checks": {}, "phases": {}}
    rec["original_animation"] = run([str(BIN), "animation", "current"]).stdout.strip() or "fluid"
    ws_out = hypr("activeworkspace", "-j").stdout
    rec["original_workspace"] = json.loads(ws_out)["id"] if ws_out.strip() else None
    orig_anim = rec["original_animation"]
    order = [p for p in ["minimal", "fluid", "showoff"] if p != orig_anim] + [orig_anim]
    for preset in order:
        r = run([str(BIN), "animation", "set", preset], timeout=120)
        check(rec, f"{preset}:set_exit", r.returncode == 0, r.stderr.strip())
        status = run([str(BIN), "status"]).stdout
        check(rec, f"{preset}:state_is_{preset}", f"animation: {preset}" in status)
        check(rec, f"{preset}:current_in_sync", "(in sync)" in status)
        ce = hypr("configerrors")
        check(rec, f"{preset}:configerrors_empty", not ce.stdout.strip(), ce.stdout.strip())
        anim_txt = hypr("animations").stdout
        (EVID / f"animations-live-{preset}.txt").write_text(anim_txt)
        parsed = parse_animations(anim_txt)
        exp = expected_leaves(preset)
        mismatches = []
        for leaf, want in exp.items():
            got = parsed.get(leaf)
            if not got:
                mismatches.append(f"{leaf}: missing")
                continue
            for key, want_val in want.items():
                if got.get(key) != want_val:
                    mismatches.append(f"{leaf}.{key}: want {want_val!r} got {got.get(key)!r}")
        check(rec, f"{preset}:animation_leaves_match", not mismatches, "; ".join(mismatches))
        rec["phases"][preset] = {"expected": exp, "live": {leaf: parsed.get(leaf) for leaf in exp}}
        print(f"{preset}: set_exit={r.returncode} leaves={'ok' if not mismatches else 'FAIL'} mismatches={mismatches}")
    if rec["original_workspace"] is not None:
        hypr("dispatch", f'hl.dsp.focus({{ workspace = "{rec["original_workspace"]}" }})')
        time.sleep(0.4)
        after = json.loads(hypr("activeworkspace", "-j").stdout)["id"]
        check(rec, "workspace_restored", after == rec["original_workspace"], f"{rec['original_workspace']} -> {after}")
    check(rec, "final_animation_restored", run([str(BIN), "animation", "current"]).stdout.strip() == orig_anim)
    final_status = run([str(BIN), "status"]).stdout
    (EVID / "animation-live-final-status.txt").write_text(final_status)
    (EVID / "animations-live.json").write_text(json.dumps(rec, indent=2))
    failed = {k: v for k, v in rec["checks"].items() if not v["ok"]}
    print("FAILURES:", json.dumps(failed, indent=2) if failed else "none")
    print("ALL CHECKS PASSED" if not failed else "SOME CHECKS FAILED")
    return 1 if failed else 0

if __name__ == "__main__":
    sys.exit(main())
