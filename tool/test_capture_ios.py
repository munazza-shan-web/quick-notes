"""Host-side checks for simulator selection, artifacts and failure handling."""
from pathlib import Path
import struct
import tempfile
import unittest
from unittest.mock import patch
import zipfile
import json

import capture_ios as ios


class CaptureTest(unittest.TestCase):
    def setUp(self):
        self.catalog = {
            "runtimes": [{"identifier": ios.RUNTIME, "isAvailable": True}],
            "devices": {ios.RUNTIME: [
                dict(name=name, udid=folder, state="Shutdown", isAvailable=True)
                for name, folder, _ in ios.MODELS
            ]},
        }
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        out = Path(tmp.name)
        for attr, value in [("OUT", out), ("DIAG", out / "diagnostics")]:
            ctx = patch.object(ios, attr, value)
            ctx.start()
            self.addCleanup(ctx.stop)

    def test_compatible_destinations_only(self):
        self.assertEqual(len(ios.destinations(self.catalog, "Xcode 16.4", "18.5")), 2)
        with self.assertRaises(RuntimeError):
            ios.destinations(self.catalog, "Xcode 27.2", "27.2")
        self.catalog["devices"][ios.RUNTIME][0]["isAvailable"] = False
        with self.assertRaises(RuntimeError):
            ios.destinations(self.catalog, "Xcode 16.4", "18.5")

    def test_bad_png_or_size_is_rejected(self):
        file = ios.OUT / "bad.png"
        file.write_bytes(b"not a png")
        with self.assertRaises(ValueError):
            ios.verify(file, (1320, 2868))
        file.write_bytes(b"\x89PNG\r\n\x1a\n\x00\x00\x00\rIHDR" + struct.pack(">II", 2868, 1320))
        with self.assertRaises(ValueError):
            ios.verify(file, (1320, 2868))

    def test_capture_failure_records_diagnostic(self):
        with patch.object(ios, "sim") as sim, patch.object(ios.subprocess, "run"), \
                patch.object(ios, "drive", side_effect=RuntimeError("test failed")), \
                self.assertRaisesRegex(RuntimeError, "test failed"):
            ios.capture(self.catalog["devices"][ios.RUNTIME][0], "phone", (1320, 2868))
        self.assertTrue(any(c.args[0] == "io" and c.args[2] == "screenshot" for c in sim.call_args_list))

    def test_package_exactly_fourteen(self):
        def fake_drive(udid, folder):
            directory = ios.OUT / folder
            directory.mkdir()
            for index, scene in enumerate(ios.SCENES, 1):
                (directory / f"{index:02d}-{scene}.png").write_bytes(b"unchanged")

        with patch.object(ios, "command", side_effect=["Xcode 16.4", "18.5"]), \
                patch.object(ios, "sim", return_value=json.dumps(self.catalog)), \
                patch.object(ios.subprocess, "run"), patch.object(ios, "drive", fake_drive), \
                patch.object(ios, "verify", return_value="ok") as verify:
            ios.main()
            self.assertEqual([c.args[1] for c in verify.call_args_list],
                             [(1320, 2868)] * 7 + [(2064, 2752)] * 7)
        with zipfile.ZipFile(ios.OUT / "QuickNotes-screenshots.zip") as archive:
            images = [n for n in archive.namelist() if n.endswith(".png")]
            self.assertEqual(len(images), 14)
            self.assertTrue(all(archive.read(n) == b"unchanged" for n in images))


if __name__ == "__main__":
    unittest.main()
