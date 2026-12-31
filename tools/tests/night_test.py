"""Synthetic desktop traces. No recordings or game data required."""
from pathlib import Path
import sys
from tempfile import TemporaryDirectory
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'vr'))
from night import check_school_activity, submission_times, summarize, validate_cache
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

    def test_submission_split(self):
        times = dict(flip={i: i * 32000 for i in range(4580, 4745)},
                     handover={i: i * 32000 - 3000 for i in range(4581, 4745)})
        times['handover'][4581] -= 30000
        result = submission_times(times)
        self.assertEqual(result['overlapping_frames'], 1)
        self.assertEqual(result['handover_to_flip_ms'], 3)
        self.assertAlmostEqual(result['previous_flip_to_handover_mean_ms'] +
                               result['handover_to_flip_mean_ms'], 32)
        times['handover'][4581] = times['flip'][4581] + 1
        with self.assertRaises(ValueError):
            submission_times(times)
        del times['handover'][4581]
        with self.assertRaises(ValueError):
            submission_times(times)

    def test_school_menu(self):
        menu = 'frame stats at 95 s: 60.0 fps, 91.0 passes, 291 draws, 19.0 dispatches\n'
        scene = 'frame stats at 120 s: 58.4 fps, 101.3 passes, 1652 draws, 33.0 dispatches\n'
        with self.assertRaises(ValueError):
            check_school_activity(scene + menu * 3)
        with self.assertRaises(ValueError):
            check_school_activity('')
        self.assertEqual(check_school_activity(menu + scene * 3)[-1], (1652, 33.0))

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
