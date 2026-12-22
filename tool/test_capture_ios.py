# Host-side tests of the launch protocol, no Xcode required.
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import Mock, patch

import capture_ios as ios


class HandshakeTest(unittest.TestCase):
    def setUp(self):
        temp = TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        self.log = self.root / "console.log"
        self.log.touch()
        self.marker = self.root / "marker"
        self.process = Mock()
        self.process.poll.return_value = None

    def wait(self):
        ios.wait_ready(self.process, self.marker, "note", "abc", self.log, timeout=1)

    def test_reject_stale_or_wrong_scene(self):
        for state in ["START note abc", "READY dashboard abc", "READY note xyz"]:
            self.marker.write_text(state)
            with patch.object(ios.time, "monotonic", side_effect=[0, 0, 2]), \
                    patch.object(ios.time, "sleep"), self.assertRaises(TimeoutError):
                self.wait()

    def test_errors_and_process_exit(self):
        self.log.write_text("QN[3348] ERROR startup")
        with self.assertRaisesRegex(RuntimeError, "Flutter"):
            self.wait()
        self.marker.write_text("ERROR bad configuration")
        with self.assertRaisesRegex(RuntimeError, "configuration"):
            self.wait()
        self.marker.write_text("READY note abc")
        self.process.poll.return_value = 1
        with self.assertRaisesRegex(RuntimeError, "exited"):
            self.wait()

    def test_launch_and_capture(self):
        def launch(command, env, **kwargs):
            self.assertIn("--console", command)
            directory = Path(env["SIMCTL_CHILD_QN_DIR"])
            self.assertEqual(directory, self.root / "Documents")
            scene, token = (directory / "qn-request").read_text().splitlines()
            self.assertEqual(env["SIMCTL_CHILD_QN_SCENE"], scene)
            self.assertEqual(env["SIMCTL_CHILD_QN_TOKEN"], token)
            (directory / ("qn-" + token)).write_text(f"READY {scene} {token}")
            return self.process

        with patch.object(ios, "OUT", self.root), patch.object(ios, "sim", return_value=str(self.root)), \
                patch.object(ios.subprocess, "Popen", side_effect=launch), \
                patch.object(ios.subprocess, "run"), patch.object(ios.time, "sleep"), \
                patch.object(ios, "verify", return_value="verified") as verify:
            for model, folder, size in ios.MODELS:
                for scene in ios.SCENES:
                    path = self.root / folder / (scene + ".png")
                    ios.capture_scene("device", "bundle", path, size, scene)
                    verify.assert_called_with(path, size)
            self.assertEqual(verify.call_count, 14)

    def test_timeout_preserves_failure_diagnostics(self):
        with patch.object(ios, "OUT", self.root), \
                patch.object(ios, "sim", return_value=str(self.root)) as sim, \
                patch.object(ios.subprocess, "Popen", return_value=self.process), \
                patch.object(ios.subprocess, "run"), \
                patch.object(ios, "wait_ready", side_effect=TimeoutError("no frame")), \
                self.assertRaisesRegex(TimeoutError, "no frame"):
            ios.capture_scene("device", "bundle", self.root / "phone" / "01.png", (1, 2), "dashboard")
        self.assertTrue(any(c.args[:3] == ("io", "device", "screenshot") for c in sim.call_args_list))
        self.assertTrue((self.root / "diagnostics/phone-dashboard.system.log").exists())


if __name__ == "__main__":
    unittest.main()
