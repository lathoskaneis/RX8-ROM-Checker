import hashlib
import json
import os
from pathlib import Path
import subprocess
import tempfile
import unittest


ROOT = Path(__file__).resolve().parents[1]
EXECUTABLE = ROOT / "Apps/macOS Swift/RX-8 ROM Checker.app/Contents/MacOS/RomChecker"
SAMPLES = Path(os.environ["RX8_ROM_SAMPLES"]) if os.environ.get("RX8_ROM_SAMPLES") else None
MARKER = b"Copr.DENSO2000SSW-"


class RomCheckerTest(unittest.TestCase):
    def inspect(self, path, *, ok=True):
        run = subprocess.run([str(EXECUTABLE), "--inspect-json", str(path)],
                             capture_output=True, text=True, timeout=10)
        if ok:
            self.assertEqual(run.returncode, 0, run.stderr)
            return json.loads(run.stdout)
        self.assertNotEqual(run.returncode, 0)
        return run.stderr

    def test_andrew_rom_is_read_only(self):
        if SAMPLES is None:
            self.skipTest("Set RX8_ROM_SAMPLES to the legacy archive to test real ROMs.")
        path = SAMPLES / "andrew_rom.bin"
        before = hashlib.sha256(path.read_bytes()).hexdigest()
        result = self.inspect(path)
        self.assertEqual(result["strategyID"], "60E0G500")
        self.assertEqual(result["calibrationIDs"], ["N3ZHEC000"])
        self.assertEqual(result["sizeBytes"], 524288)
        self.assertTrue(result["expectedSize"])
        self.assertEqual(result["sha256"], before)
        self.assertEqual(hashlib.sha256(path.read_bytes()).hexdigest(), before)

    def test_stock_roms(self):
        if SAMPLES is None:
            self.skipTest("Set RX8_ROM_SAMPLES to the legacy archive to test real ROMs.")
        directory = SAMPLES / "ECU DATA/Stock_ROMs"
        for name, strategy, cal in [
            ("60E0FC00.bin", "60E0FC00", "N3Z2EU000"),
            ("60E32000_N3N5EB.bin", "60E32000", "N3N5EB000"),
        ]:
            with self.subTest(name=name):
                result = self.inspect(directory / name)
                self.assertEqual(result["strategyID"], strategy)
                self.assertEqual(result["calibrationIDs"], [cal])

    def test_malformed_multiple_and_end_of_file_marker(self):
        with tempfile.TemporaryDirectory() as temp:
            p = Path(temp) / "test.bin"
            data = bytearray(0x2100)
            data[0x2000:0x2008] = b"60E0G500"
            data[10:10+len(MARKER)+9] = MARKER + b"N3ZHEC000"
            data[60:60+len(MARKER)+9] = MARKER + b"N3ZHEC000"
            data[100:100+len(MARKER)+9] = MARKER + b"N3Z2EU000"
            data.extend(MARKER + b"bad")
            p.write_bytes(data)
            result = self.inspect(p)
            self.assertFalse(result["expectedSize"])
            self.assertEqual(result["calibrationIDs"], ["N3ZHEC000", "N3Z2EU000"])
            self.assertEqual(result["invalidCalibrationMarkers"], 1)

    def test_invalid_missing_and_empty_files(self):
        with tempfile.TemporaryDirectory() as temp:
            directory = Path(temp)
            p = directory / "invalid.bin"
            p.write_bytes(b"abc")
            result = self.inspect(p)
            self.assertNotIn("strategyID", result)
            self.assertEqual(result["calibrationIDs"], [])
            p.write_bytes(b"")
            self.assertIn("empty", self.inspect(p, ok=False))
            self.assertIn("regular file", self.inspect(directory, ok=False))
            self.inspect(directory / "missing.bin", ok=False)

    def test_marker_ending_at_file_boundary(self):
        with tempfile.TemporaryDirectory() as temp:
            p = Path(temp) / "boundary.bin"
            p.write_bytes(b"prefix" + MARKER + b"N3ZHEC000")
            result = self.inspect(p)
            self.assertEqual(result["calibrationIDs"], ["N3ZHEC000"])
            self.assertEqual(result["invalidCalibrationMarkers"], 0)

    def test_oversize_is_rejected(self):
        with tempfile.TemporaryDirectory() as temp:
            p = Path(temp) / "large.bin"
            with p.open("wb") as stream:
                stream.truncate(32 * 1024 * 1024 + 1)
            self.assertIn("32 MB", self.inspect(p, ok=False))


if __name__ == "__main__":
    unittest.main()
