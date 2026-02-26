# WSL2 で `cuda_gpu_sum` が SKIPPED になる問題のメモ

## 何が起きたか

`./nsys_easy ./add_cuda` を実行すると、プログラム自体は動いて `Max error: 0` が出るのに、GPUサマリだけ出なかった。

```text
Processing [nsys_easy.sqlite] with [.../cuda_gpu_sum.py]...
SKIPPED: nsys_easy.sqlite does not contain GPU kernel/memory operations data.
```

記事の出力例と全然違う状態だった。

## 端末ログ

### 設定前（失敗するパターン）

```text
$ ./nsys_easy -o nsys_prefix ./add_cuda
Running kernel on 1048576 elements on the GPU
Max error: 0
...
Processing [nsys_prefix.sqlite] with [.../cuda_gpu_sum.py]...
SKIPPED: nsys_prefix.sqlite does not contain GPU kernel/memory operations data.
```

### 設定後（直ったパターン）

```text
$ ./nsys_easy -o nsys_doclog ./add_cuda
Running kernel on 1048576 elements on the GPU
Max error: 0
...
** CUDA GPU Summary (Kernels/MemOps) (cuda_gpu_sum):
...
CUDA_KERNEL  add(int, float *, float *)
```

### メモリ系レポートはまだ SKIPPED

```text
$ nsys profile -t cuda --stats=true -o report_doclog ./add_cuda
...
[5/6] Executing 'cuda_gpu_mem_time_sum' stats report
SKIPPED: .../report_doclog.sqlite does not contain GPU memory data.
[6/6] Executing 'cuda_gpu_mem_size_sum' stats report
SKIPPED: .../report_doclog.sqlite does not contain GPU memory data.
```

### UMページフォールト計測を明示的に有効にしても同じ

```text
$ nsys profile --trace=cuda --cuda-um-cpu-page-faults=true --cuda-um-gpu-page-faults=true \
    --sample=none --cpuctxsw=none -o um_doclog ./add_cuda
$ nsys stats -r um_sum,um_total_sum,cuda_gpu_sum um_doclog.nsys-rep
...
SKIPPED: um_doclog.sqlite does not contain CUDA memory transfers data.
SKIPPED: um_doclog.sqlite does not contain CUDA memory transfers data.
...
CUDA_KERNEL  add(int, float *, float *)
```

## 原因の切り分け

コードは問題ない。`add.cu` は `cudaLaunchKernel` → `cudaDeviceSynchronize` の流れで正しく動いているし、計算結果も合っている。

`nsys_easy` を使わず `nsys profile` を直接叩いても同じ結果だったので、ラッパーのせいでもない。

`cuda_api_sum`（CUDA API呼び出しの統計）は出ていたので、CUDA自体は動いている。問題は GPUカーネル/メモリ操作の実行ログが nsys に渡ってこないこと。

WSL2 では nsys がタイムスタンプの変換に失敗するケースがあり、それが原因でGPUイベントのデータが欠落することがある。

## 解決策

以下のコマンドで `nsys` の設定ファイルに `CuptiUseRawGpuTimestamps=false` を書く。

```bash
mkdir -p "$(dirname "$(nsys -z)")"
echo "CuptiUseRawGpuTimestamps=false" > "$(nsys -z)"
```

`nsys -z` は設定ファイルのパスを返す（例: `/home/<user>/.config/NVIDIA Corporation/nsys-config.ini`）。

これを設定すると、WSL2 内での時刻同期の問題を回避できて、GPUカーネルの集計が出るようになる。

## `MEMORY_OPER` が出ない件について

記事では以下のような行が出ているが、この環境では出ていない。

```text
1.0   768,480   48   MEMORY_OPER [memcpy Unified H2D]
0.5   352,787   24   MEMORY_OPER [memcpy Unified D2D]
```

`cudaMallocManaged` でUnified Memoryを使っているので出てもおかしくないが、
`--cuda-um-cpu-page-faults=true --cuda-um-gpu-page-faults=true` を付けて試しても出なかった。

`cuda_gpu_sum` で `CUDA_KERNEL add(...)` は出ているので GPU計算は動いている。
`MEMORY_OPER` が出ないのはバグというよりは WSL環境での制限と考えられる。
（同様の報告が NVIDIA forum にもある）

## References

- https://developer.nvidia.com/blog/even-easier-introduction-cuda/
- https://github.com/harrism/nsys_easy
- https://forums.developer.nvidia.com/t/nsys-is-not-collecting-kernel-data/244647/32
