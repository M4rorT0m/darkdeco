#!/usr/bin/env python3
"""Run a program on a hidden Windows desktop, so its windows never appear on the user's
screen and can never take focus (e.g. kick them out of a fullscreen game).

The process is created on a separate desktop ("WinSta0\\darkdeco_render") that is never
switched to; its children (e.g. Godot's console wrapper starting the real exe) inherit it.
Output (stdout + stderr) is captured through a temp file.

As a module:  code, log = run_hidden([exe, arg, ...], timeout=180)
As a tool:    python tools/hidden_run.py [--timeout S] -- EXE ARG ...
"""
import ctypes
import ctypes.wintypes as wt
import msvcrt
import os
import subprocess
import sys
import tempfile

DESKTOP = "darkdeco_render"
GENERIC_ALL = 0x10000000
CREATE_NO_WINDOW = 0x08000000
STARTF_USESTDHANDLES = 0x00000100
WAIT_TIMEOUT = 0x00000102


class STARTUPINFOW(ctypes.Structure):
    _fields_ = [
        ("cb", wt.DWORD), ("lpReserved", wt.LPWSTR), ("lpDesktop", wt.LPWSTR), ("lpTitle", wt.LPWSTR),
        ("dwX", wt.DWORD), ("dwY", wt.DWORD), ("dwXSize", wt.DWORD), ("dwYSize", wt.DWORD),
        ("dwXCountChars", wt.DWORD), ("dwYCountChars", wt.DWORD), ("dwFillAttribute", wt.DWORD),
        ("dwFlags", wt.DWORD), ("wShowWindow", wt.WORD), ("cbReserved2", wt.WORD), ("lpReserved2", ctypes.c_void_p),
        ("hStdInput", wt.HANDLE), ("hStdOutput", wt.HANDLE), ("hStdError", wt.HANDLE),
    ]


class PROCESS_INFORMATION(ctypes.Structure):
    _fields_ = [("hProcess", wt.HANDLE), ("hThread", wt.HANDLE), ("dwProcessId", wt.DWORD), ("dwThreadId", wt.DWORD)]


_user32 = ctypes.WinDLL("user32", use_last_error=True)
_kernel32 = ctypes.WinDLL("kernel32", use_last_error=True)
_user32.CreateDesktopW.restype = wt.HANDLE
_user32.CreateDesktopW.argtypes = [wt.LPCWSTR, wt.LPCWSTR, ctypes.c_void_p, wt.DWORD, wt.DWORD, ctypes.c_void_p]
_user32.CloseDesktop.argtypes = [wt.HANDLE]
_kernel32.CreateProcessW.argtypes = [wt.LPCWSTR, wt.LPWSTR, ctypes.c_void_p, ctypes.c_void_p, wt.BOOL, wt.DWORD,
                                     ctypes.c_void_p, wt.LPCWSTR, ctypes.POINTER(STARTUPINFOW), ctypes.POINTER(PROCESS_INFORMATION)]
_kernel32.WaitForSingleObject.argtypes = [wt.HANDLE, wt.DWORD]
_kernel32.WaitForSingleObject.restype = wt.DWORD
_kernel32.GetExitCodeProcess.argtypes = [wt.HANDLE, ctypes.POINTER(wt.DWORD)]
_kernel32.CloseHandle.argtypes = [wt.HANDLE]


def run_hidden(cmd, timeout=180.0, cwd=None):
    """Run cmd (list) on the hidden desktop. Returns (exit code or "TIMEOUT", output text)."""
    hdesk = _user32.CreateDesktopW(DESKTOP, None, None, 0, GENERIC_ALL, None)   # opens it if it exists
    if not hdesk:
        raise OSError(ctypes.get_last_error(), "CreateDesktopW failed")
    out = tempfile.TemporaryFile()
    h_out = msvcrt.get_osfhandle(out.fileno())
    os.set_handle_inheritable(h_out, True)
    si = STARTUPINFOW()
    si.cb = ctypes.sizeof(STARTUPINFOW)
    si.lpDesktop = "WinSta0\\" + DESKTOP
    si.dwFlags = STARTF_USESTDHANDLES
    si.hStdOutput = h_out
    si.hStdError = h_out
    pi = PROCESS_INFORMATION()
    cmdline = ctypes.create_unicode_buffer(subprocess.list2cmdline([str(c) for c in cmd]))
    try:
        if not _kernel32.CreateProcessW(None, cmdline, None, None, True, CREATE_NO_WINDOW, None, cwd,
                                        ctypes.byref(si), ctypes.byref(pi)):
            raise OSError(ctypes.get_last_error(), "CreateProcessW failed")
        try:
            if _kernel32.WaitForSingleObject(pi.hProcess, int(timeout * 1000)) == WAIT_TIMEOUT:
                # kill the whole tree (the console wrapper starts the real exe as a child)
                subprocess.run(["taskkill", "/T", "/F", "/PID", str(pi.dwProcessId)], capture_output=True)
                _kernel32.WaitForSingleObject(pi.hProcess, 5000)
                code = "TIMEOUT"
            else:
                ec = wt.DWORD()
                _kernel32.GetExitCodeProcess(pi.hProcess, ctypes.byref(ec))
                code = ec.value
        finally:
            _kernel32.CloseHandle(pi.hThread)
            _kernel32.CloseHandle(pi.hProcess)
    finally:
        _user32.CloseDesktop(hdesk)
    out.seek(0)
    log = out.read().decode("utf-8", "replace")
    out.close()
    return code, log


if __name__ == "__main__":
    args = sys.argv[1:]
    timeout = 180.0
    if args[:1] == ["--timeout"]:
        timeout = float(args[1])
        args = args[2:]
    if args[:1] == ["--"]:
        args = args[1:]
    code, log = run_hidden(args, timeout)
    sys.stdout.write(log)
    print("exit=%s" % code)
    sys.exit(0 if code == 0 else 1)
