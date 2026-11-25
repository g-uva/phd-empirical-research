#include <cuda_runtime.h>
#include <chrono>
#include <cstdio>
#include <cstdlib>

void check(cudaError_t status) {
    if (status != cudaSuccess) {
        fprintf(stderr, "%s\n", cudaGetErrorString(status));
        exit(1);
    }
}

__global__ void work(float *out) {
    int id = blockIdx.x * blockDim.x + threadIdx.x;
    float x = id * .000001f;
    float y = x;
    for (int i = 0; i < 16384; i++) {
        x = fmaf(x, .99999f, .00001f);
        y = fmaf(y, .99998f, .00002f);
    }
    out[id] = x + y;
}

int main() {
    float *out;
    check(cudaSetDevice(0));
    check(cudaMalloc(&out, 1024 * 256 * sizeof(float)));
    auto start = std::chrono::steady_clock::now();
    bool ready = false;
    unsigned batches = 0;
    while (std::chrono::steady_clock::now() - start < std::chrono::seconds(12)) {
        for (int i = 0; i < 8; ++i) work<<<1024, 256>>>(out);
        check(cudaGetLastError());
        check(cudaDeviceSynchronize());
        ++batches;
        if (!ready) {
            puts("ready");
            fflush(stdout);
            ready = true;
        }
    }
    check(cudaFree(out));
    printf("Completed %u batches\n", batches);
}
