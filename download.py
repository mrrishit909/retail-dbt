"""Step 1: download UCI "Online Retail II" and flatten its two Excel sheets into one CSV for DuckDB.

    ./venv/bin/python download.py

A UK online gift retailer's every invoice line, 1 Dec 2009 - 9 Dec 2011 (Chen, 2019; CC BY 4.0).
data/raw/ is not committed; this script fetches it again (~45 MB zip, ~2 min to convert).
"""
import csv
import io
import ssl
import urllib.request
import zipfile
from pathlib import Path

import openpyxl

URL = "https://archive.ics.uci.edu/static/public/502/online+retail+ii.zip"
RAW = Path(__file__).parent / "data" / "raw"
CTX = ssl.create_default_context(cafile="/etc/ssl/cert.pem")     # python.org builds ship without system certs


def main():
    RAW.mkdir(parents=True, exist_ok=True)
    zpath = RAW / "online_retail_ii.zip"
    if not zpath.exists():
        with urllib.request.urlopen(URL, context=CTX, timeout=300) as r:
            zpath.write_bytes(r.read())
    with zipfile.ZipFile(zpath) as z:
        name = next(n for n in z.namelist() if n.endswith(".xlsx"))
        book = openpyxl.load_workbook(io.BytesIO(z.read(name)), read_only=True)
    rows = 0
    with (RAW / "online_retail_ii.csv").open("w", newline="") as f:
        w = csv.writer(f)
        w.writerow(["invoice", "stock_code", "description", "quantity", "invoice_date", "price", "customer_id", "country", "sheet"])
        for sheet in book.worksheets:
            it = sheet.iter_rows(values_only=True)
            next(it)                                              # header
            for r in it:
                w.writerow([*r[:8], sheet.title])
                rows += 1
    print(f"{rows:,} invoice lines from {len(book.worksheets)} sheets -> {RAW / 'online_retail_ii.csv'}")


if __name__ == "__main__":
    main()
