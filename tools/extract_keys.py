#!/usr/bin/env python3
"""从 Swift 源码提取 String Catalog 键（zh-Hans 源语言）。
规则：UI 层（App/Design/Cosmos/Features）所有含中文的字符串字面量（排除 Text(verbatim:) 与注释）；
Core 层 titleKey / llmTitleKey / commercialTitleKey 等 `return "…"` 与 nameKey；外加目录里的星系名和专科名。
插值 \\(expr) 按表达式推断为 %lld（整数）或 %@（字符串）。"""
import re, glob, os, json, sys
APP = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CJK = re.compile(r'[\u3400-\u9fff\uff00-\uffef]')
INT_HINTS = ('count', '.no', 'rawValue', '+ 1', 'open', 'cn)', 'llm', 'galaxyNo', 'matched', 'records')

def placeholder(expr):
    e = expr.strip()
    # 整数插值：计数类变量名约定为 n / open / cn / llm，或表达式含 .count / .no / rawValue / + 1 / galaxyNo
    if e in ('n', 'open', 'cn', 'llm') or e.endswith('Count') or any(h in e for h in ('.count', '.no', 'rawValue', '+ 1', 'galaxyNo')):
        return '%lld'
    return '%@'

def _scan_string(src, i):
    """src[i] == '"'。返回 (内容, 结束位置)。正确跳过插值里的嵌套字符串。"""
    j, buf = i + 1, []
    while j < len(src):
        c = src[j]
        if c == '\\' and src.startswith('\\(', j):
            depth, k = 1, j + 2
            while k < len(src) and depth:
                if src[k] == '"':
                    _, k = _scan_string(src, k); continue
                depth += {'(': 1, ')': -1}.get(src[k], 0); k += 1
            buf.append(src[j:k]); j = k; continue
        if c == '\\':
            buf.append(src[j:j+2]); j += 2; continue
        if c == '"':
            return ''.join(buf), j + 1
        if c == '\n':
            return ''.join(buf), j
        buf.append(c); j += 1
    return ''.join(buf), j

def literals(src, core=False):
    src = re.sub(r'(?m)^\s*//[^\n]*', '', src)
    src = re.sub(r'/\*.*?\*/', '', src, flags=re.S)
    out, i = [], 0
    while i < len(src):
        if src.startswith('"""', i):
            i = src.index('"""', i + 3) + 3; continue
        if src[i] == '"':
            before = src[max(0, i-40):i]
            s, i = _scan_string(src, i)
            if re.search(r'verbatim:\s*$', before) or before.endswith('#'):
                continue
            if core and not re.search(r'(return|nameKey:)\s*$', before):
                continue
            out.append(s)
            continue
        if src.startswith('//', i):
            i = src.find('\n', i); i = len(src) if i < 0 else i; continue
        i += 1
    return out

def to_key(s):
    # 把 \(expr) 转为占位符；处理嵌套括号
    res, j = '', 0
    while j < len(s):
        if s.startswith('\\(', j):
            depth, k = 1, j + 2
            while k < len(s) and depth:
                depth += {'(': 1, ')': -1}.get(s[k], 0); k += 1
            res += placeholder(s[j+2:k-1]); j = k
        else:
            res += s[j]; j += 1
    return res.replace('\\n', '\n').replace('\\"', '"')

def collect():
    keys = set()
    for f in glob.glob(os.path.join(APP, 'DataCosmos', '**', '*.swift'), recursive=True):
        src = open(f, encoding='utf-8').read()
        core = '/Core/' in f
        if 'PlanetShaders' in f: continue
        for s in literals(src, core=core):
            if not CJK.search(s) or not re.search(r'[\u3400-\u9fff]', s): continue
            keys.add(to_key(s))
    cat = json.load(open(os.path.join(APP, 'DataCosmos', 'Resources', 'catalog.json'), encoding='utf-8'))
    for g in cat['galaxies']: keys.add(g['name_zh'])
    # 20 个专科（数据值即键）
    core_enum = open(os.path.join(APP, 'DataCosmos', 'Core', 'Model', 'Enums.swift'), encoding='utf-8').read()
    m = re.search(r'static let all: \[String\] = \[(.*?)\]', core_enum, re.S)
    keys.update(re.findall(r'"([^"]+)"', m.group(1)))
    return keys

if __name__ == '__main__':
    for k in sorted(collect()): print(repr(k))
