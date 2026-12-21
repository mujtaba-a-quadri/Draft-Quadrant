#!/usr/bin/env python3
"""Run bot-sim matches on desktop and in a web export and compare the state
hashes tick by tick (plan step A2: is the fight the same on both?).

    godot --headless --path . --export-release Web build/web/index.html
    python tools/web_hash_check.py 1 2 3 4        # seeds, --botsim3 mode
    python tools/web_hash_check.py --mode botsim3v2 --jobs 4 1 2 3

Each match prints `HASHLOG f=<tick> <hash>` lines (--hashlog); desktop reads
them from a headless Godot, the web build from headless Chrome's console. The
report says, per seed, `same` or the first tick whose hash differs.
"""
import argparse, functools, http.server, os, re, shutil, subprocess, sys, tempfile, threading, time
from concurrent.futures import ThreadPoolExecutor

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GODOT = shutil.which("godot") or r"C:\Users\Arthur\Applications\Godot_v4.7.2-stable_win64_console.exe"
CHROME = next((p for p in (r"C:\Program Files\Google\Chrome\Application\chrome.exe",
                           r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe") if os.path.exists(p)), "chrome")
LINE = re.compile(r"HASHLOG (end )?f=(\d+) ([0-9a-f]{16})")
RESULT = re.compile(r"BOTSIM result [^\"]*")
DUMP = re.compile(r"HASHDUMP (\d+ \S+ \S+) ([0-9a-f]{16}) ?(.*)$")


def parse(text):
    out, result = [], None
    for ln in text.splitlines():
        ln = ln.split(", source:")[0]
        m = LINE.search(ln)
        if m:
            out.append((("end " if m.group(1) else "") + "f=" + m.group(2), m.group(3)))
        m = RESULT.search(ln)
        if m and result is None:
            result = m.group(0).strip()
    return out, result


def parse_dump(text):
    out = {}
    for ln in text.splitlines():
        m = DUMP.search(ln.split(", source:")[0].rstrip('"'))
        if m:
            out[m.group(1)] = (m.group(2), m.group(3))
    return out


def run_desktop(mode, seed, timeout, extra=()):
    return run_desktop_args([f"--{mode}={seed}", "--hashlog", *extra], timeout)


def run_desktop_args(game_args, timeout):
    p = subprocess.run([GODOT, "--headless", "--path", ROOT, "--fixed-fps", "60", "--", *game_args],
                       capture_output=True, text=True, timeout=timeout)
    return p.stdout


def run_web(mode, seed, port, web_dir, timeout, extra=()):
    return run_web_args([f"--{mode}={seed}", "--hashlog", *extra], port, web_dir, timeout, "BOTSIM result",
                        f"seed_{mode}_{seed}.html")


def run_web_args(game_args, port, web_dir, timeout, stop, page):
    html = open(os.path.join(web_dir, "index.html"), encoding="utf-8").read()
    args = '"args":["--"%s]' % "".join(',"%s"' % e for e in game_args)
    open(os.path.join(web_dir, page), "w", encoding="utf-8").write(html.replace('"args":[]', args, 1))
    prof = tempfile.mkdtemp(prefix="chrome_prof_")
    cmd = [CHROME, "--headless=new", "--disable-gpu", "--enable-logging=stderr", "--v=0", "--mute-audio",
           f"--user-data-dir={prof}", "--no-first-run", "--autoplay-policy=no-user-gesture-required",
           f"http://127.0.0.1:{port}/{page}"]
    proc = subprocess.Popen(cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, errors="replace")
    lines, t0 = [], time.time()
    timer = threading.Timer(timeout, proc.kill)
    timer.start()
    try:
        for ln in proc.stdout:
            lines.append(ln)
            if any(s in ln for s in ((stop,) if isinstance(stop, str) else stop)):
                break
    finally:
        timer.cancel()
        subprocess.run(["taskkill", "/F", "/T", "/PID", str(proc.pid)], capture_output=True)
        shutil.rmtree(prof, ignore_errors=True)
        try:
            os.remove(os.path.join(web_dir, page))
        except OSError:
            pass
    return "".join(lines)


def math_probe(a, port):
    """DDMath (DM lines) and the engine's own math (EN lines), bit for bit, on both
    sides. A DM difference is a bug in dmath.gd; an EN difference is the platform's
    math library (the reason dmath.gd exists)."""
    d = run_desktop_args(["--mathprobe"], a.timeout)
    w = run_web_args(["--mathprobe"], port, a.web, a.timeout, "MATH 399 EN", "mathprobe.html")
    grab = lambda t: {m.group(1): m.group(2) for m in re.finditer(r'MATH (\d+ (?:DM|EN|LIT)) ([^\n"]*)', t)}
    dm, wm = grab(d), grab(w)
    bad = {"DM": 0, "EN": 0, "LIT": 0}
    shown = 0
    for k in dm:
        if wm.get(k) != dm[k]:
            bad[k.split()[1]] += 1
            if shown < 6:
                shown += 1
                print(f"  {k}:")
                print(f"    desktop {dm[k]}")
                print(f"    web     {wm.get(k)}")
    print(f"math probe: {len(dm)} desktop lines, {len(wm)} web lines; DDMath lines that differ: {bad['DM']}; engine math lines that differ: {bad['EN']}; literal lines that differ: {bad['LIT']}")
    return bad["DM"] == 0 and len(dm) == len(wm) and len(dm) > 0


def net_probe(a, port):
    """The real lobby server (build/server, run as a process) and two clients that
    make a lobby, start, and relay inputs through it: once from desktop Godot, once
    from the web export in headless Chrome."""
    subprocess.run([sys.executable, os.path.join(ROOT, "tools", "build_server.py")], check=True, capture_output=True)
    server_dir = os.path.join(ROOT, "build", "server")
    subprocess.run([GODOT, "--headless", "--path", server_dir, "--import"], capture_output=True)
    srv_port = 8932
    srv = subprocess.Popen([GODOT, "--headless", "--path", server_dir, "--script", "res://server_main.gd", "--",
                            f"--port={srv_port}"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    import socket
    up = False
    for _ in range(120):
        try:
            socket.create_connection(("127.0.0.1", srv_port), 0.5).close()
            up = True
            break
        except OSError:
            time.sleep(0.5)
    if not up:
        print("the lobby server did not start")
        subprocess.run(["taskkill", "/F", "/T", "/PID", str(srv.pid)], capture_output=True)
        return False
    ok = True
    try:
        url = f"ws://127.0.0.1:{srv_port}"
        d = run_desktop_args([f"--netprobe={url}"], a.timeout)
        m = re.search(r'NETPROBE (ok|FAIL)[^\n]*', d)
        print("desktop:", m.group(0) if m else "NO RESULT")
        ok = ok and bool(m) and m.group(1) == "ok"
        w = run_web_args([f"--netprobe={url}"], port, a.web, a.timeout, ("NETPROBE ok", "NETPROBE FAIL"), "netprobe.html")
        m = re.search(r'NETPROBE (ok|FAIL)[^\n"]*', w)
        print("web:    ", m.group(0) if m else "NO RESULT " + w[-1500:])
        ok = ok and bool(m) and m.group(1) == "ok"
    finally:
        subprocess.run(["taskkill", "/F", "/T", "/PID", str(srv.pid)], capture_output=True)
    return ok


def compare(a, b):
    for i in range(max(len(a), len(b))):
        x = a[i] if i < len(a) else None
        y = b[i] if i < len(b) else None
        if x != y:
            return f"first difference at checkpoint {i}: desktop={x} web={y}"
    return None


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("seeds", nargs="*", type=int)
    ap.add_argument("--net", action="store_true", help="start the lobby server bundle and run the net probe against it in the web build (and on desktop)")
    ap.add_argument("--golden", action="store_true", help="verify every tests/golden log in the web build (recorded on desktop, judged in the browser)")
    ap.add_argument("--math", action="store_true", help="compare DDMath and the engine's math bit for bit instead of matches")
    ap.add_argument("--mode", default="botsim3")
    ap.add_argument("--dump", action="store_true", help="for a mismatch, rerun both sides and name the variables that differ")
    ap.add_argument("--jobs", type=int, default=3)
    ap.add_argument("--timeout", type=int, default=600)
    ap.add_argument("--no-export", action="store_true", help="use build/web as it is (default: export it fresh first)")
    ap.add_argument("--web", default=os.path.join(ROOT, "build", "web"))
    a = ap.parse_args()
    if not a.no_export:
        os.makedirs(a.web, exist_ok=True)
        r = subprocess.run([GODOT, "--headless", "--path", ROOT, "--export-release", "Web", os.path.join(a.web, "index.html")],
                           capture_output=True, text=True)
        if r.returncode != 0:
            print(r.stdout[-2000:], r.stderr[-2000:])
            sys.exit("web export failed")
    handler = functools.partial(http.server.SimpleHTTPRequestHandler, directory=a.web)
    handler.log_message = lambda *args: None
    srv = http.server.ThreadingHTTPServer(("127.0.0.1", 0), handler)
    threading.Thread(target=srv.serve_forever, daemon=True).start()
    port = srv.server_address[1]

    if a.math:
        sys.exit(0 if math_probe(a, port) else 1)

    if a.net:
        sys.exit(0 if net_probe(a, port) else 1)

    if a.golden:
        names = sorted(f[:-5] for f in os.listdir(os.path.join(ROOT, "tests", "golden")) if f.endswith(".json"))

        def golden(name):
            out = run_web_args([f"--referee=res://tests/golden/{name}.json"], port, a.web, a.timeout, "REFEREE", f"golden_{name}.html")
            m = re.search(r'REFEREE (ok|FAIL)[^\n"]*', out)
            return name, (m.group(0).strip() if m else "NO VERDICT")

        bad = 0
        with ThreadPoolExecutor(a.jobs) as ex:
            for name, verdict in ex.map(golden, names):
                print(f"{name:22s} {verdict}")
                bad += 0 if verdict.startswith("REFEREE ok") else 1
        print("ALL GOLDEN LOGS VERIFY IN THE BROWSER" if bad == 0 else f"{bad} of {len(names)} failed in the browser")
        sys.exit(1 if bad else 0)

    def one(seed):
        d, dres = parse(run_desktop(a.mode, seed, a.timeout))
        w, wres = parse(run_web(a.mode, seed, port, a.web, a.timeout))
        return seed, d, dres, w, wres

    def culprits(seed, frame):
        extra = (f"--hashdump={frame}",)
        d = parse_dump(run_desktop(a.mode, seed, a.timeout, extra))
        w = parse_dump(run_web(a.mode, seed, port, a.web, a.timeout, extra))
        keys = [k for k in d if k not in w or w[k][0] != d[k][0]] + [k for k in w if k not in d]
        return [(k, d.get(k, ("", "-"))[1], w.get(k, ("", "-"))[1]) for k in keys]

    bad = 0
    with ThreadPoolExecutor(a.jobs) as ex:
        for seed, d, dres, w, wres in ex.map(one, a.seeds):
            if not d or not w:
                print(f"seed {seed}: NO DATA desktop={len(d)} web={len(w)} lines")
                bad += 1
                continue
            diff = compare(d, w)
            same_result = dres == wres
            if diff:
                bad += 1
                if a.dump:
                    m = re.search(r"desktop=\('f=(\d+)'", diff)
                    if m:
                        ks = culprits(seed, int(m.group(1)))
                        print(f"seed {seed}: {len(ks)} variables differ at f={m.group(1)}; first 25 (tick-order index, script, variable):")
                        for k, dv, wv in ks[:25]:
                            print("    " + k)
                            print("        desktop: " + dv[:300])
                            print("        web:     " + wv[:300])
            print(f"seed {seed}: {'same' if not diff else 'DIFFERENT'} ({len(d)} checkpoints){'' if not diff else ' ' + diff}"
                  f"{'' if same_result else '  (result line text differs; display only, e.g. printf rounds an exact .5 its own way: ' + str(dres) + ' | ' + str(wres) + ')'}")
    print("ALL SAME" if bad == 0 else f"{bad} of {len(a.seeds)} differ")
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
