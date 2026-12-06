import subprocess
import tempfile
import unittest
from pathlib import Path


class NearSettingsTests(unittest.TestCase):
    def test_default_and_independent_word_flags(self):
        headers = Path(__file__).resolve().parents[1] / "hooks/wakeword/openwakeword"
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            source = root / "reader.c"
            source.write_text(
                '#include "routes.h"\n'
                'int main(void) { printf("%u\\n", oww_read_near_mask()); }\n'
            )
            reader = root / "reader"
            subprocess.run(
                ["cc", "-std=gnu11", "-I", headers, f'-DOWW_ROUTE_DIR="{root}"',
                 source, "-o", reader], check=True
            )
            def read_flags():
                return int(subprocess.check_output([reader]))

            path = root / "openwakeword-near"
            self.assertEqual(read_flags(), 15)
            for contents, mask in ((b"1011\n", 13), (b"1110\n", 7), (b"0000\n", 0)):
                path.write_bytes(contents)
                path.chmod(0o600)
                self.assertEqual(read_flags(), mask)
            for contents in (b"101\n", b"1111", b"1x11\n", b"11111\n"):
                path.write_bytes(contents)
                self.assertEqual(read_flags(), 0)
            path.write_bytes(b"1111\n")
            path.chmod(0o666)
            self.assertEqual(read_flags(), 0)
            path.unlink()
            other = root / "other"
            other.write_bytes(b"1111\n")
            other.chmod(0o600)
            path.symlink_to(other)
            self.assertEqual(read_flags(), 0)

    def test_extra_models_use_separate_settings_and_retire_rhasspy(self):
        headers = Path(__file__).resolve().parents[1] / "hooks/wakeword/openwakeword"
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            source = root / "reader.c"
            source.write_text(
                '#include "routes.h"\n'
                'int main(void) {\n'
                '  struct oww_routes routes; int thresholds[OWW_MODELS];\n'
                '  oww_read_routes(&routes); oww_read_thresholds(thresholds);\n'
                '  unsigned supported=0;\n'
                '  for (unsigned i=0;i<OWW_MODELS;++i)\n'
                '    if (oww_phrase_supported(i)) supported|=1u<<i;\n'
                '  printf("%u %u\\n",oww_enabled_mask(),supported);\n'
                '  for (unsigned i=0;i<OWW_MODELS;++i)\n'
                '    printf("%s %s %d\\n",oww_label(i),routes.target[i],thresholds[i]);\n'
                '}\n'
            )
            reader = root / "reader"
            subprocess.run(
                ["cc", "-std=gnu11", "-I", headers, f'-DOWW_ROUTE_DIR="{root}"',
                 "-DLX06_OWW_EXTRA", "-DLX06_OWW_EXTRA_VERIFIERS", "-DLX06_OWW_ROM_ONLY",
                 "-DOWW_NIHAO",
                 source, "-o", reader], check=True
            )
            fresh = subprocess.check_output([reader], text=True).splitlines()
            self.assertEqual(fresh[0], "0 55")
            self.assertEqual([line.split()[1] for line in fresh[1:]], ["disabled"] * 6)
            (root / "openwakeword-routes").write_text("script:a.sh\nofficial\ndisabled\nscript:b.sh\n")
            (root / "openwakeword-thresholds").write_text("37\n42\n49\n56\n")
            standard = subprocess.check_output([reader], text=True).splitlines()
            self.assertEqual(standard, [
                "3 55", "nihao_xiaozhi script:a.sh 37", "hey_jarvis official 42",
                "hey_mycroft disabled 49", "hey_rhasspy script:b.sh 56",
                "hey_grok disabled 46", "haibao_haibao disabled 46",
            ])
            (root / "openwakeword-extra-routes").write_text("disabled\nscript:c.sh\n")
            (root / "openwakeword-extra-thresholds").write_text("51\n52\n")
            extra = subprocess.check_output([reader], text=True).splitlines()
            self.assertEqual(extra, [
                "35 55", *standard[1:5], "hey_grok disabled 51", "haibao_haibao script:c.sh 52",
            ])
