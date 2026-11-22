"""Run a child process tree under a hard memory cap (Windows Job Object) with a free-RAM watchdog.

Why: a mesh worker that outgrew RAM once drove Windows into page-file thrash and froze the machine.
With the cap, allocations beyond the limit fail inside the worker; the watchdog additionally kills the
whole tree if system RAM runs low anyway (e.g. GPU memory spilling into shared system memory, which
is not charged to the job) or if the worker exceeds its time limit.
"""
from __future__ import annotations

import ctypes
import subprocess
import time
from ctypes import wintypes as wt
from dataclasses import dataclass

_k32 = ctypes.WinDLL("kernel32", use_last_error=True)

_JOB_EXTENDED_LIMIT_INFO = 9
_LIMIT_JOB_MEMORY = 0x00000200
_LIMIT_KILL_ON_JOB_CLOSE = 0x00002000
GB = 1024 ** 3


class _IoCounters(ctypes.Structure):
    _fields_ = [(n, ctypes.c_ulonglong) for n in (
        "ReadOperationCount", "WriteOperationCount", "OtherOperationCount",
        "ReadTransferCount", "WriteTransferCount", "OtherTransferCount")]


class _BasicLimits(ctypes.Structure):
    _fields_ = [
        ("PerProcessUserTimeLimit", ctypes.c_longlong),
        ("PerJobUserTimeLimit", ctypes.c_longlong),
        ("LimitFlags", wt.DWORD),
        ("MinimumWorkingSetSize", ctypes.c_size_t),
        ("MaximumWorkingSetSize", ctypes.c_size_t),
        ("ActiveProcessLimit", wt.DWORD),
        ("Affinity", ctypes.c_size_t),
        ("PriorityClass", wt.DWORD),
        ("SchedulingClass", wt.DWORD),
    ]


class _ExtendedLimits(ctypes.Structure):
    _fields_ = [
        ("BasicLimitInformation", _BasicLimits),
        ("IoInfo", _IoCounters),
        ("ProcessMemoryLimit", ctypes.c_size_t),
        ("JobMemoryLimit", ctypes.c_size_t),
        ("PeakProcessMemoryUsed", ctypes.c_size_t),
        ("PeakJobMemoryUsed", ctypes.c_size_t),
    ]


class _MemoryStatus(ctypes.Structure):
    _fields_ = [("dwLength", wt.DWORD), ("dwMemoryLoad", wt.DWORD)] + [(n, ctypes.c_ulonglong) for n in (
        "ullTotalPhys", "ullAvailPhys", "ullTotalPageFile", "ullAvailPageFile",
        "ullTotalVirtual", "ullAvailVirtual", "ullAvailExtendedVirtual")]


_k32.CreateJobObjectW.restype = wt.HANDLE
_k32.CreateJobObjectW.argtypes = [ctypes.c_void_p, wt.LPCWSTR]
_k32.SetInformationJobObject.argtypes = [wt.HANDLE, ctypes.c_int, ctypes.c_void_p, wt.DWORD]
_k32.QueryInformationJobObject.argtypes = [wt.HANDLE, ctypes.c_int, ctypes.c_void_p, wt.DWORD, ctypes.c_void_p]
_k32.AssignProcessToJobObject.argtypes = [wt.HANDLE, wt.HANDLE]
_k32.TerminateJobObject.argtypes = [wt.HANDLE, wt.UINT]
_k32.CloseHandle.argtypes = [wt.HANDLE]
_k32.GlobalMemoryStatusEx.argtypes = [ctypes.c_void_p]


def _check(ok, what: str) -> None:
    if not ok:
        raise ctypes.WinError(ctypes.get_last_error(), what)


def free_ram_gb() -> float:
    ms = _MemoryStatus()
    ms.dwLength = ctypes.sizeof(ms)
    _check(_k32.GlobalMemoryStatusEx(ctypes.byref(ms)), "GlobalMemoryStatusEx")
    return ms.ullAvailPhys / GB


@dataclass
class CappedResult:
    returncode: int
    peak_gb: float            # peak committed memory of the whole process tree
    killed: str | None        # why the watchdog killed it, or None if it exited by itself
    seconds: float

    @property
    def ok(self) -> bool:
        return self.returncode == 0 and self.killed is None


def run_capped(cmd: list[str], *, memory_gb: float, timeout_s: float, min_free_ram_gb: float,
               poll_s: float = 0.5, **popen_kwargs) -> CappedResult:
    """Run `cmd` and everything it spawns under a `memory_gb` commit cap. Never raises on child failure."""
    job = _k32.CreateJobObjectW(None, None)
    _check(job, "CreateJobObjectW")
    try:
        info = _ExtendedLimits()
        info.BasicLimitInformation.LimitFlags = _LIMIT_JOB_MEMORY | _LIMIT_KILL_ON_JOB_CLOSE
        info.JobMemoryLimit = int(memory_gb * GB)
        _check(_k32.SetInformationJobObject(job, _JOB_EXTENDED_LIMIT_INFO, ctypes.byref(info), ctypes.sizeof(info)),
               "SetInformationJobObject")

        start = time.monotonic()
        # Below-normal priority keeps the desktop responsive while the worker is busy.
        proc = subprocess.Popen(cmd, creationflags=subprocess.BELOW_NORMAL_PRIORITY_CLASS, **popen_kwargs)
        try:
            _check(_k32.AssignProcessToJobObject(job, wt.HANDLE(int(proc._handle))), "AssignProcessToJobObject")
        except OSError:
            proc.kill()
            raise

        killed = None
        while proc.poll() is None:
            time.sleep(poll_s)
            elapsed = time.monotonic() - start
            free = free_ram_gb()
            if free < min_free_ram_gb:
                killed = f"system free RAM fell to {free:.1f} GB (floor {min_free_ram_gb:g} GB)"
            elif elapsed > timeout_s:
                killed = f"exceeded {timeout_s / 60:.0f} min time limit"
            if killed:
                _k32.TerminateJobObject(job, 1)
                proc.wait()
                break

        peak = _ExtendedLimits()
        _k32.QueryInformationJobObject(job, _JOB_EXTENDED_LIMIT_INFO, ctypes.byref(peak), ctypes.sizeof(peak), None)
        return CappedResult(proc.returncode, peak.PeakJobMemoryUsed / GB, killed, time.monotonic() - start)
    finally:
        _k32.CloseHandle(job)  # KILL_ON_JOB_CLOSE: nothing from the tree survives this
