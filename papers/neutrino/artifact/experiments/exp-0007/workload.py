"""Small Triton GPU workload for Neutrino dynamic probing."""

import torch
import triton
import triton.language as tl


@triton.jit
def zero_kernel(output, size: tl.constexpr, block_size: tl.constexpr):
    offsets = tl.program_id(0) * block_size + tl.arange(0, block_size)
    tl.store(output + offsets, 0.0, mask=offsets < size)


def main() -> None:
    size = 16 * 1024 * 1024
    block_size = 256
    output = torch.empty(size, device="cuda", dtype=torch.float32)
    grid = (triton.cdiv(size, block_size),)

    # Warm up compilation before the measured launches, then create enough
    # blocks for the scheduling probe to observe meaningful GPU activity.
    zero_kernel[grid](output, size=size, block_size=block_size)
    torch.cuda.synchronize()
    for _ in range(10):
        zero_kernel[grid](output, size=size, block_size=block_size)
    torch.cuda.synchronize()

    assert torch.count_nonzero(output).item() == 0
    properties = torch.cuda.get_device_properties(0)
    print(f"workload_ok device={properties.name!r} elements={size} launches=10")


if __name__ == "__main__":
    main()
