"""Bring a just-launched program's window to the front (Windows only; elsewhere a no-op).

Windows refuses SetForegroundWindow from a background process (here: the editor's server, while the browser
has focus), so a new Godot window opens behind the browser. A synthetic Alt key press lifts that lock: the
usual workaround. The window is looked for in the launched process and its children, because Godot's
`_console.exe` starts the real `Godot_*.exe` as a child.
"""
from __future__ import annotations

import sys
import threading
import time


def bring_to_front_later(pid: int, timeout_s: float = 30.0) -> None:
    """Wait (in a background thread) for `pid`'s first visible window, then put it in front."""
    if sys.platform != "win32":
        return
    threading.Thread(target=_wait_and_raise, args=(pid, timeout_s), daemon=True).start()


def _wait_and_raise(pid: int, timeout_s: float) -> None:
    try:
        end = time.monotonic() + timeout_s
        while time.monotonic() < end:
            hwnd = _window_of(_family(pid))
            if hwnd:
                time.sleep(0.3)  # let it finish showing
                _raise(hwnd)
                return
            time.sleep(0.25)
    except OSError:
        pass  # never let this break the editor


def _family(pid: int) -> set[int]:
    """pid and all its descendants."""
    import ctypes
    from ctypes import wintypes

    class PROCESSENTRY32W(ctypes.Structure):
        _fields_ = [("dwSize", wintypes.DWORD), ("cntUsage", wintypes.DWORD), ("th32ProcessID", wintypes.DWORD),
                    ("th32DefaultHeapID", ctypes.c_size_t), ("th32ModuleID", wintypes.DWORD),
                    ("cntThreads", wintypes.DWORD), ("th32ParentProcessID", wintypes.DWORD),
                    ("pcPriClassBase", ctypes.c_long), ("dwFlags", wintypes.DWORD),
                    ("szExeFile", ctypes.c_wchar * 260)]

    k32 = ctypes.WinDLL("kernel32", use_last_error=True)
    k32.CreateToolhelp32Snapshot.restype = wintypes.HANDLE
    snap = k32.CreateToolhelp32Snapshot(0x2, 0)  # TH32CS_SNAPPROCESS
    if snap in (None, wintypes.HANDLE(-1).value):
        return {pid}
    parents: dict[int, int] = {}
    try:
        e = PROCESSENTRY32W()
        e.dwSize = ctypes.sizeof(e)
        ok = k32.Process32FirstW(snap, ctypes.byref(e))
        while ok:
            parents[e.th32ProcessID] = e.th32ParentProcessID
            ok = k32.Process32NextW(snap, ctypes.byref(e))
    finally:
        k32.CloseHandle(snap)
    family = {pid}
    grew = True
    while grew:
        grew = False
        for child, parent in parents.items():
            if parent in family and child not in family:
                family.add(child)
                grew = True
    return family


def _window_of(pids: set[int]) -> int | None:
    """The first visible, titled top-level window owned by one of `pids`."""
    import ctypes
    from ctypes import wintypes

    user32 = ctypes.WinDLL("user32", use_last_error=True)
    found: list[int] = []

    @ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)
    def each(hwnd, _):
        if not user32.IsWindowVisible(hwnd) or user32.GetWindowTextLengthW(hwnd) == 0:
            return True
        owner = wintypes.DWORD()
        user32.GetWindowThreadProcessId(hwnd, ctypes.byref(owner))
        if owner.value in pids and user32.GetWindow(hwnd, 4) == 0:  # GW_OWNER: skip owned popups
            found.append(hwnd)
            return False
        return True

    user32.EnumWindows(each, 0)
    return found[0] if found else None


def _raise(hwnd: int) -> None:
    import ctypes

    user32 = ctypes.WinDLL("user32", use_last_error=True)
    VK_MENU, KEYEVENTF_KEYUP, SW_RESTORE = 0x12, 0x2, 9
    if user32.IsIconic(hwnd):
        user32.ShowWindow(hwnd, SW_RESTORE)
    user32.keybd_event(VK_MENU, 0, 0, 0)
    user32.keybd_event(VK_MENU, 0, KEYEVENTF_KEYUP, 0)
    user32.SetForegroundWindow(hwnd)
    user32.BringWindowToTop(hwnd)
