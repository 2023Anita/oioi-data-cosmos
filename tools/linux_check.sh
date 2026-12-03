#!/usr/bin/env bash
# 在没有 Xcode 的 Linux 上校验：
#   1) Core（纯 Foundation：模型、筛选、雷达、对比、指南、本地存储、布局、色板）+ 全部单元测试 编译并运行；
#   2) 全部 App Swift 源文件 swiftc -parse 语法检查（SwiftUI / SceneKit / UIKit 无法在 Linux 类型检查）。
# 用法：SWIFT_BIN=/path/to/swift/usr/bin app/tools/linux_check.sh
set -euo pipefail
APP="$(cd "$(dirname "$0")/.." && pwd)"
[ -n "${SWIFT_BIN:-}" ] && export PATH="$SWIFT_BIN:$PATH"
WORK="${TMPDIR:-/tmp}/datacosmos-linux-check"
rm -rf "$WORK"; mkdir -p "$WORK/Tests/DataCosmosTests" "$WORK/Tests/DataCosmos/Resources"
cp "$APP"/DataCosmosTests/*.swift "$WORK/Tests/DataCosmosTests/"
cp "$APP/DataCosmos/Resources/catalog.json" "$WORK/Tests/DataCosmos/Resources/"
# XCTest 在 Linux 上没有自动发现：从源码生成 XCTMain 入口
python3 - "$WORK/Tests/DataCosmosTests" > "$WORK/main.swift" <<'PY'
import re, sys, glob, os
cases = []
for f in sorted(glob.glob(os.path.join(sys.argv[1], "*.swift"))):
    src = open(f, encoding="utf-8").read()
    for m in re.finditer(r"final class (\w+): XCTestCase \{(.*?)\n\}\n", src, re.S):
        tests = re.findall(r"func (test\w+)\(\) (?:throws )?\{", m.group(2))
        cases.append((m.group(1), tests))
print("import XCTest")
for c, ts in cases:
    print(f"extension {c} {{ static var allTests: [(String, ({c}) -> () throws -> Void)] {{ [" +
          ", ".join(f'("{t}", {t})' for t in ts) + "] } }")
print("XCTMain([" + ", ".join(f"testCase({c}.allTests)" for c, _ in cases) + "])")
PY
echo "== compile Core + tests (warnings as errors)"
find "$APP/DataCosmos/Core" -name '*.swift' > "$WORK/files.txt"
ls "$WORK"/Tests/DataCosmosTests/*.swift >> "$WORK/files.txt"
echo "$WORK/main.swift" >> "$WORK/files.txt"
swiftc -module-name DataCosmosLinuxCheck -warnings-as-errors -enable-testing \
  $(cat "$WORK/files.txt" | tr '\n' ' ') -o "$WORK/run-tests" 2>&1 | grep -v "LOAD segment" || true
test -x "$WORK/run-tests"
echo "== run tests"
"$WORK/run-tests" 2>&1 | grep -E "error|failed|Executed|skipped" || true
"$WORK/run-tests" >/dev/null 2>&1 && echo "TESTS OK" || { echo "TESTS FAILED"; exit 1; }
echo "== swiftc -parse (all app sources)"
find "$APP/DataCosmos" -name '*.swift' -print0 | xargs -0 swiftc -parse
echo "parse OK: $(find "$APP/DataCosmos" -name '*.swift' | wc -l) files"
