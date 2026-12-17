"""Runs this process, and every worker or check it starts, at below-normal CPU priority, so the checks never take
CPU from the game or anything else in use: they get what is spare, and run at full speed on an idle machine.
CQL_PRIORITY=normal turns it off. Windows only; elsewhere it does nothing."""
import os
import sys


def lower():
    if sys.platform != "win32" or os.environ.get("CQL_PRIORITY") == "normal":
        return
    try:
        import ctypes
        from ctypes import wintypes
        k = ctypes.WinDLL("kernel32")
        k.GetCurrentProcess.restype = wintypes.HANDLE  # 64-bit: the default int return truncates the handle
        k.SetPriorityClass.argtypes = [wintypes.HANDLE, wintypes.DWORD]
        k.SetPriorityClass(k.GetCurrentProcess(), 0x4000)  # BELOW_NORMAL_PRIORITY_CLASS; children inherit it
    except Exception:
        pass
