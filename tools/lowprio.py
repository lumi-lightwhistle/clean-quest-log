"""Keeps this process, and every worker or check it starts, out of the way: at below-normal CPU priority, and on the last
third of the processor's threads only (8 of the user's 24: the slow cores a 13700KF has for background work; the user, 25 Dec
2026: the tests took all of them). Checks run by several sessions at once share that third, so they get slower, never wider.
CQL_PRIORITY=normal turns it off. Windows only; elsewhere only WORKERS holds them back."""
import os
import sys

THREADS = os.cpu_count() or 1
WORKERS = max(1, THREADS // 3)  # how many processes a tool may start side by side


def lower():
    if sys.platform != "win32" or os.environ.get("CQL_PRIORITY") == "normal":
        return
    try:
        import ctypes
        from ctypes import wintypes
        k = ctypes.WinDLL("kernel32")
        k.GetCurrentProcess.restype = wintypes.HANDLE  # 64-bit: the default int return truncates the handle
        me = k.GetCurrentProcess()
        k.SetPriorityClass.argtypes = [wintypes.HANDLE, wintypes.DWORD]
        k.SetPriorityClass(me, 0x4000)  # BELOW_NORMAL_PRIORITY_CLASS; children inherit it, and the threads below
        k.SetProcessAffinityMask.argtypes = [wintypes.HANDLE, ctypes.c_size_t]
        k.SetProcessAffinityMask(me, ((1 << WORKERS) - 1) << (THREADS - WORKERS))
    except Exception:
        pass
