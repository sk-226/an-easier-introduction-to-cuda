#include <iostream>
#include <math.h>

// function to add the elements of two arrays
void add(int n, float *x, float *y) {
  for (int i = 0; i < n; i++) {
    y[i] = x[i] + y[i];
  }
}

int main(void) {
  int N = 1<<20; // 1 million elements (2^20)

  float *x = new float[N];
  float *y = new float[N];

  // initialize x and y arrays on the host (CPU)
  for (int i = 0; i < N; i++) {
    x[i] = 1.0f;
    y[i] = 2.0f;
  }

  // Run kernel on 1 million elements on the CPU
  std::cout << "Running kernel on " << N << " elements on the CPU" << std::endl;
  add(N, x, y);

  // Check for errors (all values should be 3.0f)
  float maxError = 0.0f;
  for (int i = 0; i < N; i++) {
    maxError = fmax(maxError, fabs(y[i] - 3.0f));
  }
  std::cout << "Max error: " << maxError << std::endl;

  // free memory
  delete[] x;
  delete[] y;

  return 0;
}
