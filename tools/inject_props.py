"""After `rojo build`, swap the PropTemplates items for the original XML.

Rojo 7.4 drops union meshes (NetAssetRef), so library models with unions
render empty. This copies each assets/props/*.rbxmx item into the built
place as is and adds the shared strings it needs from the backup source.
Run it after every rojo build (rojo leaves PropTemplates empty):
  python3 -I tools/inject_props.py bears-bootcamp.rbxlx
"""
import re, sys, glob, os
import xml.etree.ElementTree as ET

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
place = sys.argv[1]
tree = ET.parse(place)
root = tree.getroot()

def name_of(item):
    for p in item.find("Properties"):
        if p.get("name") == "Name":
            return p.text
    return None

folder = None
for item in root.iter("Item"):
    if item.get("class") == "Folder" and name_of(item) == "PropTemplates":
        folder = item
        break
if folder is None:
    sys.exit("PropTemplates folder not found")

shared = root.find("SharedStrings")
if shared is None:
    shared = ET.SubElement(root, "SharedStrings")
have = {s.get("md5") for s in shared}

for path in sorted(glob.glob(os.path.join(ROOT, "assets/props/*.rbxmx"))):
    name = os.path.splitext(os.path.basename(path))[0]
    src = ET.parse(path).getroot()
    new = src.find("Item")
    for p in new.find("Properties"):
        if p.get("name") == "Name":
            p.text = name
    for i, old in enumerate(list(folder)):
        if old.tag == "Item" and name_of(old) == name:
            folder.remove(old)
            folder.insert(i, new)
            break
    else:
        folder.append(new)
    sstrings = src.find("SharedStrings")
    if sstrings is not None:
        for s in sstrings:
            if s.get("md5") not in have:
                shared.append(s)
                have.add(s.get("md5"))
    print("injected", name)

tree.write(place, encoding="utf-8", xml_declaration=False)
