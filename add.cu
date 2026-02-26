#include <iostream>
#include <math.h>

// Kernel function to add the elements of two arrays
// GPU上で実行されるコード -> device code
// CPU上で上で実行されるコード -> host code
__global__
void add(int n, float *x, float *y) {
  for (int i = 0; i < n; i++) {
    y[i] = x[i] + y[i];
  }
}

int main(void) {
  int N = 1<<20; // 1 million elements (2^20)

  // Allocate Unified Memory - accessible from CPU or GPU
  float *x, *y;
  cudaMallocManaged(&x, N*sizeof(float));
  cudaMallocManaged(&y, N*sizeof(float));

  // initialize x and y arrays on the host (CPU)
  for (int i = 0; i < N; i++) {
    x[i] = 1.0f;
    y[i] = 2.0f;
  }

  // Run kernel on 1 million elements on the GPU
  std::cout << "Running kernel on " << N << " elements on the GPU" << std::endl;
  add<<<1, 1>>>(N, x, y); // <<<ブロック数, スレッド数>>>

  // Wait for GPU to finish before accessing on host
  cudaDeviceSynchronize();

  // Check for errors (all values should be 3.0f)
  float maxError = 0.0f;
  for (int i = 0; i < N; i++) {
    maxError = fmax(maxError, fabs(y[i] - 3.0f));
  }
  std::cout << "Max error: " << maxError << std::endl;

  // free memory
  cudaFree(x);
  cudaFree(y);

  return 0;
}
