#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# Each app at its smallest window, in German and in Russian: nothing the
# pages below say runs off the window, over other text or is cut short.
#   test_textfit.py <build folder> <probe library>
import locale
import os
import pathlib
import shutil
import subprocess
import sys
import tempfile

ROOT = pathlib.Path(__file__).resolve().parents[1]
STUB = ROOT / "tests/textfit"
SKIP = 77
LOCALES = {"de": "de_DE.UTF-8", "ru": "ru_RU.UTF-8"}
# the tooltip of Back, which the pointer rests on without a display
TOOLTIPS = ("Zurück", "Назад")

BUS = """<busconfig><type>session</type><listen>unix:tmpdir=/tmp</listen>
<policy context="default"><allow send_destination="*"/><allow eavesdrop="true"/><allow own="*"/></policy>
</busconfig>
"""


def pages(*names, show="true", wait=500):
    lines = []
    for name in names:
        lines += [f"eval {show.format(name)}", f"wait {wait}", f"check {name}"]
    return lines


def every(line):
    return True


# app: (script, which reports count, per page)
APPS = {
    "calendar": ([x for i, name in enumerate(("day", "week", "month", "agenda"))
                  for x in (f"eval prefs.view = {i}", "wait 800", f"check {name}")], {}),
    "clock": (["eval root.showPage(1)", "wait 900", "check alarms"], {}),
    "scan": (["check main"], {}),
    "controlpanel": (pages("security", "admin", show='root.go("{}")'), {}),
    "taskmanager": ([x for i, name in ((0, "processes"), (1, "performance"), (5, "services"), (6, "settings"))
                     for x in (f"eval root.page = {i}", "wait 1500", f"check {name}")],
                    # process names and figures are data, cut in any language
                    {"processes": lambda line: "CommandButton" in line or (line.startswith("OVERLAP") and "0%" not in line),
                     "performance": lambda line: "OFFWIN" in line or "CLIPPED" in line,
                     "services": lambda line: "HeaderCell" in line}),
}


def run(app, language, build, probe, theme, work):
    script, counts = APPS[app]
    home = work / f"{app}-{language}"
    (home / "run").mkdir(parents=True, mode=0o700)
    (home / "script").write_text("\n".join(["size 0 0", "wait 800"] + script + ["quit"]) + "\n")
    env = dict(os.environ, HOME=str(home), XDG_RUNTIME_DIR=str(home / "run"),
               XDG_CONFIG_HOME=str(home / "config"), XDG_DATA_HOME=str(work / "data"),
               XDG_DATA_DIRS=f"{work / 'data'}:/usr/share",
               LANGUAGE=language, LANG=LOCALES[language], LC_ALL=LOCALES[language],
               QT_QPA_PLATFORM="offscreen", QT_QUICK_BACKEND="software",
               QML_IMPORT_PATH=os.pathsep.join(filter(None, (theme, str(STUB)))),
               RAYE_PROBE=str(home / "script"), LD_PRELOAD=probe)
    done = subprocess.run(["dbus-run-session", f"--config-file={work / 'bus.conf'}", "--",
                           str(build / "bin" / f"raye-{app}")],
                          env=env, capture_output=True, text=True, timeout=120)
    problems = []
    if done.returncode or "SIZE " not in done.stdout:
        return [f"{app} {language}: did not run: {done.stderr[-2000:]}"]
    for line in done.stdout.splitlines():
        if line.startswith(("EVALERR", "NOWINDOW")):
            problems.append(f"{app} {language}: {line}")
        if not line.startswith(("FLAG ", "OVERLAP ")) or any(t in line for t in TOOLTIPS):
            continue
        page = line.split()[1]
        if counts.get(page, every)(line):
            problems.append(f"{app} {language}: {line}")
    return problems


def tooltip_problems():
    # a name the icon views cut is read whole under the pointer
    tile = (ROOT / "controlpanel/src/ItemTile.qml").read_text(encoding="utf-8")
    return [] if "name.truncated" in tile else ["ItemTile.qml: no tooltip for a name that is cut"]


def main():
    if tooltip_problems():
        print(*tooltip_problems(), sep="\n")
        return 1
    build, probe = pathlib.Path(sys.argv[1]), sys.argv[2]
    theme = os.environ.get("RAYE_THEME_QML_DIR", "")
    if not theme and not list(pathlib.Path("/usr/lib").glob("*/qt6/qml/org/raye/ui/qmldir")):
        print("skipped: no org.raye.ui module")
        return SKIP
    try:
        for name in LOCALES.values():
            locale.setlocale(locale.LC_ALL, name)
    except locale.Error:
        print("skipped: no German or Russian locale")
        return SKIP
    if not shutil.which("dbus-run-session"):
        print("skipped: no dbus-run-session")
        return SKIP
    with tempfile.TemporaryDirectory() as folder:
        work = pathlib.Path(folder)
        (work / "bus.conf").write_text(BUS)
        problems = []
        for language in LOCALES:
            messages = work / "data/locale" / language / "LC_MESSAGES"
            messages.mkdir(parents=True)
            for app in APPS:
                subprocess.run(["msgfmt", "-o", str(messages / f"raye-{app}.mo"),
                                str(ROOT / app / "po" / language / f"{app}.po")], check=True)
            for app in APPS:
                problems += run(app, language, build, probe, theme, work)
    for line in problems:
        print(line)
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
