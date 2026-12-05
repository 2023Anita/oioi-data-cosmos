#!/usr/bin/env python3
"""OiOi 数据星图 · 每月链接检查：catalog.json 里每个库的官网与来源链接。
只读检查，不改任何文件；输出 Markdown 报告（失效 / 需人工确认的链接），供维护者据此复核目录。
用法：python3 tools/link_check.py [--out report.md] [--limit N]
作者 Lixin Yin · MIT License"""
import argparse, concurrent.futures as cf, json, os, ssl, sys, urllib.request, urllib.error

HERE = os.path.dirname(os.path.abspath(__file__))
CATALOG = os.path.join(HERE, "..", "DataCosmos", "Resources", "catalog.json")
UA = "Mozilla/5.0 (OiOi Data Cosmos link check; +https://2023anita.github.io/oioi-data-cosmos)"
CTX = ssl.create_default_context()


def check(url):
    for method in ("HEAD", "GET"):
        try:
            req = urllib.request.Request(url, method=method, headers={"User-Agent": UA})
            with urllib.request.urlopen(req, timeout=20, context=CTX) as r:
                return url, r.status, None
        except urllib.error.HTTPError as e:
            if method == "HEAD" and e.code in (403, 405, 400, 501):
                continue
            return url, e.code, None
        except Exception as e:  # 超时、DNS、TLS
            if method == "HEAD":
                continue
            return url, None, type(e).__name__
    return url, None, "unknown"


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default="link_report.md")
    ap.add_argument("--limit", type=int, default=0)
    a = ap.parse_args(argv)
    ds = json.load(open(CATALOG, encoding="utf-8"))["datasets"]
    owners = {}
    for d in ds:
        for u in [d.get("homepage")] + (d.get("sources") or []):
            if isinstance(u, str) and u.startswith("http"):
                owners.setdefault(u, set()).add(d["id"])
    urls = sorted(owners)[: a.limit or None]
    with cf.ThreadPoolExecutor(16) as ex:
        res = list(ex.map(check, urls))
    dead = [(u, s, e) for u, s, e in res if s in (404, 410) or (s is None and e not in ("unknown",))]
    soft = [(u, s, e) for u, s, e in res if (s is not None and s >= 400 and s not in (404, 410)) or e == "unknown"]
    lines = [f"# 链接检查报告", "", f"共 {len(urls)} 个链接；疑似失效 {len(dead)}；需人工确认（403/5xx 等，常见于防爬）{len(soft)}。", ""]
    for title, rows in (("疑似失效（404/410/连不上）", dead), ("需人工确认", soft)):
        lines += [f"## {title}", ""] + [f"- {u} → {s or e} · 涉及：{', '.join(sorted(owners[u]))}" for u, s, e in rows] + [""]
    open(a.out, "w", encoding="utf-8").write("\n".join(lines))
    print("\n".join(lines[:4]))
    return 0


if __name__ == "__main__":
    sys.exit(main())
