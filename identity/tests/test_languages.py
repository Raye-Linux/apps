# SPDX-License-Identifier: GPL-3.0-or-later
"""The names of the stock apps, the registry file type and the screen
sharing notifications come in all the languages Raye offers, and a desktop
entry carries each one for the session to pick."""
import json
import pathlib
import runpy
import sys
import unittest

ROOT = pathlib.Path(__file__).resolve().parent.parent
LANGUAGES = ["en", "fr", "de", "es", "hu", "it", "pt_BR", "ru", "uk"]


class TestLanguages(unittest.TestCase):
    def test_table(self):
        apps = json.loads((ROOT / "identity.json").read_text(encoding="utf-8"))["apps"]
        for desktop_id, app in apps.items():
            for key in ("name", "comment", "keywords"):
                if key in app:
                    with self.subTest(desktop_id, key=key):
                        self.assertEqual(sorted(app[key]), sorted(LANGUAGES))
                        self.assertTrue(all(app[key].values()))

    def test_entry(self):
        rewrite = runpy.run_path(str(ROOT / "raye-app-overrides"))["rewrite"]
        words = {code: "w-" + code for code in LANGUAGES}
        out = rewrite("[Desktop Entry]\nName=Konsole\n", {"name": words, "comment": words, "icon": "x"}, False)
        for code in LANGUAGES[1:]:
            self.assertIn("\nName[%s]=w-%s\n" % (code, code), out)
            self.assertIn("\nComment[%s]=w-%s\n" % (code, code), out)
        # Portuguese of Portugal reads the Brazilian words
        self.assertIn("\nName[pt]=w-pt_BR\n", out)
        self.assertIn("\nName=w-en\n", out)

    def test_data_files(self):
        portal = (ROOT.parent / "portal" / "data" / "xdg-desktop-portal-raye.notifyrc").read_text(encoding="utf-8")
        for line in portal.splitlines():
            key, _, _ = line.partition("=")
            if key.endswith("[fr]"):
                for code in LANGUAGES[1:]:
                    self.assertEqual(portal.count("\n%s[%s]=" % (key[:-4], code)), portal.count("\n%s=" % key[:-4]), code)
        mime = (ROOT.parent / "regedit" / "src" / "org.raye.regedit.mime.xml").read_text(encoding="utf-8")
        for code in LANGUAGES[1:]:
            self.assertIn('<comment xml:lang="%s">' % code, mime)


if __name__ == "__main__":
    sys.dont_write_bytecode = True
    unittest.main()
