import importlib.util
import json
import os
from pathlib import Path
import shutil
import subprocess
import unittest


ROOT = Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location(
    "original_tests", ROOT / "MacOS-Swift/test_rom_checker.py"
)
original_tests = importlib.util.module_from_spec(spec)
spec.loader.exec_module(original_tests)


class CrossPlatformRomCheckerTest(original_tests.RomCheckerTest):
    def inspect(self, path, *, ok=True):
        executable = os.environ.get("ROM_CHECKER_EXECUTABLE")
        if executable:
            command = [executable]
        else:
            dotnet = os.environ.get("DOTNET_HOST") or shutil.which("dotnet")
            if not dotnet:
                self.fail("Set DOTNET_HOST to the dotnet executable.")
            dll = ROOT / "CrossPlatform/bin/Release/net8.0/RomChecker.dll"
            command = [dotnet, str(dll)]
        run = subprocess.run([*command, "--inspect-json", str(path)],
                             capture_output=True, text=True, timeout=15)
        if ok:
            self.assertEqual(run.returncode, 0, run.stderr)
            return json.loads(run.stdout)
        self.assertEqual(run.returncode, 1, run.stderr)
        return run.stderr


if __name__ == "__main__":
    unittest.main()
