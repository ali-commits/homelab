import os
from pathlib import Path
import subprocess
import tempfile
import unittest

class NotificationTests(unittest.TestCase):
    def test_configured_default_topic_is_used(self):
        for name in ('btrfs-scrub.sh', 'btrfs-smart-monitor.sh'):
            with self.subTest(script=name), tempfile.TemporaryDirectory() as directory:
                root = Path(directory)
                settings = root/'settings'
                settings.write_text('NTFY_URL=http://127.0.0.1:9999\nNTFY_DEFAULT_TOPIC=system-alerts\n')
                script = (Path(__file__).resolve().parents[1] / "configs" / "scripts").joinpath(name).read_text()
                script = script.rsplit('main "$@"', 1)[0] + '\nsend_notification "test" "message"\n'
                script = script.replace('/etc/default/notification-settings', str(settings))
                script = script.replace('/var/log/btrfs-scrub.log', str(root/'log'))
                script = script.replace('/var/log/btrfs-smart-monitor.log', str(root/'log'))
                script = script.replace('/tmp/btrfs-monitor', str(root/'monitor'))
                (root/'script.sh').write_text(script)
                (root/'curl').write_text('#!/bin/sh\nprintf "%s\\n" "$@" >> "$TEST_CURL_LOG"\n')
                (root/'curl').chmod(0o755)
                subprocess.run(['bash', str(root/'script.sh')], check=True, capture_output=True,
                    env={**os.environ, 'PATH': str(root)+':'+os.environ['PATH'], 'TEST_CURL_LOG':str(root/'curl.log')})
                sent=(root/'curl.log').read_text() if (root/'curl.log').exists() else ''
                self.assertIn('http://127.0.0.1:9999/system-alerts', sent)

if __name__ == '__main__':
    unittest.main()
