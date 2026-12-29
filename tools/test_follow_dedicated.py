"""Run an offline Windows DST server and collect Follow test results."""
import argparse
import ctypes as c
from ctypes import wintypes as w
import json
import os
from pathlib import Path
import re
import shutil
import socket
import subprocess
import tempfile
import time

ROOT = Path(__file__).resolve().parents[1]
GAME = Path(os.environ.get("YUNA_DST", Path(os.environ["ProgramFiles(x86)"]) /
                           "Steam/steamapps/common/Don't Starve Together"))
CACHE = Path(os.environ.get("LOCALAPPDATA", Path.home() / "AppData/Local")) / "Temp/yuna-srvcache/small-master-save"
EXE = "dontstarve_dedicated_server_nullrenderer_x64.exe"


class MemoryCounters(c.Structure):
    _fields_ = [("cb", w.DWORD), ("page_faults", w.DWORD)] + [
        (name, c.c_size_t) for name in ("peak_ws", "ws", "peak_paged", "paged",
                                       "peak_nonpaged", "nonpaged", "pagefile", "peak_pagefile", "private")
    ]


def process_metrics(proc):
    handle = w.HANDLE(int(proc._handle))
    created, exited, kernel, user = (w.FILETIME() for _ in range(4))
    counters = MemoryCounters(cb=c.sizeof(MemoryCounters))
    if not c.windll.kernel32.GetProcessTimes(handle, c.byref(created), c.byref(exited),
                                             c.byref(kernel), c.byref(user)):
        raise c.WinError()
    if not c.windll.psapi.GetProcessMemoryInfo(handle, c.byref(counters), counters.cb):
        raise c.WinError()
    cpu = sum(t.dwHighDateTime * 2**32 + t.dwLowDateTime for t in (kernel, user)) / 1e7
    return [time.perf_counter(), cpu, counters.private, counters.ws]


def free_ports():
    with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as lan, \
         socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as steam, \
         socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as auth:
        # DST overrides out-of-range LAN ports with 10999.
        lan.setsockopt(socket.SOL_SOCKET, socket.SO_EXCLUSIVEADDRUSE, 1)
        for port in range(10998, 11019):
            try:
                lan.bind(("", port))
            except OSError:
                continue
            break
        else:
            raise RuntimeError("No free DST LAN port in 10998–11018")
        steam.bind(("127.0.0.1", 0))
        auth.bind(("127.0.0.1", 0))
        return [port, steam.getsockname()[1], auth.getsockname()[1]]


def run(server_dir, snapshot, mode, duration, scenario, source, fixture, seed=None):
    server_dir.mkdir(parents=True, exist_ok=False)
    stage = server_dir / "dst"
    bin64 = stage / "bin64"
    mod = stage / "mods/yuna_nekomimi"
    bin64.mkdir(parents=True)
    shutil.copy2(GAME / "bin64" / EXE, bin64)
    for dll in (GAME / "bin64").glob("*.dll"):
        shutil.copy2(dll, bin64)
    shutil.copy2(GAME / "version.txt", stage)
    shutil.copytree(source, mod,
                    ignore=lambda folder, names: [n for n in names if n == "exported" or
                    (Path(folder, n).is_file() and Path(n).suffix not in {".zip", ".xml", ".tex", ".lua"})])
    shutil.copy2(fixture, mod / "scripts/follow_dedicated_fixture.lua")
    cluster = server_dir / "YunaTest/Follow"
    master = cluster / "Master"
    master.mkdir(parents=True)
    (cluster / "cluster.ini").write_text(
        "[GAMEPLAY]\ngame_mode = survival\nmax_players = 10\npause_when_empty = false\n"
        "[NETWORK]\ncluster_name = FollowTest\noffline_cluster = true\nlan_only_cluster = true\n"
        "[MISC]\nconsole_enabled = true\n[SHARD]\nshard_enabled = false\n")
    port, steam_port, auth_port = free_ports()
    (master / "server.ini").write_text(
        f"[NETWORK]\nserver_port = {port}\n[STEAM]\nsteam_master_server_port = {steam_port}\n"
        f"steam_authentication_port = {auth_port}\n")
    enabled = "false" if mode == "off" else (f'"{mode}"' if mode in ("light", "medium", "high") else '"medium"')
    (master / "modoverrides.lua").write_text(
        f"return {{yuna_nekomimi={{enabled=true,configuration_options={{CATCOON_LONG_FOLLOW={enabled}}}}}}}")
    if seed is None:
        shutil.copytree(snapshot, master / "save")
    else:
        with (mod / "modworldgenmain.lua").open("a", encoding="utf8") as worldgen:
            worldgen.write(f"\nGLOBAL.SEED = {seed}\n")
        (master / "worldgenoverride.lua").write_text(
            'return { override_enabled = true, overrides = { world_size = "default" } }')

    link = stage / "data"
    args = [str(bin64 / EXE), "-persistent_storage_root", str(server_dir), "-conf_dir", "YunaTest",
            "-cluster", "Follow", "-shard", "Master", "-skip_update_server_mods", "-ugc_directory",
            str(server_dir / "ugc"), "-console", "-port", str(port), "-steam_master_server_port",
            str(steam_port), "-steam_authentication_port", str(auth_port)]
    log_path = master / "server_log.txt"
    samples, messages = [], []
    subprocess.run(["cmd.exe", "/d", "/c", "mklink", "/J", str(link), str(GAME / "data")],
                   check=True, stdout=subprocess.DEVNULL)
    proc = None
    try:
        with (server_dir / "stdout.txt").open("wb") as out:
            proc = subprocess.Popen(args, cwd=bin64, stdin=subprocess.PIPE, stdout=out,
                                    stderr=subprocess.STDOUT, creationflags=subprocess.CREATE_NO_WINDOW)
            ready = False
            offset = 0
            deadline = time.monotonic() + (210 if seed is not None else 110) + duration
            while proc.poll() is None and time.monotonic() < deadline:
                if log_path.exists():
                    with log_path.open("rb") as logfile:
                        logfile.seek(offset)
                        data = logfile.read()
                    index = data.rfind(b"\n") + 1
                    offset += index
                    for line in data[:index].decode(errors="replace").splitlines():
                        if "RemoteCommandInput" in line:
                            continue
                        if any(s in line for s in ("LUA ERROR", "stack traceback", "ID_DST_INITIALIZATION_FAILED")):
                            raise RuntimeError(line)
                        if "Telling Client our new session identifier" in line and not ready:
                            command = f'require("follow_dedicated_fixture").Run("{mode}", {duration}, "{scenario}")\n'
                            proc.stdin.write(command.encode())
                            proc.stdin.flush()
                            ready = True
                        if "]:" in line and re.search(r"\bFOLLOWTEST_[A-Z]+\b", line):
                            messages.append(line.strip())
                            if "FOLLOWTEST_TILE" not in line and "FOLLOWTEST_POINT" not in line:
                                print(line.strip(), flush=True)
                            if "FOLLOWTEST_BEGIN" in line:
                                samples.append(process_metrics(proc))
                            if "FOLLOWTEST_DONE" in line:
                                if samples:
                                    samples.append(process_metrics(proc))
                                return {"mode": mode, "scenario": scenario, "samples": samples, "messages": messages}
                if samples:
                    samples.append(process_metrics(proc))
                time.sleep(.25)
            raise RuntimeError("Server exited or timed out. See " + str(log_path))
    finally:
        if proc is not None and proc.poll() is None:
            proc.terminate()
            proc.wait(timeout=10)
        os.rmdir(link)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("mode", choices=("probe", "off", "on", "light", "medium", "high"))
    parser.add_argument("--scenario", default="bay", choices=("bay", "control", "load", "probe", "functional", "save", "reload", "roundtrip", "trace", "retreat-probe", "retreat-fixed", "seed-bay", "retreat-only"))
    parser.add_argument("--seconds", type=int, default=50)
    parser.add_argument("--snapshot", type=Path, default=CACHE / "save")
    parser.add_argument("--mod-dir", type=Path, default=ROOT / "yuna_nekomimi")
    parser.add_argument("--fixture", type=Path, default=ROOT / "tools/test_follow_dedicated.lua")
    parser.add_argument("--seed", type=int)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    if args.seed is None and args.snapshot == CACHE / "save":
        assert (CACHE / "version.txt").read_text().strip() == (GAME / "version.txt").read_text().strip()
    args.output.mkdir(parents=True, exist_ok=True)
    target = Path(tempfile.mkdtemp(prefix=args.mode + "-", dir=args.output)).resolve()
    target.rmdir()
    print(target, flush=True)
    results = run(target, args.snapshot.resolve(), args.mode, args.seconds, args.scenario, args.mod_dir.resolve(), args.fixture.resolve(), args.seed)
    (target / "metrics.json").write_text(json.dumps(results, indent=2))
