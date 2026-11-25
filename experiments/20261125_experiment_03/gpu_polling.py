import argparse
import ctypes
import math
import statistics
import time

NVML_SUCCESS = 0
NVML_FI_DEV_POWER_INSTANT = 186
NVML_VALUE_TYPE_UNSIGNED_INT = 1


class NvmlValue(ctypes.Union):
    _fields_ = [
        ("dVal", ctypes.c_double),
        ("siVal", ctypes.c_int),
        ("uiVal", ctypes.c_uint),
        ("ulVal", ctypes.c_ulong),
        ("ullVal", ctypes.c_ulonglong),
        ("sllVal", ctypes.c_longlong),
        ("usVal", ctypes.c_ushort),
    ]


class NvmlFieldValue(ctypes.Structure):
    _fields_ = [
        ("fieldId", ctypes.c_uint),
        ("scopeId", ctypes.c_uint),
        ("timestamp", ctypes.c_longlong),
        ("latencyUsec", ctypes.c_longlong),
        ("valueType", ctypes.c_int),
        ("nvmlReturn", ctypes.c_int),
        ("value", NvmlValue),
    ]


def load_nvml():
    lib = ctypes.CDLL("libnvidia-ml.so.1")
    device = ctypes.c_void_p
    signatures = [
        ("nvmlInit_v2", [], ctypes.c_int),
        ("nvmlShutdown", [], ctypes.c_int),
        ("nvmlDeviceGetHandleByIndex_v2", [ctypes.c_uint, ctypes.POINTER(device)], ctypes.c_int),
        ("nvmlDeviceGetFieldValues", [device, ctypes.c_int, ctypes.POINTER(NvmlFieldValue)], ctypes.c_int),
        ("nvmlErrorString", [ctypes.c_int], ctypes.c_char_p),
    ]
    for name, argtypes, restype in signatures:
        function = getattr(lib, name)
        function.argtypes = argtypes
        function.restype = restype
    return lib


def check(lib, status, operation):
    if status != NVML_SUCCESS:
        description = lib.nvmlErrorString(status).decode(errors="replace")
        raise RuntimeError(f"{operation}: {description} (NVML status {status})")


def poll(lib, seconds, interval):
    device = ctypes.c_void_p()
    check(lib, lib.nvmlDeviceGetHandleByIndex_v2(0, ctypes.byref(device)),
          "nvmlDeviceGetHandleByIndex_v2(GPU 0)")
    field = NvmlFieldValue(fieldId=NVML_FI_DEV_POWER_INSTANT)
    samples = []
    start = time.monotonic()
    while time.monotonic() - start < seconds:
        check(lib, lib.nvmlDeviceGetFieldValues(device, 1, ctypes.byref(field)),
              "nvmlDeviceGetFieldValues")
        observed = time.monotonic()
        check(lib, field.nvmlReturn, "NVML_FI_DEV_POWER_INSTANT (field 186)")
        if field.valueType != NVML_VALUE_TYPE_UNSIGNED_INT:
            raise RuntimeError(f"Field 186 returned unexpected valueType {field.valueType}")
        samples.append((observed, field.timestamp, field.value.uiVal))
        time.sleep(interval)
    return samples


def report_intervals(label, intervals):
    print(f"{label}: {len(intervals)} intervals")
    if intervals:
        print(f"  min/median/max: {min(intervals):.3f}/"
              f"{statistics.median(intervals):.3f}/{max(intervals):.3f} ms")


def report(samples):
    if not samples:
        raise RuntimeError("Polling window ended before collecting any samples")
    readings = [(timestamp, mw) for _, timestamp, mw in samples]
    print(f"Polls: {len(samples)} | Distinct NVML timestamps: "
          f"{len({timestamp for timestamp, _ in readings})} | "
          f"Distinct power values: {len({mw for _, mw in readings})}")
    powers = [mw for _, mw in readings]
    print(f"Power range: {min(powers)}–{max(powers)} mW")
    print(f"First observations (NVML timestamp µs, mW): {readings[:5]}")
    adjacent = list(zip(samples, samples[1:]))
    report_intervals("Host polling interval",
                     [(current[0] - previous[0]) * 1000 for previous, current in adjacent])
    timestamp_deltas = [(current[1] - previous[1]) / 1000 for previous, current in adjacent
                        if current[1] != previous[1]]
    report_intervals("NVML timestamp step", timestamp_deltas)
    changes = [current[0] for previous, current in adjacent if current[2] != previous[2]]
    print(f"Observed power changes: {len(changes)}")
    report_intervals("Time between observed power changes",
                     [(current - previous) * 1000
                      for previous, current in zip(changes, changes[1:])])


def main():
    parser = argparse.ArgumentParser(description="Poll instantaneous power on NVML GPU 0.")
    parser.add_argument("--seconds", type=float, default=2.0)
    parser.add_argument("--interval", type=float, default=0.005, help="Sleep between polls in seconds")
    args = parser.parse_args()
    if any(not math.isfinite(value) or value <= 0 for value in (args.seconds, args.interval)):
        parser.error("--seconds and --interval must be finite and positive")

    try:
        lib = load_nvml()
        check(lib, lib.nvmlInit_v2(), "nvmlInit_v2")
        try:
            samples = poll(lib, args.seconds, args.interval)
        finally:
            status = lib.nvmlShutdown()
        check(lib, status, "nvmlShutdown")
        report(samples)
    except (OSError, RuntimeError) as error:
        parser.exit(1, f"{error}\n")


if __name__ == "__main__":
    main()
