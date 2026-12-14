#!/usr/bin/env python3
"""Create a local, self-contained reference/capture review. No acceptance scoring."""
import argparse
import base64
import hashlib
import html
import json
import struct
from pathlib import Path

TARGET = (1440, 3088)

def image_info(root, name):
    path = (root / name).resolve()
    if not path.is_relative_to(root.resolve()):
        raise ValueError("Image path escapes input directory")
    if not path.is_file():
        return None
    data = path.read_bytes()
    if data[:8] != b'\x89PNG\r\n\x1a\n' or len(data) < 24 or data[12:16] != b'IHDR':
        raise ValueError(f"Not a PNG: {name}")
    size = struct.unpack(">II", data[16:24])
    return {"file": name, "width": size[0], "height": size[1],
            "sha256": hashlib.sha256(data).hexdigest(),
            "uri": "data:image/png;base64," + base64.b64encode(data).decode("ascii")}

def display(info, label):
    if info is None:
        return f"<figure><figcaption>{label}: missing</figcaption></figure>"
    return (f'<figure><figcaption>{label}: {info["width"]} × {info["height"]}</figcaption>'
            f'<img alt="{label}" src="{info["uri"]}" loading="lazy"></figure>')

def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--references", type=Path, required=True)
    p.add_argument("--captures", type=Path, required=True)
    p.add_argument("--manifest", type=Path, default=Path("docs/visual-reference-map.json"))
    p.add_argument("--output", type=Path, required=True)
    args = p.parse_args()
    manifest = json.loads(args.manifest.read_text(encoding="utf-8"))
    if manifest.get("schema") != 1:
        raise ValueError("Unsupported manifest schema")
    rows, sections = [], []
    for pair in manifest["pairs"]:
        ref = image_info(args.references, pair["reference"])
        cap = image_info(args.captures, pair["capture"])
        status = ("missing_reference" if ref is None else "missing_capture" if cap is None
                  else "wrong_capture_size" if (cap["width"], cap["height"]) != TARGET
                  else "manual_review_required")
        clean = lambda x: {k:v for k,v in x.items() if k != "uri"} if x else None
        rows.append({"plan":pair["plan"],"title":pair["title"],"reference":clean(ref),
                     "capture":clean(cap),"status":status})
        title = html.escape(pair["plan"]+" — "+pair["title"])
        sections.append(f"<section><h2>{title}</h2><p>{status}</p><div class='pair'>"
                        + display(ref, "Candidate reference") + display(cap, "Flutter capture") + "</div></section>")
    args.output.mkdir(parents=True, exist_ok=True)
    report = {"target": list(TARGET), "pairs": rows, "visual_acceptance": "not_evaluated"}
    (args.output / "report.json").write_text(json.dumps(report, ensure_ascii=False, indent=2), encoding="utf-8")
    page = """<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Mazraa visual review</title><style>body{font:16px system-ui,sans-serif;background:#f7f8f6;color:#18251e;margin:20px auto;max-width:1100px;padding:0 12px}section{background:white;border:1px solid #d6dbd6;border-radius:12px;padding:16px;margin:16px 0}.pair{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:12px}figure{margin:0}img{width:100%;height:auto;display:block}figcaption{margin:8px 0}h1,h2{color:#1f6e43}</style>
<h1>Mazraa — visual review</h1><p>Candidate designs versus synthetic Flutter captures. Dimensions are checked; human approval is still required. Different data and device chrome are not scored as pixel errors.</p>"""
    (args.output / "index.html").write_text(page + "".join(sections) + "</html>", encoding="utf-8")
    print(json.dumps({"pairs":len(rows),"ready_for_review":sum(x["status"]=="manual_review_required" for x in rows)},ensure_ascii=False))

if __name__ == "__main__":
    main()
