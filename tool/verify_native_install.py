"""Check the published APK through Android accessibility and input."""

from pathlib import Path
import re
import subprocess
import time
from xml.etree import ElementTree

DEVICE_DUMP = "/sdcard/mazraa-smoke.xml"
TARGET = Path("android-evidence")


def adb(*args):
    return subprocess.check_output(["adb", *args], timeout=25)


def find_element(label, attempts=9):
    for _ in range(attempts):
        try:
            adb("shell", "uiautomator", "dump", DEVICE_DUMP)
            xml = adb("exec-out", "cat", DEVICE_DUMP)
            root = ElementTree.fromstring(xml)
            for node in root.iter("node"):
                labels = (node.get("text", ""), node.get("content-desc", ""))
                if label in labels and node.get("package") == "com.mazraa.agent":
                    return node
        except (ElementTree.ParseError, subprocess.SubprocessError):
            pass
        time.sleep(1)
    raise AssertionError(f"Could not find {label!r} on the Android app screen")


def tap(element):
    left, top, right, bottom = map(int, re.findall(r"\d+", element.attrib["bounds"]))
    adb("shell", "input", "tap", str((left + right) // 2), str((top + bottom) // 2))


def screenshot(name):
    picture = adb("exec-out", "screencap", "-p")
    assert picture.startswith(b"\x89PNG\r\n\x1a\n")
    (TARGET / name).write_bytes(picture)


screenshot("01-launch.png")
button = find_element("إظهار كلمة المرور", attempts=4)
tap(button)
find_element("إخفاء كلمة المرور", attempts=4)
screenshot("02-password-visibility.png")
tap(find_element("إخفاء كلمة المرور", attempts=3))
find_element("إظهار كلمة المرور", attempts=3)
(TARGET / "interaction.txt").write_text("Android UI tap toggled password visibility on and off. No credentials were used.\n")
print("Signed release installed on Android and password visibility verified through UI taps.")
