"""Task Manager in the looks with tabs along the top (Tokens.tabsOnTop of
org.raye.ui, from the look's own file): the order of the Windows 10 one,
with App history in that look; the pane stays Raye's own layout.
"""
import re
import unittest
from pathlib import Path

SRC = Path(__file__).resolve().parent.parent / "src"


class Windows10Tabs(unittest.TestCase):
    def setUp(self):
        self.main = (SRC / "Main.qml").read_text()

    def test_tabs_and_pane_follow_the_one_switch(self):
        bar = re.search(r"\n(\s+)TabStrip \{\n(.*?)\n\1\}", self.main, re.S)
        self.assertIsNotNone(bar, "the tabs along the top")
        self.assertIn("visible: Tokens.tabsOnTop", bar.group(2))
        # the pane is for the looks without tabs
        pane = re.search(r"// the navigation pane\n\s+ColumnLayout \{\n(.*?)\n", self.main, re.S)
        self.assertIn("visible: !Tokens.tabsOnTop", pane.group(1))

    def test_tabs_in_the_windows10_order(self):
        order = re.search(r"readonly property var tabOrder: \[(.*?)\]", self.main, re.S)
        self.assertIsNotNone(order)
        names = re.findall(r"root\.(\w+)", order.group(1))
        self.assertEqual(names, ["processesPage", "performancePage", "appHistoryPage", "startupPage",
                                 "usersPage", "detailsPage", "servicesPage", "settingsPage"])
        # App history belongs to the Windows 10 look alone
        self.assertIn(".filter(page => page !== root.appHistoryPage || Tokens.windows10)", self.main)

    def test_the_totals_are_at_the_bottom_or_in_the_headings_never_both(self):
        self.assertIn("StatusLine {", self.main)
        heading = (SRC / "HeaderCell.qml").read_text()
        self.assertIn('totalShown: total !== "" && Tokens.statusHeight === 0', heading)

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

    def test_fewer_details_is_in_that_look_alone(self):
        self.assertIn("readonly property bool compact: Tokens.windows10 && prefs.fewerDetails", self.main)
        bar = re.search(r"Loader \{\n\s+active: Tokens\.windows10\n(.*?)\n        \}", self.main, re.S)
        self.assertIsNotNone(bar)
        self.assertIn("DetailsBar {", bar.group(1))
        # it starts with the full window
        self.assertIn("property bool fewerDetails: false", self.main)
        # the small list has the apps alone, from the model and not hidden rows
        self.assertIn("appsOnly: page.compact", (SRC / "ProcessesPage.qml").read_text())


if __name__ == "__main__":
    unittest.main()
