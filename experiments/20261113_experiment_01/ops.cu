#include <cuda_runtime.h>
#include <math.h>
#include <stdio.h>

__global__ void compute_ops(const float* x, float* y, float a, int n) {
    int i = blockIdx.x * blockDim.x + threadIdx.x;
    if (i < n) {
        float val = a * x[i] + y[i];
        // Extra arithmetic to give the SMs measurable work
        for (int k = 0; k < 100; ++k) {
            val = sinf(val) * cosf(val) + val;
        }
        y[i] = val;
    }
}

int main() {
    const int N = 1 << 22; // ~4.19M elements
    const size_t bytes = N * sizeof(float);
    float *d_x, *d_y;

    cudaMalloc(&d_x, bytes);
    cudaMalloc(&d_y, bytes);
    cudaMemset(d_x, 1, bytes);
    cudaMemset(d_y, 2, bytes);

    int threads = 256;
    int blocks = (N + threads - 1) / threads;

    for (int iter = 0; iter < 5; ++iter) {
        compute_ops<<<blocks, threads>>>(d_x, d_y, 2.5f, N);
    }

    cudaDeviceSynchronize();
    cudaFree(d_x);
    cudaFree(d_y);
    return 0;
}
