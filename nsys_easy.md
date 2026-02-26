## nsys_easy の使い方（簡易）

参考: https://github.com/harrism/nsys_easy

`nsys_easy` は `nsys` のラッパースクリプトです。  
`nsys profile` を実行したあとに `nsys stats` を自動実行して、レポートをすぐ確認できます。

### 基本構文

```bash
./nsys_easy [-t trace] [-s sample] [-c ctxsw] [-o output] [-r report] 実行コマンド
```

### 主なオプション

- `-t`: `--trace=...`（既定: `cuda`）
- `-s`: `--sample=...`（既定: `none`）
- `-c`: `--cpuctxsw=...`（既定: `none`）
- `-o`: 出力名（既定: `nsys_easy`）
- `-r`: `nsys stats` のレポート種別（既定: `cuda_gpu_sum`）

### 実行される処理

1. `nsys profile ... -o <output> <実行コマンド>`
2. `nsys stats -r <report> <output>.nsys-rep`

### 例

```bash
./nsys_easy ./my_program
```

```bash
./nsys_easy -t cuda,osrt -s none -c none -o run1 -r cuda_gpu_kernel_sum ./my_program
```

最初は既定値のまま `./nsys_easy ./my_program` で実行し、必要に応じて `-t` と `-r` を調整すると使いやすいです。
