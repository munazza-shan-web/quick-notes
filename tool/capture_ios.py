"""Run Flutter integration tests on Codemagic's preinstalled iOS destinations."""
import json
import os
from pathlib import Path
import shlex
import struct
import subprocess
import traceback
import zipfile

OUT = Path("screenshots")
DIAG = OUT / "diagnostics"
SCENES = ("dashboard", "note", "checklists", "checklist", "categories", "search", "settings")
MODELS = (
    ("iPhone 16 Pro Max", "iphone-16-pro-max", (1320, 2868)),
    ("iPad Pro 13-inch (M4)", "ipad-pro-13", (2064, 2752)),
)
RUNTIME = "com.apple.CoreSimulator.SimRuntime.iOS-18-5"


def command(*args, timeout=90):
    print("+", shlex.join(args), flush=True)
    return subprocess.check_output(args, text=True, timeout=timeout).strip()


def sim(*args, timeout=90):
    return command("xcrun", "simctl", *args, timeout=timeout)


def destinations(catalog, xcode, sdk):
    if xcode.splitlines()[0] != "Xcode 16.4" or sdk != "18.5":
        raise RuntimeError(f"Expected Xcode 16.4 / simulator SDK 18.5, found {xcode} / {sdk}")
    if not any(r["identifier"] == RUNTIME and r["isAvailable"] for r in catalog["runtimes"]):
        raise RuntimeError("iOS 18.5 simulator runtime unavailable")
    devices = catalog["devices"].get(RUNTIME, [])
    selected = []
    for model, folder, size in MODELS:
        device = next((d for d in devices if d["name"] == model and d["isAvailable"]), None)
        if device is None:
            raise RuntimeError(f"Missing {model} on iOS 18.5. See simulator inventory.")
        print("Selected", model, RUNTIME, device["udid"])
        selected.append((device, folder, size))
    return selected


def verify(path, expected):
    with path.open("rb") as image:
        header = image.read(24)
    if len(header) != 24 or header[:8] != b"\x89PNG\r\n\x1a\n" or header[12:16] != b"IHDR":
        raise ValueError(f"Invalid PNG: {path}")
    size = struct.unpack(">II", header[16:24])
    if size != expected:
        raise ValueError(f"{path}: got {size}, expected {expected}")
    info = command("sips", "-g", "pixelWidth", "-g", "pixelHeight", str(path))
    if f"pixelWidth: {size[0]}" not in info or f"pixelHeight: {size[1]}" not in info:
        raise ValueError(info)
    return f"{path.relative_to(OUT)} {size[0]} x {size[1]}"


def diagnostic(udid, folder, stage):
    try:
        path = DIAG / f"{folder}-{stage}.png"
        sim("io", udid, "screenshot", "--type=png", str(path.resolve()), timeout=10)
    except (OSError, subprocess.SubprocessError) as error:
        print("Diagnostic screenshot unavailable:", error)


def drive(udid, folder):
    # Stream live logs instead of waiting for a historical log query after failure.
    args = ["flutter", "drive", "-d", udid, "--no-pub",
            "--driver=test_driver/screenshots.dart", "--target=integration_test/screenshots_test.dart"]
    logs = ["xcrun", "simctl", "spawn", udid, "log", "stream", "--style", "compact",
            "--predicate", 'process == "Runner" OR eventMessage CONTAINS "com.quicknotes.mobileapp"']
    with (DIAG / f"{folder}-system.log").open("w") as system, \
            (DIAG / f"{folder}-flutter.log").open("w") as flutter:
        print("+", shlex.join(logs))
        stream = subprocess.Popen(logs, stdout=system, stderr=subprocess.STDOUT)
        try:
            print("+", shlex.join(args))
            with subprocess.Popen(args, stdout=flutter, stderr=subprocess.STDOUT,
                                  env=dict(os.environ, QN_OUTPUT=folder)) as runner:
                # Preserve the most recent live simulator view even if Flutter exits on error.
                try:
                    for _ in range(90):
                        try:
                            code = runner.wait(timeout=10)
                            if code:
                                raise subprocess.CalledProcessError(code, args)
                            return
                        except subprocess.TimeoutExpired:
                            diagnostic(udid, folder, "live")
                    raise TimeoutError("Flutter drive exceeded its execution budget")
                finally:
                    if runner.poll() is None:
                        runner.kill()
        finally:
            if stream.poll() is None:
                stream.terminate()
                try:
                    stream.wait(timeout=4)
                except subprocess.TimeoutExpired:
                    stream.kill()
                    stream.wait()
            print(Path(flutter.name).read_text(errors="replace")[-3500:])


def capture(device, folder, size):
    udid = device["udid"]
    boot = device["state"] != "Booted"
    if boot:
        sim("boot", udid)
    try:
        sim("bootstatus", udid, "-b", timeout=300)
        sim("ui", udid, "appearance", "light")
        drive(udid, folder)
        results = []
        for index, scene in enumerate(SCENES, 1):
            path = OUT / folder / f"{index:02d}-{scene}.png"
            results.append((path, verify(path, size)))
        return results
    except Exception:
        diagnostic(udid, folder, "failure")
        raise
    finally:
        if boot:
            subprocess.run(["xcrun", "simctl", "shutdown", udid], check=False, timeout=60)


def main():
    DIAG.mkdir(parents=True, exist_ok=True)
    xcode = command("xcodebuild", "-version")
    sdk = command("xcrun", "--sdk", "iphonesimulator", "--show-sdk-version")
    print(xcode, "simulator SDK", sdk)
    inventory = sim("list", "--json")
    (DIAG / "simulators.json").write_text(inventory)
    selected = destinations(json.loads(inventory), xcode, sdk)
    results = []
    failures = []
    for device, folder, size in selected:
        try:
            results.extend(capture(device, folder, size))
        except Exception:
            traceback.print_exc()
            failures.append(folder)
    report = OUT / "dimensions.txt"
    report.write_text("".join(line + "\n" for _, line in results))
    if failures or len(results) != 14:
        raise RuntimeError(f"Screenshot validation incomplete: {failures}, see {DIAG}")
    with zipfile.ZipFile(OUT / "QuickNotes-screenshots.zip", "w") as archive:
        for path, _ in results:
            archive.write(path, path.relative_to(OUT))
        archive.write(report, report.name)


if __name__ == "__main__":
    main()
