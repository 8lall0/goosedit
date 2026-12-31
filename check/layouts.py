#!/usr/bin/env python3
"""layouts.py HEADERS: compares the struct layouts in gpu/gpu.hk with Vulkan's
headers (the include directory of github.com/KhronosGroup/Vulkan-Headers)."""
import re, subprocess, sys, tempfile, os
src = ''.join(open(os.path.join(os.path.dirname(__file__), '..', f)).read() for f in ('gpu/gpu.hk', 'gpu/gpu_linux.hk', 'gpu/gpu_windows.hk'))
inc = sys.argv[1]
used = dict((n, l) for n, l in re.findall(r'\.rec\("(Vk\w+)", "(\w+)"', src))
text = ''.join(open(f'{inc}/vulkan/{f}').read() for f in ('vulkan_core.h', 'vulkan_xcb.h', 'vulkan_win32.h'))
defs = {n: b for n, b in re.findall(r'typedef struct (\w+) \{(.*?)\} \w+;', text, re.S)}
def leaves(name, pre=''):
    out = []
    for t, star, f, arr in re.findall(r'(\w+)\s*(\*[\s\w*]*?)?\s*(\w+)(\[\w+\])?;', re.sub(r'\bconst\b|\bstruct\b', '', defs[name])):
        if not star and t in defs: out += leaves(t, pre + f + '.')
        elif not star and t == 'VkClearValue': out += [pre + f + f'.color.float32[{i}]' for i in range(4)]
        elif arr: out += [pre + f + f'[{i}]' for i in range(4)]
        else: out.append(pre + f)
    return out
c = '#define VK_USE_PLATFORM_XCB_KHR\n#define VK_USE_PLATFORM_WIN32_KHR\n#include <vulkan/vulkan.h>\n#include <stdio.h>\n#include <stddef.h>\nint main(){\n'
for n in used:
    fs = leaves(n)
    c += f'printf("{n} %zu", sizeof({n}));' + ''.join(f'printf(" %zu:%zu", offsetof({n},{f}), sizeof((({n}*)0)->{f}));' for f in fs) + 'puts("");\n'
with tempfile.TemporaryDirectory() as d:
    open(d + '/a.c', 'w').write(c + '}')
    open(d + '/windows.h', 'w').write('typedef void *HINSTANCE, *HWND, *HMONITOR, *HANDLE; typedef unsigned long DWORD; typedef const unsigned short *LPCWSTR; typedef struct SECURITY_ATTRIBUTES SECURITY_ATTRIBUTES;')  # all that Vulkan's header needs of it
    subprocess.check_call(['cc', '-I', d, '-I', inc, d + '/a.c', '-o', d + '/a'])
    lines = subprocess.check_output([d + '/a'], text=True).splitlines()
bad = 0
for l in lines:
    n, size, *fields = l.split()
    at, got = 0, []
    for ch in used[n]:
        s = 8 if ch == 'p' else 4
        at = (at + s - 1) // s * s
        got.append(f'{at}:{s}'); at += s
    if 'p' in used[n]: at = (at + 7) // 8 * 8
    k = at // int(size)
    if at % int(size) or got[:len(fields)] != fields or len(got) != k * len(fields):
        bad += 1; print('BAD', n, used[n], 'C:', size, fields, 'here:', at, got)
print(len(lines), 'structs,', bad, 'wrong'); sys.exit(bad != 0)
