import os
import subprocess
import time
import pynvml as nv

nv.nvmlInit()
try:
    gpu = nv.nvmlDeviceGetHandleByIndex(0)
    uuid = nv.nvmlDeviceGetUUID(gpu)
    if isinstance(uuid,bytes):
        uuid = uuid.decode()
        
    # Ensure CUDA uses the GPU whose energy we measure.
    env = dict(os.environ, CUDA_VISIBLE_DEVICES=uuid)
    
    e0 = nv.nvmlDeviceGetTotalEnergyConsumption(gpu)
    t0 = time.monotonic()

    subprocess.run(["../mlp-tracing/mlp", "128", "50000"], env=env, check=True)

    e1 = nv.nvmlDeviceGetTotalEnergyConsumption(gpu)
    elapsed = time.monotonic() - t0
    if e1 < e0:
        raise RuntimeError("Energy counter reset during measurement")

    joules = (e1 - e0) / 1000
    print(f"GPU: {uuid}")
    print(f"Elapsed: {elapsed:.3f} s")
    print(f"GPU energy: {joules:.3f} J")
    print(f"Average GPU power: {joules / elapsed:.3f} W")
except nv.NVMLError as error:
    raise SystemExit(f"NVML unavailable or counter unsupported: {error}")
finally:
    nv.nvmlShutdown()