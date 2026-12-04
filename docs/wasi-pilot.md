# Pumila Wasmtime WASI 试点架构与验证说明

本试点在保留既有 `:default`（浏览器客户端）与 `:server`（原生服务端）入口不变的前提下，将 `pumila` 的核心实时状态引擎编译为独立的 WASM Component（[wit/pumila-realtime.wit](../wit/pumila-realtime.wit)），并由轻量 Rust Wasmtime 宿主（[wasi-host/](../wasi-host/)）提供 RFC 6455 WebSocket、HTTP `/health` 与 `storage.cirru` 原子持久化。

## 架构分层

1. **`app.wasi-cirru`**（纯 Static Core Cirru EDN 解析与叶节点格式化）
   - 使用扁平索引竞技场（`AstNode`、`EdnNode`、`EdnDoc`）解析单行 `ws-edn` 与多行缩进 `storage.cirru` 快照，不受 WASM `format-cirru-edn` 单次字节/深度限制约束。
   - 生成与原生一致的普通 `{}` Cirru EDN `storage.cirru` 磁盘持久化格式。
2. **生态复用的纯 Static Core 能力**（当前由本地候选特性分支提供，待对应模块发版后更新 `deps.cirru`）
   - **`calcit.std.pure`**（`md5`、`hex-color-from-seed`）：提供纯 Static Core RFC 1321 MD5 与 53-bit 安全的确定性配色函数，兼容 Native / JS / WASM。
   - **`cumulo-reel.core`**（`TypedReelState`、`init-typed-reel`、`reel-reducer-pure`、`refresh-typed-reel`）：无 `println` 副作用与反射边界的纯闭合类型状态历史驱动。
   - **`recollect.edn-diff`**（`TwigKey`、`TwigEntry`、`TwigVal`、`TwigChange`、`diff-twig-val`、`format-patch-frame`）：纯闭合类型结构差异与 `:: :patch $ [] ...` 增量报文生成，兼容客户端 `recollect.schema/decode-changes` 与 `recollect.patch/patch-twig`。
3. **`app.wasi-model`**（闭合领域模型与 `TwigVal` 投影）
   - 领域记录闭合为 `defstruct` / `defenum`（`EmotionRecord`、`MoodRecord`、`RouterState`、`UserRecord`、`SessionRecord`、`PumilaDb`、`WireOp`）。
   - 直接调用 `calcit.std.pure/md5` 与 `calcit.std.pure/hex-color-from-seed`，并将会话视图投影为 `recollect.edn-diff/TwigVal`（含 `:home` 最近 8 条心情、`:history`、`:emotions`、`:edit-emotion`、`:profile` 成员列表），通过 `recollect.edn-diff/diff-twig-val` 与 `format-patch-frame` 输出线上差异补丁。
4. **`app.wasi-server`**（WIT Component 导出边界）
   - 状态存储在 `cumulo-reel.core/TypedReelState`，通过 `reel-reducer-pure` 驱动操作并支持 `:reel/reset` / `:reel/merge` 与全部 `WireOp`。
   - 导出 `init-state`、`on-connect`、`on-message`、`on-disconnect`、`export-snapshot`（以显式非字母序结构体/枚举 `OutboundFrame`、`StepResult`、`EngineError` 跨边界传输）。
5. **`wasi-host/`**（Wasmtime 宿主）
   - 基于 `wasmtime = "=48.0.7"` 与 `StoreLimitsBuilder`（线性内存上限 8 MiB）实例化组件，单线程串行驱动组件状态机。
   - 在同一监听端口提供 `GET /health`（返回 `200 OK` / `ok`）与 `/`、`/ws` WebSocket 升级，按 `dirty` 标志原子写入 `storage.cirru`。

## 构建、打包与验证命令

```bash
# 1. Calcit 类型检查与单元测试
calcit calcit.cirru --entry server --check-only
calcit calcit.cirru js --check-only
calcit calcit.cirru --entry server test --require-match
calcit calcit.cirru --entry wasi-server test app.wasi-cirru --require-match
calcit calcit.cirru --entry wasi-server test app.wasi-model --require-match
calcit calcit.cirru --entry wasi-server test app.wasi-server --require-match

# 2. 编译为 WASM Component 并打包 WIT
calcit calcit.cirru --entry wasi-server wasm --boundary component --emit-path .calcit/wasi-out
wasm-tools component embed wit/ --world realtime .calcit/wasi-out/program.wasm -o .calcit/wasi-out/embedded.wasm
wasm-tools component new .calcit/wasi-out/embedded.wasm -o .calcit/wasi-out/pumila-realtime.component.wasm
wasm-tools validate --features all .calcit/wasi-out/pumila-realtime.component.wasm

# 3. 运行 Rust Wasmtime 宿主测试（含实时多客户端 WebSocket 广播与重启持久化恢复）
cd wasi-host
cargo fmt --check
cargo clippy --all-targets -- -D warnings
cargo test

# 4. 本地前后端联调启动示例
# 终端 A（WASI 后端，默认监听 127.0.0.1:11011）
cd wasi-host && PORT=11011 PUMILA_COMPONENT=../.calcit/wasi-out/pumila-realtime.component.wasm PUMILA_STORAGE=../storage.cirru cargo run
# 终端 B（Calcit JS 前端开发模式；浏览器访问需带 `?mode=dev` 以连接 `ws://127.0.0.1:11011`）
calcit calcit.cirru js && vite --host 127.0.0.1 --port 4173
# 然后打开 http://127.0.0.1:4173/?mode=dev
```

## 限制

- `calcit-wasm` 的 `format-cirru-edn` 对容器输出设有限制深度（`32`）与单次字节上限（64 KiB），且名义结构体序列化为 `%{} 'StructName` 而非普通 `{}` 映射，因此 `app.wasi-cirru` 保留纯 Calcit 索引竞技场解析并按普通 `{}` Cirru EDN 格式序列化磁盘 `storage.cirru`，以兼容任意规模的持久化快照。
- 上述生态边界修复（`calcit.std.pure`、`cumulo-reel.core/TypedReelState`、`recollect.edn-diff`）目前提交在各自仓库的本地特性分支，发版后需同步更新 `deps.cirru` 版本号。
