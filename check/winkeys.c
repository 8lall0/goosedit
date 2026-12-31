// winkeys.exe EVENT...: as keys.py, for the one goosedit window of this Windows
// (or wine), and size:W,H and small:1 or small:0; without the keyboard being taken: its thread is told which keys
// are held, and the messages are posted.
#define UNICODE
#include <windows.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static HWND win;
static void hold(int mods) { // 1 shift, 2 ctrl, 4 alt, as VkKeyScan has them
    BYTE s[256] = {0};
    if (mods & 1) s[VK_SHIFT] = s[VK_LSHIFT] = 0x80;
    if (mods & 2) s[VK_CONTROL] = s[VK_LCONTROL] = 0x80;
    if (mods & 4) s[VK_MENU] = s[VK_LMENU] = 0x80;
    SetKeyboardState(s);
}
static void post(UINT m, WPARAM w, LPARAM l, int mods) { hold(mods); PostMessageW(win, m, w, l); Sleep(25); hold(0); }
static void key(int vk, int mods) {
    int more = (vk >= VK_PRIOR && vk <= VK_DOWN) || vk == VK_DELETE;
    LPARAM l = 1 | (LPARAM)MapVirtualKeyW(vk, 0) << 16 | (LPARAM)more << 24;
    post((mods & 6) == 4 ? WM_SYSKEYDOWN : WM_KEYDOWN, vk, l, mods);
}
static void ch(int c, int mods) {
    SHORT k = VkKeyScanW(c);
    // no key has it, or AltGr, which wine's keyboard does not follow: as an input method gives it
    if (k == -1 || (k >> 8 & 6) == 6) { post(WM_CHAR, c, 0, 0); return; }
    int m = k >> 8 & 7;
    key(k & 255, mods | m);
}
static struct { const char *name; int vk; } names[] = {
    {"Return", VK_RETURN}, {"Escape", VK_ESCAPE}, {"Tab", VK_TAB}, {"BackSpace", VK_BACK}, {"Delete", VK_DELETE},
    {"Home", VK_HOME}, {"End", VK_END}, {"Left", VK_LEFT}, {"Right", VK_RIGHT}, {"Up", VK_UP}, {"Down", VK_DOWN},
    {"Prior", VK_PRIOR}, {"Next", VK_NEXT}};
static struct { const char *name; char c; } signs[] = {{"comma", ','}, {"plus", '+'}, {"minus", '-'}, {"backslash", '\\'}, {"slash", '/'},
    {"bracketleft", '['}, {"bracketright", ']'}, {"period", '.'}, {"space", ' '}};
static void named(char *a) {
    int mods = 0;
    for (char *p; (p = strchr(a, '+')); a = p + 1)
        mods |= !strncmp(a, "shift", 5) ? 1 : !strncmp(a, "ctrl", 4) ? 2 : 4;
    for (int i = 0; i < sizeof names / sizeof *names; i++) if (!strcmp(a, names[i].name)) { key(names[i].vk, mods); return; }
    for (int i = 0; i < sizeof signs / sizeof *signs; i++) if (!strcmp(a, signs[i].name)) { ch(signs[i].c, mods); return; }
    if (a[0] == 'F' && a[1]) { key(VK_F1 - 1 + atoi(a + 1), mods); return; }
    if (a[1]) { printf("no key %s\n", a); exit(1); }
    ch(a[0], mods);
}
int main(int n, char **v) {
    double slow = getenv("GOOSEDIT_SLOW") ? atof(getenv("GOOSEDIT_SLOW")) : 1;
    for (int i = 0; i < 100 && !(win = FindWindowW(L"goosedit", NULL)); i++) Sleep(50);
    if (!win) { printf("no such window\n"); return 1; }
    MSG m; PeekMessageW(&m, 0, 0, 0, 0); // a queue, to be attached
    if (!AttachThreadInput(GetCurrentThreadId(), GetWindowThreadProcessId(win, NULL), TRUE)) { printf("not attached\n"); return 1; }
    for (int i = 1; i < n; i++) {
        char *a = v[i], *c = strchr(a, ':'); int x = 0, y = 0;
        if (c) sscanf(c + 1, "%d,%d", &x, &y);
        LPARAM at = MAKELPARAM(x, y);
        if (!c) { if (!strcmp(a, "up")) post(WM_LBUTTONUP, 0, 0, 0); else named(a); }
        else if (!strncmp(a, "type:", 5)) for (char *p = c + 1; *p; p++) ch(*p, 0);
        else if (!strncmp(a, "wait:", 5)) Sleep((DWORD)(atof(c + 1) * slow * 1000));
        else if (!strncmp(a, "click:", 6)) post(WM_LBUTTONDOWN, 1, at, 0);
        else if (!strncmp(a, "menu:", 5)) post(WM_RBUTTONDOWN, 2, at, 0);
        else if (!strncmp(a, "shift+menu:", 11)) post(WM_RBUTTONDOWN, 2, at, 1);
        else if (!strncmp(a, "middle:", 7)) post(WM_MBUTTONDOWN, 16, at, 0);
        else if (!strncmp(a, "move:", 5) || !strncmp(a, "drag:", 5)) post(WM_MOUSEMOVE, 0, at, 0);
        else if (!strncmp(a, "size:", 5)) SetWindowPos(win, 0, 0, 0, x, y, SWP_NOMOVE | SWP_NOZORDER | SWP_NOACTIVATE);
        else if (!strncmp(a, "small:", 6)) ShowWindow(win, x ? SW_SHOWMINNOACTIVE : SW_SHOWNOACTIVATE); // to the task bar and back
        else { printf("no event %s\n", a); return 1; }
    }
    return 0;
}
