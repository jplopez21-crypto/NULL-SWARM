import contextlib
import io
from pathlib import Path
import subprocess
import sys
import unittest
from unittest.mock import Mock

sys.path.insert(0, str(Path(__file__).parents[1] / 'tools'))
from install_emulator_image import IMAGE, install


class EmulatorImageTests(unittest.TestCase):
    def install_with(self, *outcomes):
        self.run_sdk = Mock(side_effect=[
            subprocess.CompletedProcess([], code, stdout=message) for code, message in outcomes])
        self.sleep = Mock()
        with contextlib.redirect_stdout(io.StringIO()):
            install('/sdk', runner=self.run_sdk, sleep=self.sleep)

    def test_clean_install(self):
        self.install_with((0, 'installed'))
        self.assertEqual(self.run_sdk.call_args.args[0], ['/sdk/cmdline-tools/latest/bin/sdkmanager', IMAGE])
        self.sleep.assert_not_called()

    def test_bad_archive_uses_fresh_cache(self):
        self.install_with((1, 'Android Emulator: Error on ZipFile unknown archive.'), (0, 'installed'))
        first, second = self.run_sdk.call_args_list
        self.assertNotEqual(first.kwargs['env'].get('ANDROID_USER_HOME'), second.kwargs['env']['ANDROID_USER_HOME'])
        self.assertEqual(first.args, second.args)
        self.sleep.assert_called_once()

    def test_persistent_archive_failure_is_fatal(self):
        with self.assertRaises(subprocess.CalledProcessError):
            self.install_with(*[(1, 'Error on ZipFile unknown archive')] * 2)
        self.assertEqual(self.run_sdk.call_count, 2)

    def test_other_failures_surface_immediately(self):
        with self.assertRaises(subprocess.CalledProcessError):
            self.install_with((1, 'No space left on device'))
        self.sleep.assert_not_called()
