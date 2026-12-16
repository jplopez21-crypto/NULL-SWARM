"""Provision the emulator system image on a disposable Android CI runner."""
import os
from pathlib import Path
import subprocess
import tempfile
import time

IMAGE = 'system-images;android-35;google_apis;x86_64'


def install(sdk_root, runner=subprocess.run, sleep=time.sleep):
    """Allow one fresh download for an unreadable Android SDK archive."""
    manager = Path(sdk_root) / 'cmdline-tools/latest/bin/sdkmanager'
    started = time.monotonic()
    with tempfile.TemporaryDirectory(prefix='null-swarm-sdk-') as fresh:
        for attempt in range(2):
            env = os.environ.copy()
            if attempt:
                # Isolate user cache and Java temporary files, keep the SDK and
                # accepted licenses in place. Never erase shared runner caches.
                env.update(ANDROID_USER_HOME=fresh, TMPDIR=fresh)
            result = runner([str(manager), IMAGE], input='y\n' * 100, text=True,
                            stdout=subprocess.PIPE, stderr=subprocess.STDOUT, errors='replace',
                            env=env, timeout=max(1, 900 - (time.monotonic() - started)))
            print(result.stdout, flush=True)
            if not result.returncode:
                return
            if attempt or 'Error on ZipFile unknown archive' not in result.stdout:
                result.check_returncode()
            print('Unreadable SDK archive. Retrying once with a fresh user cache.', flush=True)
            sleep(12)


if __name__ == '__main__':
    install(os.environ['ANDROID_HOME'])
