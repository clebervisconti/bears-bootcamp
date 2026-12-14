"""Copy ServerStorage.PropTemplates out of a Studio-saved place into assets/props.

Library models are kept as Studio wrote them (unions included), minus
scripts, sounds and other runtime pieces we do not want from free models.
Usage: python3 -I tools/extract_props.py <saved.rbxlx> [Name ...]
"""
import copy, os, sys
import xml.etree.ElementTree as ET

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
src = sys.argv[1]
only = set(sys.argv[2:])
root = ET.parse(src).getroot()
shared = {s.get("md5"): s for s in root.iter("SharedString") if s.get("md5")}
DROP = {"Script", "LocalScript", "ModuleScript", "RemoteEvent", "RemoteFunction",
        "BindableEvent", "BindableFunction", "ScreenGui", "Sound", "Animation",
        "TouchTransmitter", "BodyPosition", "BodyGyro", "BodyVelocity"}

def name_of(item):
    for c in item.find("Properties"):
        if c.get("name") == "Name":
            return c.text

def strip(node):
    for child in list(node.findall("Item")):
        if child.get("class") in DROP:
            node.remove(child)
        else:
            strip(child)

ss = next(i for i in root.findall("Item") if i.get("class") == "ServerStorage")
folder = next(i for i in ss.findall("Item") if name_of(i) == "PropTemplates")
for item in folder.findall("Item"):
    n = name_of(item)
    if only and n not in only:
        continue
    it = copy.deepcopy(item)
    strip(it)
    used = {e.text.strip() for e in it.iter("SharedString") if e.text and e.text.strip()}
    out = ET.Element("roblox", {"version": "4"})
    out.append(it)
    if used:
        box = ET.SubElement(out, "SharedStrings")
        for k in sorted(used):
            if k in shared:
                box.append(copy.deepcopy(shared[k]))
    path = os.path.join(ROOT, "assets/props", n + ".rbxmx")
    ET.ElementTree(out).write(path, encoding="utf-8")
    print("wrote", path, sum(1 for _ in it.iter("Item")), "items")
