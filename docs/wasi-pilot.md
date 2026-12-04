# Pumila Wasmtime WASI 试点架构与验证说明

本试点在保留既有 `:default`（浏览器客户端）与 `:server`（原生服务端）入口不变的前提下，将 `pumila` 的核心实时状态引擎编译为独立的 WASM Component（[wit/pumila-realtime.wit](../wit/pumila-realtime.wit)），并由轻量 Rust Wasmtime 宿主（[wasi-host/](../wasi-host/)）提供 RFC 6455 WebSocket、HTTP `/health` 与 `storage.cirru` 原子持久化。

## 架构分层

1. **`app.wasi-cirru`**（纯 Static Core Cirru EDN 解析与叶节点格式化）
   - 使用扁平索引竞技场（`AstNode`、`EdnNode`、`EdnDoc`）解析单行 `ws-edn` 与多行缩进 `storage.cirru` 快照。
   - 通过 `format-cirru-edn <scalar> true` 生成与原生完全一致的原子字面量并拼装标准 `{}` / `[]` / `#{}` / `::` 报文。
2. **`app.wasi-model`**（闭合名义类型领域模型、纯 Calcit MD5 与差异补丁生成器）
   - 领域记录全部闭合为 `defstruct` / `defenum`（`EmotionRecord`、`MoodRecord`、`RouterState`、`UserRecord`、`SessionRecord`、`PumilaDb`、`WireOp`、`ClientView`）。
   - 使用 `.to-utf8-bytes` / UTF-8 字节编码实现纯 Calcit RFC 1321 MD5（`md5-hex`），密码摘要与 `calcit.std.hash/md5` 完全兼容。
   - `project-client-view` 复用 `twig-container` 视图结构（含 `:home` 最近 8 条心情、`:history`、`:emotions`、`:edit-emotion`、`:profile` 成员列表），`diff-client-view-patch` 生成可直接被浏览器端 `app.schema/apply-server-patch`（`recollect.patch/patch-twig`）消费的 `:: :patch $ [] ...`（含 `:replace`、`:assoc`、`:update` 与 `:map-splice` 增量更新）。
3. **`app.wasi-server`**（WIT Component 导出边界）
   - 导出 `init-state`、`on-connect`、`on-message`、`on-disconnect`、`export-snapshot`（均以显式非字母序结构体/枚举 `OutboundFrame`、`StepResult`、`EngineError` 跨边界传输）。
4. **`wasi-host/`**（Wasmtime 宿主）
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

# 4. 本地启动宿主（默认监听 127.0.0.1:11011）
PORT=11011 PUMILA_COMPONENT=../.calcit/wasi-out/pumila-realtime.component.wasm PUMILA_STORAGE=../storage.cirru cargo run
```

## 限制

- `calcit.std.hash/md5` 与 `calcit.std.rand/rand-hex-color!` 依赖原生动态库 `&call-dylib-edn`，无法直接在 WASM Component 中加载，本试点在 `app.wasi-model` 中改用纯 Calcit MD5 与确定性配色实现。
- `cumulo-reel.core/reel-reducer` 内部调用了 `println`（`io/log_line`），在无 WASI CLI I/O 导入的纯内存 Component 边界下不可用，因此服务端历史记录简化为单调 `:reel-length` 计数器。
- 既有的 `recollect.diff/diff-twig` 基于开放 `Map Tag Dynamic` 结构运行，本试点通过闭合 `ClientView` 投影与专门的 `diff-client-view-patch` 生成与客户端 `recollect.patch/patch-twig` 兼容的增量指令。
- `calcit-wasm` 的 `format-cirru-edn` 对容器输出设有限制深度（`32`）与单次字节上限（64 KiB），且名义结构体序列化为 `%{} 'StructName` 而非普通 `{}` 映射，因此 `app.wasi-cirru` 与 `app.wasi-model` 使用纯 Calcit 索引竞技场解析并按普通 `{}` Cirru EDN 格式输出以保持线上 `ws-edn` 与磁盘 `storage.cirru` 兼容。
