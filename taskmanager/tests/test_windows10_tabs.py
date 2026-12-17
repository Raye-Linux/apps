"""The Windows 10 look of Task Manager: tabs along the top, in the order
of the Windows 10 one, App history among them; the pane stays the
Windows 11 layout. One switch decides: Tokens.windows10 (org.raye.ui),
which follows rayeshellrc [Appearance] Look.
"""
import re
import unittest
from pathlib import Path

SRC = Path(__file__).resolve().parent.parent / "src"


class Windows10Tabs(unittest.TestCase):
    def setUp(self):
        self.main = (SRC / "Main.qml").read_text()

    def test_tab_bar_follows_the_one_switch(self):
        bar = re.search(r"\n(\s+)Row \{\n\s+id: tabBar\n(.*?)\n\1\}", self.main, re.S)
        self.assertIsNotNone(bar, "the tab bar of the Windows 10 look")
        self.assertIn("visible: Tokens.windows10", bar.group(2))
        # the pane is the Windows 11 layout only
        pane = re.search(r"// the navigation pane\n\s+ColumnLayout \{\n(.*?)\n", self.main, re.S)
        self.assertIn("visible: !Tokens.windows10", pane.group(1))

    def test_tabs_in_the_windows10_order(self):
        order = re.search(r"readonly property var tabOrder: \[(.*?)\]", self.main, re.S)
        self.assertIsNotNone(order)
        names = re.findall(r"root\.(\w+)", order.group(1))
        self.assertEqual(names, ["processesPage", "performancePage", "appHistoryPage", "startupPage",
                                 "usersPage", "detailsPage", "servicesPage"])

    def test_app_history_is_a_page_made_when_shown(self):
        self.assertRegex(self.main, r"readonly property int appHistoryPage: settingsPage \+ 1")
        loader = re.search(r"Loader \{\n\s+active: root\.page === root\.appHistoryPage\n(.*?)\n\s+\}", self.main, re.S)
        self.assertIsNotNone(loader)
        self.assertIn("AppHistoryPage {", loader.group(1))
        page = (SRC / "AppHistoryPage.qml").read_text()
        self.assertIn('sortColumn: "cputime"', page)
        self.assertIn("cpuTime", page)

    def test_app_history_is_in_the_binary(self):
        cmake = (SRC / "CMakeLists.txt").read_text()
        self.assertIn("AppHistoryPage.qml", cmake)


if __name__ == "__main__":
    unittest.main()
