#include <cuda_runtime.h>
#include <cublas_v2.h>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <vector>
#include <nvml.h>

#define NVML(call)                                       \
  do                                                     \
  {                                                      \
    nvmlReturn_t r = (call);                             \
    if (r != NVML_SUCCESS)                               \
    {                                                    \
      fprintf(stderr, "NVML: %s\n", nvmlErrorString(r)); \
      exit(1);                                           \
    }                                                    \
  } while (0)

#define CUDA(call)                                                               \
  do                                                                             \
  {                                                                              \
    cudaError_t e = (call);                                                      \
    if (e != cudaSuccess)                                                        \
    {                                                                            \
      fprintf(stderr, "%s:%d: %s\n", __FILE__, __LINE__, cudaGetErrorString(e)); \
      exit(1);                                                                   \
    }                                                                            \
  } while (0)
#define BLAS(call)                                                             \
  do                                                                           \
  {                                                                            \
    cublasStatus_t e = (call);                                                 \
    if (e != CUBLAS_STATUS_SUCCESS)                                            \
    {                                                                          \
      fprintf(stderr, "%s:%d: cuBLAS error %d\n", __FILE__, __LINE__, int(e)); \
      exit(1);                                                                 \
    }                                                                          \
  } while (0)

constexpr int D = 1024, H = 4096;
// Column-major storage: X[M,D], W1[D,H], W2[H,D].
// Each wrapper is a stable host-side uprobe target, not a GPU kernel.
extern "C" __attribute__((noinline)) void stage_gemm(
    cublasHandle_t h, int m, int n, int k, const float *a, const float *b, float *c)
{
  const float alpha = 1, beta = 0;
  BLAS(cublasSgemm(h, CUBLAS_OP_N, CUBLAS_OP_N, m, n, k,
                   &alpha, a, m, b, k, &beta, c, m));
}

__global__ void activation(float *a, int count, bool gelu)
{
  int i = blockIdx.x * blockDim.x + threadIdx.x;
  if (i < count)
  {
    float v = a[i] + 0.01f; // constant bias for this learning example
    a[i] = gelu ? 0.5f * v * (1.0f + erff(v * 0.7071067811865475f)) : v;
  }
}
extern "C" __attribute__((noinline)) void stage_gelu(float *a, int count)
{
  activation<<<(count + 255) / 256, 256>>>(a, count, true);
  CUDA(cudaGetLastError());
}
extern "C" __attribute__((noinline)) void stage_bias(float *a, int count)
{
  activation<<<(count + 255) / 256, 256>>>(a, count, false);
  CUDA(cudaGetLastError());
}
extern "C" __attribute__((noinline)) void stage_wait(cudaEvent_t end)
{
  CUDA(cudaEventSynchronize(end));
}
extern "C" __attribute__((noinline)) void measurement_begin() { asm volatile("" ::: "memory"); }
extern "C" __attribute__((noinline)) void measurement_end() { asm volatile("" ::: "memory"); }

float *filled(size_t count, float value)
{
  std::vector<float> host(count, value);
  float *device = nullptr;
  CUDA(cudaMalloc(reinterpret_cast<void **>(&device), count * sizeof(float)));
  CUDA(cudaMemcpy(device, host.data(), count * sizeof(float), cudaMemcpyHostToDevice));
  return device;
}

int main(int argc, char **argv)
{
  int m = argc > 1 ? atoi(argv[1]) : 128;
  int iterations = argc > 2 ? atoi(argv[2]) : 100;
  if (argc > 3 || m < 1 || m > 8192 || iterations < 1 || iterations > 100000)
  {
    fprintf(stderr, "Usage: %s [M:1..8192] [iterations:1..100000]\n", argv[0]);
    return 2;
  }
  cublasHandle_t h;
  BLAS(cublasCreate(&h));
  // FP32 baseline, explicitly avoiding TF32 reduction of input precision.
  BLAS(cublasSetMathMode(h, CUBLAS_PEDANTIC_MATH));
  float *x = filled(size_t(m) * D, 0.01f), *w1 = filled(size_t(D) * H, 0.001f);
  float *w2 = filled(size_t(H) * D, 0.001f), *hidden = filled(size_t(m) * H, 0);
  float *y = filled(size_t(m) * D, 0);
  auto forward = [&]()
  {
    stage_gemm(h, m, H, D, x, w1, hidden);
    stage_gelu(hidden, m * H);
    stage_gemm(h, m, D, H, hidden, w2, y);
    stage_bias(y, m * D);
  };
  for (int i = 0; i < 10; ++i)
    forward();
  CUDA(cudaDeviceSynchronize());
  cudaEvent_t start, end;
  CUDA(cudaEventCreate(&start));
  CUDA(cudaEventCreate(&end));
  double total_ms = 0;

  NVML(nvmlInit_v2());
  // Match NVML to the CUDA device actually in use.
  int device;
  char pci[32];
  CUDA(cudaGetDevice(&device));
  CUDA(cudaDeviceGetPCIBusId(pci, sizeof(pci), device));

  nvmlDevice_t gpu;
  NVML(nvmlDeviceGetHandleByPciBusId_v2(pci, &gpu));

  unsigned long long energy_start, energy_end;
  NVML(nvmlDeviceGetTotalEnergyConsumption(gpu, &energy_start));

  measurement_begin();
  for (int i = 0; i < iterations; ++i)
  {
    CUDA(cudaEventRecord(start));
    forward();
    CUDA(cudaEventRecord(end));
    stage_wait(end);
    float ms;
    CUDA(cudaEventElapsedTime(&ms, start, end));
    total_ms += ms;
  }

  // stage_wait() already synchronized the final iteration.
  NVML(nvmlDeviceGetTotalEnergyConsumption(gpu, &energy_end));

  if (energy_end < energy_start) {
    fprintf(stderr, "Energy counter reset\n");
    exit(1);
  }

  double joules = (energy_end - energy_start) / 1000.0;
  printf("GPU energy: %.3f J; mean: %.6f J/iteration\n",
        joules, joules / iterations);

  NVML(nvmlShutdown());
  
  measurement_end();
  std::vector<float> result(size_t(m) * D);
  CUDA(cudaMemcpy(result.data(), y, result.size() * sizeof(float), cudaMemcpyDeviceToHost));
  double v = D * double(0.01f) * double(0.001f) + double(0.01f);
  double expected = H * (0.5 * v * (1 + std::erf(v / std::sqrt(2.0)))) * double(0.001f) + double(0.01f);
  bool correct = true;
  for (float value : result)
    if (!std::isfinite(value) || std::abs(value - expected) > 1e-5)
      correct = false;
  printf("M=%d iterations=%d mean_stream_interval_ms=%.6f check=%s output=%.8f expected=%.8f\n",
         m, iterations, total_ms / iterations, correct ? "PASS" : "FAIL", result[0], expected);
  CUDA(cudaEventDestroy(start));
  CUDA(cudaEventDestroy(end));
  CUDA(cudaFree(x));
  CUDA(cudaFree(w1));
  CUDA(cudaFree(w2));
  CUDA(cudaFree(hidden));
  CUDA(cudaFree(y));
  BLAS(cublasDestroy(h));
  return correct ? 0 : 1;
}
