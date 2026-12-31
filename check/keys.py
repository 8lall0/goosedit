#!/usr/bin/env python3
"""keys.py TITLE EVENT...: sends keys and clicks to the window whose title holds
TITLE, or that process #NUMBER made, and to no other. An event is a key's X11 name with the modifiers before
it (ctrl+shift+Left), type:TEXT (what the keyboard has a key for), click:X,Y, menu:X,Y (the right button), move:X,Y, button:N,
drag:X,Y, up, wait:SECONDS, or id, which prints the window's number."""
import ctypes as C, os, sys, time
X = C.CDLL('libX11.so.6')
X.XOpenDisplay.restype = C.c_void_p
for f in ('XDefaultRootWindow', 'XStringToKeysym'): getattr(X, f).restype = C.c_ulong
X.XFetchName.argtypes = [C.c_void_p, C.c_ulong, C.POINTER(C.c_char_p)]
X.XQueryTree.argtypes = [C.c_void_p, C.c_ulong] + [C.c_void_p] * 4
X.XKeysymToKeycode.argtypes = [C.c_void_p, C.c_ulong]
X.XSendEvent.argtypes = [C.c_void_p, C.c_ulong, C.c_int, C.c_long, C.c_void_p]
X.XkbKeycodeToKeysym.restype = C.c_ulong; X.XkbKeycodeToKeysym.argtypes = [C.c_void_p, C.c_ubyte, C.c_int, C.c_int]
for f in ('XSync', 'XDefaultRootWindow'): getattr(X, f).argtypes = [C.c_void_p] + [C.c_int] * (f == 'XSync')
class Ev(C.Structure):
    _fields_ = [('type', C.c_int), ('serial', C.c_ulong), ('sent', C.c_int), ('dpy', C.c_void_p), ('win', C.c_ulong), ('root', C.c_ulong),
                ('sub', C.c_ulong), ('time', C.c_ulong), ('x', C.c_int), ('y', C.c_int), ('xr', C.c_int), ('yr', C.c_int),
                ('state', C.c_uint), ('code', C.c_uint), ('same', C.c_int), ('pad', C.c_long * 24)]
gone = C.CFUNCTYPE(C.c_int, C.c_void_p, C.c_void_p)(lambda d, e: 0); X.XSetErrorHandler(gone)  # other windows close meanwhile
d = X.XOpenDisplay(None); root = X.XDefaultRootWindow(d)
X.XInternAtom.restype = C.c_ulong; X.XInternAtom.argtypes = [C.c_void_p, C.c_char_p, C.c_int]
X.XGetWindowProperty.argtypes = [C.c_void_p, C.c_ulong, C.c_ulong, C.c_long, C.c_long, C.c_int, C.c_ulong] + [C.c_void_p] * 5
PID = X.XInternAtom(d, b'_NET_WM_PID', 0)
def pid(w):
    t, f, n, left, p = C.c_ulong(), C.c_int(), C.c_ulong(), C.c_ulong(), C.POINTER(C.c_ulong)()
    X.XGetWindowProperty(d, w, PID, 0, 1, 0, 6, C.byref(t), C.byref(f), C.byref(n), C.byref(left), C.byref(p))
    return p[0] if n.value else 0
def find(w):
    if sys.argv[1] == '#%d' % pid(w): return w
    n = C.c_char_p()
    if X.XFetchName(d, w, C.byref(n)) and sys.argv[1].encode() in (n.value or b''): return w
    r, p, ks, cnt = C.c_ulong(), C.c_ulong(), C.POINTER(C.c_ulong)(), C.c_uint()
    X.XQueryTree(d, w, C.byref(r), C.byref(p), C.byref(ks), C.byref(cnt))
    for i in range(cnt.value):
        f = find(ks[i])
        if f: return f
w = find(root) or sys.exit('no such window')
def send(kind, code, state=0, x=0, y=0):
    e = Ev(type=kind, dpy=d, win=w, root=root, x=x, y=y, state=state, code=code, same=1)
    X.XSendEvent(d, w, 0, 0, C.byref(e)); X.XSync(d, 0)
def key(name):
    *mods, k = name.split('+')
    state = sum({'shift': 1, 'ctrl': 4, 'alt': 8, 'altgr': 128}[m] for m in mods)
    send(2, X.XKeysymToKeycode(d, X.XStringToKeysym(k.encode())), state)
for a in sys.argv[2:]:
    v = a.split(':', 1)[-1]
    if a == 'id': print(w)
    elif a.startswith('type:'):
        for c in v:
            code = X.XKeysymToKeycode(d, ord(c))
            level = next(i for i in range(4) if X.XkbKeycodeToKeysym(d, code, 0, i) == ord(c))
            send(2, code, (0, 1, 128, 129)[level])
    elif a.startswith('move:'): x, y = map(int, v.split(',')); send(6, 0, 0, x, y)
    elif a.startswith('shift+menu:'): x, y = map(int, v.split(',')); send(4, 3, 1, x, y)
    elif a.startswith('menu:'): x, y = map(int, v.split(',')); send(4, 3, 0, x, y)
    elif a.startswith('click:'): x, y = map(int, v.split(',')); send(4, 1, 0, x, y)
    elif a.startswith('middle:'): x, y = map(int, v.split(',')); send(4, 2, 0, x, y)
    elif a.startswith('button:'): send(4, int(v), 0, 600, 300)  # 4 to 7: the wheel
    elif a.startswith('drag:'): x, y = map(int, v.split(',')); send(6, 0, 0x100, x, y)
    elif a == 'up': send(5, 1)
    elif a.startswith('wait:'): time.sleep(float(v) * float(os.environ.get('GOOSEDIT_SLOW', 1)))
    else: key(a)
