# Pumila WASI Realtime 架构与验证说明

`pumila` 在保留既有 `:default`（浏览器客户端）与 `:server`（原生服务端）入口的同时，通过 `calcit wasi --world realtime` 直接生成 `calcit:realtime@0.1.0` WASM Component（产物写入未入库的 `.calcit/wasi-out/program.wasm`），并由 `calcit-wss` 提供的 `wss.wasi/wss-serve-realtime-component!` 原生宿主提供 RFC 6455 WebSocket、HTTP `/health` 与 `storage.cirru` 原子持久化；业务仓库中不包含任何 `.rs`、`Cargo.toml`、`.wit` 或预编译 `.wasm` 文件。

## 架构分层

1. **生态共享闭合能力**（`calcit 0.60.0`、`calcit.std 0.2.72`、`calcit-wss 0.3.0`、`recollect 0.3.22`、`cumulo-reel.calcit 0.3.19`）
   - **`calcit.std.cirru-edn`**：纯 Static Core Cirru EDN 索引竞技场解析器与格式化辅助函数，支持单行 `ws-edn` 与多行缩进 `storage.cirru`。
   - **`calcit.std.pure`**：提供 `md5` 与 `hex-color-from-seed`，兼容 Native / JS / WASM。
   - **`cumulo-reel.core` & `cumulo-reel.realtime`**：无反射副作用的 `TypedReelState`、`init-typed-reel`、`reel-reducer-pure` 与通用实时数据投影（`RouterState`、`SessionRecord`、`MessageRecord`、`default-router`、`empty-session`、`project-members`、`twig-session`、`twig-router-state`、`twig-profile-map` 等）。
   - **`recollect.edn-diff`**：`TwigVal` / `diff-client-twig` / `format-patch-frame`，生成兼容前端 `recollect.schema/decode-changes` 与 `recollect.patch/patch-twig` 的增量补丁报文。
   - **`wss.realtime` & `wss.wasi`**：提供实时宿主边界类型（`OutboundFrame`、`StepResult`、`EngineError`、`RealtimeHostConfig`、`RealtimeHostEvent`）与基于 Wasmtime 的原生组件宿主能力。
2. **`app.wasi-model`**（闭合领域模型与 `TwigVal` 投影）
   - 定义 `PumilaDb`、`UserRecord`、`EmotionRecord`、`MoodRecord`、`EmotionDraft`、`MoodDraft`、`WireOp` 与 `ApplyOutcome`。
   - 解析并序列化与原生一致的普通 `{}` `storage.cirru` 快照，覆盖 `:home` 最近 8 条心情、`:history`、`:emotions`、`:edit-emotion` 与 `:profile` 成员列表投影。
3. **`app.wasi-server`**（`calcit wasi --world realtime` 导出边界）
   - 导出 5 个同步实时组件接口函数：`init-state`、`on-connect`、`on-message`、`on-disconnect`、`export-snapshot`。
4. **`app.wasi-host`**（零业务 Rust 的原生宿主入口）
   - 通过 `wss.wasi/wss-serve-realtime-component!` 加载 `.calcit/wasi-out/program.wasm`，响应 `PORT` / `PUMILA_STORAGE` / `PUMILA_HOST` / `PUMILA_COMPONENT` 环境变量与 Ctrl-C 优雅退出。

## 构建与验证命令

```bash
# 1. Calcit 类型检查与单元测试
calcit calcit.cirru --entry server --check-only
calcit calcit.cirru js --check-only
calcit calcit.cirru --entry server test --require-match
calcit calcit.cirru --entry wasi-server --check-only
calcit calcit.cirru --entry wasi-host --check-only
calcit calcit.cirru --entry wasi-server test app.wasi-model --require-match
calcit calcit.cirru --entry wasi-server test app.wasi-server --require-match

# 2. 按需编译 Component 并运行实时 WebSocket / HTTP E2E 验证
yarn build-wasi
node scripts/check-wasi-realtime.mjs

# 3. 本地前后端联调示例
# 终端 A（构建并以 WASI 宿主启动服务端，默认监听 127.0.0.1:11011）
yarn run-wasi-server
# 终端 B（Calcit JS 前端开发模式；浏览器访问需带 `?mode=dev`）
calcit calcit.cirru js && vite --host 127.0.0.1 --port 4173
```

## 限制

- 本地运行 `node scripts/check-wasi-realtime.mjs` 需 Node.js 24（或 Node.js 20 加 `--experimental-websocket`），且原生宿主依赖 `caps` 在本地构建 `calcit-wss` 扩展模块，需要可用的 Rust 工具链（`1.100.0`）。
- 业务与存储中保留对既有 `storage.cirru` 普通 `{}` 映射格式的自定义编解码，以保持与现有存档文件和原生 `:server` 入口的持久化兼容性。
