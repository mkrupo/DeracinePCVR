"""Synthetic desktop traces. No recordings or game data required."""
from pathlib import Path
import sys
from tempfile import TemporaryDirectory
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'vr'))
from night import summarize, validate_cache
from replay import captured_images


class NightTests(unittest.TestCase):
    def test_capture_files(self):
        with TemporaryDirectory() as folder:
            run = Path(folder)
            images = run / 'pc-vr/user/eye_scan'
            images.mkdir(parents=True)
            # Only PNG boundaries are checked. Visual inspection is separate.
            png = (b'\x89PNG\r\n\x1a\n\0\0\0\rIHDR' + bytes(17) +
                   b'\0\0\0\0IEND\xae\x42\x60\x82')
            for eye in ('L', 'R', 'output'):
                path = images / f'000760-replay-{eye}.png'
                with self.assertRaises(ValueError):
                    captured_images(run, [760])
                path.write_bytes(png)
            self.assertEqual(captured_images(run, [760]), images)
            for damaged in (b'', png[:-1], png[:-1] + b'x', b'x' + png[1:]):
                path.write_bytes(damaged)
                with self.assertRaises(ValueError):
                    captured_images(run, [760])

    def test_timing(self):
        for us, expected in ((8333, 3), (11111, 2), (16666, 1), (16667, 0)):
            log = '\n'.join(f'VR frame trace: frame={n} stage=flip t_us={n * us}'
                            for n in range(4580, 4745))
            result = summarize(log)
            self.assertEqual(sum(result['within_budget'].values()), expected * 164)
            self.assertAlmostEqual(result['rate'], 1e6 / us)

    def test_verification(self):
        sample = 'Sparse copy cache mode 2\nSparse verification calls=100 hits=80 mismatches=0'
        self.assertEqual(validate_cache(sample, 'verify')['hits'], 80)
        for invalid in ('', sample.replace('80', '0'), sample + '\nSparse range mismatch',
                        sample.replace('mismatches=0', 'mismatches=1')):
            with self.assertRaises(ValueError):
                validate_cache(invalid, 'verify')
        with self.assertRaises(ValueError):
            validate_cache(sample, '1')


if __name__ == '__main__':
    unittest.main()
