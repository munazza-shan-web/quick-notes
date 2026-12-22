"""Capture the installed simulator app without scaling or editing its pixels."""
import json
import os
from pathlib import Path
import plistlib
import struct
import subprocess
import time
import uuid
import zipfile

APP = Path("build/ios/iphonesimulator/Runner.app")
OUT = Path("screenshots")
SCENES = ("dashboard", "note", "checklists", "checklist", "categories", "search", "settings")
MODELS = (
    ("iPhone 16 Pro Max", "iphone-16-pro-max", (1320, 2868)),
    ("iPad Pro 13-inch", "ipad-pro-13", (2064, 2752)),
)


def sim(*args, env=None, timeout=120):
    return subprocess.check_output(
        ["xcrun", "simctl", *args], text=True, env=env, timeout=timeout
    ).strip()


def create(model):
    catalog = json.loads(sim("list", "--json"))
    types = [d for d in catalog["devicetypes"]
             if d["name"] == model or d["name"].startswith(model + " (M")]
    runtimes = sorted(
        [r for r in catalog["runtimes"] if r["isAvailable"] and r["name"].startswith("iOS ")],
        key=lambda r: tuple(map(int, r["version"].split("."))), reverse=True,
    )
    for runtime in runtimes:
        for device in sorted(types, key=lambda d: d["name"], reverse=True):
            try:
                udid = sim("create", "QuickNotes " + model, device["identifier"], runtime["identifier"])
                print(device["name"], runtime["name"], udid)
                return udid
            except subprocess.CalledProcessError:
                continue  # Try the next compatible device/runtime pair.
    raise RuntimeError(f"Cannot create {model}. Check xcrun simctl list and installed iOS runtimes.")


def verify(path, expected):
    with path.open("rb") as image:
        header = image.read(24)
    if len(header) != 24 or header[:8] != b"\x89PNG\r\n\x1a\n" or header[12:16] != b"IHDR":
        raise ValueError(f"Invalid PNG: {path}")
    size = struct.unpack(">II", header[16:24])
    if size != expected:
        raise ValueError(f"{path}: got {size}, expected {expected}")
    # Decode the original file as a second integrity check.
    subprocess.run(["sips", "-g", "pixelWidth", "-g", "pixelHeight", str(path)], check=True)
    return f"{path.relative_to(OUT)} {size[0]} x {size[1]}"


def wait_ready(process, marker, scene, token, log, timeout=60):
    deadline = time.monotonic() + timeout
    last = None
    while time.monotonic() < deadline:
        if process.poll() is not None:
            raise RuntimeError(f"{scene}: simulator console exited ({process.returncode})")
        if marker.is_file():
            state = marker.read_text()
            if state != last:
                print(scene, state)
                last = state
            if state.startswith("ERROR"):
                raise RuntimeError(state)
            if state == f"READY {scene} {token}":
                return
        if "] ERROR " in log.read_text(errors="replace"):
            raise RuntimeError(f"{scene}: Flutter reported an error, see {log}")
        time.sleep(0.25)
    raise TimeoutError(f"{scene}: no ready signal at {marker}, last state={last!r}")


def diagnose(udid, prefix, log, error):
    print(error, log.read_text(errors="replace")[-5000:])
    try:
        sim("io", udid, "screenshot", "--type=png", str(prefix.with_suffix(".png")), timeout=15)
    except (OSError, subprocess.SubprocessError) as exc:
        print("Diagnostic capture failed:", exc)
    try:
        events = sim("spawn", udid, "log", "show", "--last", "2m", "--style", "compact",
                     "--predicate", 'process == "Runner" OR eventMessage CONTAINS "com.quicknotes.mobileapp"',
                     timeout=25)
        prefix.with_suffix(".system.log").write_text(events)
    except (OSError, subprocess.SubprocessError) as exc:
        print("Simulator log unavailable:", exc)


def capture_scene(udid, bundle, path, size, scene):
    # Resolve the installed app's data sandbox, never the .app bundle or host temp.
    directory = Path(sim("get_app_container", udid, bundle, "data")) / "Documents"
    directory.mkdir(exist_ok=True)
    token = uuid.uuid4().hex
    marker = directory / ("qn-" + token)
    (directory / "qn-request").write_text(f"{scene}\n{token}\n")
    env = dict(os.environ, SIMCTL_CHILD_QN_SCENE=scene, SIMCTL_CHILD_QN_TOKEN=token,
               SIMCTL_CHILD_QN_DIR=str(directory))
    prefix = (OUT / "diagnostics" / f"{path.parent.name}-{scene}").resolve()
    prefix.parent.mkdir(parents=True, exist_ok=True)
    log = prefix.with_suffix(".log")
    print(f"Launching {scene} on {udid}, marker={marker}")
    with log.open("w") as output:
        process = subprocess.Popen(
            ["xcrun", "simctl", "launch", "--console", "--terminate-running-process", udid, bundle],
            env=env, stdout=output, stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL,
        )
        try:
            wait_ready(process, marker, scene, token, log)
            time.sleep(0.5)  # Allow the simulator compositor to present the confirmed frame.
            wait_ready(process, marker, scene, token, log, timeout=1)
            sim("io", udid, "screenshot", "--type=png", "--mask=ignored", str(path.resolve()))
            print(verify(path, size))
        except Exception as exc:
            diagnose(udid, prefix, log, exc)
            raise
        finally:
            if process.poll() is None:
                subprocess.run(["xcrun", "simctl", "terminate", udid, bundle], check=False)
                try:
                    process.wait(timeout=5)
                except subprocess.TimeoutExpired:
                    process.kill()
                    process.wait()


def capture(bundle, model, folder, size):
    udid = create(model)
    try:
        sim("boot", udid)
        sim("bootstatus", udid, "-b", timeout=300)
        sim("ui", udid, "appearance", "light")
        sim("status_bar", udid, "override", "--time", "9:41", "--batteryLevel", "100",
            "--batteryState", "charged", "--wifiBars", "3")
        sim("install", udid, str(APP.resolve()))
        directory = OUT / folder
        directory.mkdir(parents=True, exist_ok=True)
        for index, scene in enumerate(SCENES, 1):
            path = directory / f"{index:02d}-{scene}.png"
            capture_scene(udid, bundle, path, size, scene)
    finally:
        # Only clean up this run's newly created simulator.
        for action in ("shutdown", "delete"):
            subprocess.run(["xcrun", "simctl", action, udid], check=False)


def main():
    bundle = plistlib.loads((APP / "Info.plist").read_bytes())["CFBundleIdentifier"]
    if bundle != "com.quicknotes.mobileapp":
        raise ValueError(f"Unexpected app {bundle}")
    for model, folder, size in MODELS:
        capture(bundle, model, folder, size)
    files = [(OUT / folder / f"{i:02d}-{scene}.png", size)
             for _, folder, size in MODELS for i, scene in enumerate(SCENES, 1)]
    report = OUT / "dimensions.txt"
    report.write_text("".join(verify(path, size) + "\n" for path, size in files))
    with zipfile.ZipFile(OUT / "QuickNotes-screenshots.zip", "w") as archive:
        for path, _ in files:
            archive.write(path, path.relative_to(OUT))
        archive.write(report, report.name)


if __name__ == "__main__":
    main()
