import os
from pathlib import Path
import subprocess
import tempfile
import unittest

SCRIPT = (Path(__file__).resolve().parents[1] / "configs" / "scripts").joinpath('btrfs-scrub.sh')

class ScrubTests(unittest.TestCase):
    def run_script(self, failure):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            script = SCRIPT.read_text().replace('/etc/default/notification-settings', str(root/'absent'))
            script = script.replace('/var/log/btrfs-scrub.log', str(root/'scrub.log'))
            (root/'script.sh').write_text(script)
            (root/'curl').write_text('#!/bin/sh\nexit 0\n')
            (root/'btrfs').write_text('''#!/bin/bash
if [ "$2" = start ]; then
    if [[ " $* " = *" -B "* ]]; then
        echo 'DEVICE_WORK_FINISHED'
        exit "$TEST_SCRUB_EXIT"
    fi
    echo 'scrub started in background'
    exit 0
fi
echo 'no stats available'
''')
            for name in ('curl', 'btrfs'):
                (root/name).chmod(0o755)
            return subprocess.run(['bash', str(root/'script.sh')], text=True, capture_output=True,
                env={**os.environ, 'PATH': str(root)+':'+os.environ['PATH'], 'TEST_SCRUB_EXIT': str(failure)})

    def test_success_waits_for_device_work(self):
        result = self.run_script(0)
        self.assertEqual(result.returncode, 0)
        self.assertIn('DEVICE_WORK_FINISHED', result.stdout)
        self.assertLess(result.stdout.index('DEVICE_WORK_FINISHED'), result.stdout.index('Scrub completed for'))

    def test_uncorrectable_errors_fail_service(self):
        result = self.run_script(3)
        self.assertNotEqual(result.returncode, 0)
        self.assertNotIn('Data integrity check completed successfully', result.stdout)

    def test_start_failure_fails_service(self):
        result = self.run_script(1)
        self.assertNotEqual(result.returncode, 0)

if __name__ == '__main__':
    unittest.main()
