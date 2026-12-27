import { renderSVG } from "uqr";

const MODAL_ID = "topix-qr-login-modal";

function ensureStyles() {
  if (document.getElementById("topix-qr-login-style")) return;
  const style = document.createElement("style");
  style.id = "topix-qr-login-style";
  style.textContent = `
    .tqr-backdrop {
      position: fixed;
      inset: 0;
      z-index: 9999;
      display: flex;
      align-items: center;
      justify-content: center;
      padding: 20px;
      background: rgba(22, 34, 47, 0.45);
      backdrop-filter: blur(6px);
      -webkit-backdrop-filter: blur(6px);
    }
    .tqr-card {
      width: 100%;
      max-width: 380px;
      background: #ffffff;
      color: #16222f;
      border-radius: 24px;
      padding: 24px;
      box-shadow: 0 12px 36px rgba(22, 54, 92, 0.18);
      border: 1px solid rgba(24, 52, 82, 0.08);
      display: flex;
      flex-direction: column;
      align-items: center;
      gap: 14px;
      text-align: center;
      font-family: -apple-system, BlinkMacSystemFont, "SF Pro Text", "PingFang SC", "Microsoft YaHei", sans-serif;
    }
    .tqr-title {
      margin: 0;
      font-size: 18px;
      font-weight: 700;
      color: #16222f;
    }
    .tqr-sub {
      margin: 0;
      font-size: 13.5px;
      color: #516478;
      line-height: 1.55;
    }
    .tqr-qr-box {
      width: 236px;
      height: 236px;
      border-radius: 16px;
      background: #ffffff;
      border: 1px solid rgba(24, 52, 82, 0.1);
      padding: 10px;
      display: flex;
      align-items: center;
      justify-content: center;
      overflow: hidden;
      transition: opacity 0.2s ease;
    }
    .tqr-qr-box svg {
      width: 100%;
      height: 100%;
      display: block;
    }
    .tqr-qr-box.tqr-expired {
      opacity: 0.28;
    }
    .tqr-status {
      font-size: 13px;
      color: #516478;
      min-height: 20px;
    }
    .tqr-status.tqr-error {
      color: #c62828;
    }
    .tqr-video-wrap {
      width: 100%;
      aspect-ratio: 1 / 1;
      max-height: 280px;
      border-radius: 16px;
      overflow: hidden;
      background: #0f172a;
      position: relative;
      display: flex;
      align-items: center;
      justify-content: center;
    }
    .tqr-video {
      width: 100%;
      height: 100%;
      object-fit: cover;
      display: block;
    }
    .tqr-actions {
      width: 100%;
      display: flex;
      gap: 10px;
      justify-content: center;
      margin-top: 4px;
    }
    .tqr-btn {
      flex: 1;
      padding: 10px 16px;
      border-radius: 999px;
      border: 1px solid rgba(24, 52, 82, 0.16);
      background: #ffffff;
      color: #16222f;
      font-size: 14px;
      font-weight: 600;
      cursor: pointer;
      transition: background 0.15s ease;
    }
    .tqr-btn:hover {
      background: #eaf2f9;
    }
    .tqr-btn:disabled {
      opacity: 0.55;
      cursor: not-allowed;
    }
    .tqr-btn-primary {
      background: #2c86d4;
      border-color: #2c86d4;
      color: #ffffff;
    }
    .tqr-btn-primary:hover {
      background: #2171b8;
    }
  `;
  document.head.appendChild(style);
}

let activeCleanup = null;

function closeModal() {
  if (activeCleanup) {
    const fn = activeCleanup;
    activeCleanup = null;
    try {
      fn();
    } catch (_err) {
      // ignore cleanup errors
    }
  }
  const existing = document.getElementById(MODAL_ID);
  if (existing) existing.remove();
}

function openModal(onCleanup) {
  closeModal();
  ensureStyles();

  const backdrop = document.createElement("div");
  backdrop.id = MODAL_ID;
  backdrop.className = "tqr-backdrop";

  const card = document.createElement("div");
  card.className = "tqr-card";
  card.addEventListener("click", (ev) => ev.stopPropagation());
  backdrop.appendChild(card);

  const onKeyDown = (ev) => {
    if (ev.key === "Escape") {
      closeModal();
    }
  };

  backdrop.addEventListener("click", () => closeModal());
  window.addEventListener("keydown", onKeyDown);

  activeCleanup = () => {
    window.removeEventListener("keydown", onKeyDown);
    if (onCleanup) onCleanup();
  };

  document.body.appendChild(backdrop);
  return { backdrop, card };
}

async function exchangeQrToken(token) {
  const res = await fetch("/api/auth/qr-exchange", {
    method: "POST",
    credentials: "same-origin",
    headers: {
      "Content-Type": "application/json",
      Accept: "application/json",
    },
    body: JSON.stringify({ token }),
  });
  return res;
}

export async function consumeQrLoginFromUrl() {
  try {
    const url = new URL(window.location.href);
    const token = url.searchParams.get("qr_login");
    if (!token) return false;

    url.searchParams.delete("qr_login");
    const cleaned =
      url.pathname +
      (url.searchParams.toString() ? `?${url.searchParams.toString()}` : "") +
      url.hash;
    window.history.replaceState(null, "", cleaned);

    const res = await exchangeQrToken(token);
    if (res.ok) {
      return true;
    }
    console.warn("[qr-login] qr-exchange failed with status", res.status);
    return false;
  } catch (err) {
    console.warn("[qr-login] consumeQrLoginFromUrl failed:", err);
    return false;
  }
}

async function showQrLoginModal() {
  let closed = false;
  let timerId = null;

  const { card } = openModal(() => {
    closed = true;
    if (timerId !== null) {
      clearInterval(timerId);
      timerId = null;
    }
  });

  const title = document.createElement("h3");
  title.className = "tqr-title";
  title.textContent = "手机扫码登录";

  const sub = document.createElement("p");
  sub.className = "tqr-sub";
  sub.textContent = "使用手机系统相机或网页内扫码功能扫描下方二维码，即可同步登录当前账号";

  const qrBox = document.createElement("div");
  qrBox.className = "tqr-qr-box";
  qrBox.textContent = "正在生成二维码...";

  const status = document.createElement("div");
  status.className = "tqr-status";

  const actions = document.createElement("div");
  actions.className = "tqr-actions";

  const refreshBtn = document.createElement("button");
  refreshBtn.type = "button";
  refreshBtn.className = "tqr-btn tqr-btn-primary";
  refreshBtn.textContent = "刷新二维码";

  const closeBtn = document.createElement("button");
  closeBtn.type = "button";
  closeBtn.className = "tqr-btn";
  closeBtn.textContent = "关闭";
  closeBtn.addEventListener("click", () => closeModal());

  actions.appendChild(refreshBtn);
  actions.appendChild(closeBtn);
  card.appendChild(title);
  card.appendChild(sub);
  card.appendChild(qrBox);
  card.appendChild(status);
  card.appendChild(actions);

  async function loadQr() {
    if (timerId !== null) {
      clearInterval(timerId);
      timerId = null;
    }
    refreshBtn.disabled = true;
    qrBox.classList.remove("tqr-expired");
    qrBox.textContent = "正在生成二维码...";
    status.className = "tqr-status";
    status.textContent = "";

    try {
      const res = await fetch("/api/auth/qr-token", {
        method: "POST",
        credentials: "same-origin",
        headers: {
          "Content-Type": "application/json",
          Accept: "application/json",
        },
        body: "{}",
      });
      if (closed) return;
      if (!res.ok) {
        qrBox.textContent = "生成失败";
        status.className = "tqr-status tqr-error";
        status.textContent = `请求失败 (${res.status})，请先确认已登录`;
        refreshBtn.disabled = false;
        return;
      }
      const data = await res.json();
      if (closed) return;
      const token = data && typeof data.token === "string" ? data.token : "";
      if (!token) {
        qrBox.textContent = "生成失败";
        status.className = "tqr-status tqr-error";
        status.textContent = "未收到有效二维码凭证";
        refreshBtn.disabled = false;
        return;
      }

      const qrUrl = `${window.location.origin}/?qr_login=${encodeURIComponent(token)}`;
      const svgMarkup = renderSVG(qrUrl, { ecc: "M", border: 2 });
      const parser = new DOMParser();
      const svgDoc = parser.parseFromString(svgMarkup, "image/svg+xml");
      const svgEl = svgDoc.documentElement;
      qrBox.textContent = "";
      qrBox.appendChild(document.importNode(svgEl, true));

      let remaining =
        typeof data.expires_in_sec === "number" && data.expires_in_sec > 0
          ? Math.floor(data.expires_in_sec)
          : 120;

      const renderCountdown = () => {
        if (remaining <= 0) {
          if (timerId !== null) {
            clearInterval(timerId);
            timerId = null;
          }
          qrBox.classList.add("tqr-expired");
          status.className = "tqr-status tqr-error";
          status.textContent = "二维码已过期，请点击刷新二维码";
        } else {
          status.className = "tqr-status";
          status.textContent = `有效期剩余 ${remaining} 秒`;
        }
      };

      renderCountdown();
      timerId = setInterval(() => {
        if (closed) {
          clearInterval(timerId);
          timerId = null;
          return;
        }
        remaining -= 1;
        renderCountdown();
      }, 1000);
    } catch (err) {
      if (closed) return;
      qrBox.textContent = "网络错误";
      status.className = "tqr-status tqr-error";
      status.textContent = `无法获取二维码: ${err && err.message ? err.message : String(err)}`;
    } finally {
      if (!closed) refreshBtn.disabled = false;
    }
  }

  refreshBtn.addEventListener("click", () => {
    loadQr();
  });

  await loadQr();
}

function extractQrToken(rawValue) {
  if (!rawValue || typeof rawValue !== "string") return null;
  try {
    const parsed = new URL(rawValue.trim(), window.location.origin);
    const token = parsed.searchParams.get("qr_login");
    return token && token.length > 0 ? token : null;
  } catch (_err) {
    return null;
  }
}

async function scanQrLoginModal() {
  if (!("BarcodeDetector" in window)) {
    const { card } = openModal();

    const title = document.createElement("h3");
    title.className = "tqr-title";
    title.textContent = "扫码登录";

    const sub = document.createElement("p");
    sub.className = "tqr-sub";
    sub.textContent =
      "当前浏览器不支持网页内原生扫码，请直接用手机系统相机扫描电脑端二维码即可自动登录";

    const actions = document.createElement("div");
    actions.className = "tqr-actions";

    const closeBtn = document.createElement("button");
    closeBtn.type = "button";
    closeBtn.className = "tqr-btn tqr-btn-primary";
    closeBtn.textContent = "知道了";
    closeBtn.addEventListener("click", () => closeModal());

    actions.appendChild(closeBtn);
    card.appendChild(title);
    card.appendChild(sub);
    card.appendChild(actions);
    return;
  }

  let closed = false;
  let stream = null;
  let scanTimer = null;
  let rafId = null;

  function stopCamera() {
    if (scanTimer !== null) {
      clearTimeout(scanTimer);
      scanTimer = null;
    }
    if (rafId !== null) {
      cancelAnimationFrame(rafId);
      rafId = null;
    }
    if (stream) {
      for (const track of stream.getTracks()) {
        try {
          track.stop();
        } catch (_err) {
          // ignore
        }
      }
      stream = null;
    }
  }

  const { card } = openModal(() => {
    closed = true;
    stopCamera();
  });

  const title = document.createElement("h3");
  title.className = "tqr-title";
  title.textContent = "扫描电脑端二维码";

  const sub = document.createElement("p");
  sub.className = "tqr-sub";
  sub.textContent = "将镜头对准电脑端“账号”页面中的登录二维码";

  const videoWrap = document.createElement("div");
  videoWrap.className = "tqr-video-wrap";

  const video = document.createElement("video");
  video.className = "tqr-video";
  video.setAttribute("autoplay", "");
  video.setAttribute("playsinline", "");
  video.muted = true;
  videoWrap.appendChild(video);

  const status = document.createElement("div");
  status.className = "tqr-status";
  status.textContent = "正在启动摄像头...";

  const actions = document.createElement("div");
  actions.className = "tqr-actions";

  const closeBtn = document.createElement("button");
  closeBtn.type = "button";
  closeBtn.className = "tqr-btn";
  closeBtn.textContent = "关闭";
  closeBtn.addEventListener("click", () => closeModal());

  actions.appendChild(closeBtn);
  card.appendChild(title);
  card.appendChild(sub);
  card.appendChild(videoWrap);
  card.appendChild(status);
  card.appendChild(actions);

  if (!navigator.mediaDevices || !navigator.mediaDevices.getUserMedia) {
    status.className = "tqr-status tqr-error";
    status.textContent = "当前环境无法访问摄像头，请改用手机系统相机直接扫码";
    return;
  }

  let detector;
  try {
    detector = new window.BarcodeDetector({ formats: ["qr_code"] });
  } catch (err) {
    status.className = "tqr-status tqr-error";
    status.textContent = `扫码器初始化失败: ${err && err.message ? err.message : String(err)}`;
    return;
  }

  try {
    const mediaStream = await navigator.mediaDevices.getUserMedia({
      video: { facingMode: "environment" },
      audio: false,
    });
    if (closed) {
      for (const track of mediaStream.getTracks()) track.stop();
      return;
    }
    stream = mediaStream;
    video.srcObject = stream;
    await video.play();
    if (closed) {
      stopCamera();
      return;
    }
    status.textContent = "正在识别二维码...";
  } catch (err) {
    stopCamera();
    if (closed) return;
    status.className = "tqr-status tqr-error";
    status.textContent = `无法打开摄像头: ${err && err.message ? err.message : String(err)}`;
    return;
  }

  const scheduleNext = () => {
    if (closed) return;
    scanTimer = setTimeout(() => {
      if (closed) return;
      rafId = requestAnimationFrame(scanStep);
    }, 200);
  };

  const scanStep = async () => {
    if (closed) return;
    if (video.readyState < 2) {
      scheduleNext();
      return;
    }
    try {
      const codes = await detector.detect(video);
      if (closed) return;
      for (const code of codes) {
        const token = extractQrToken(code && code.rawValue);
        if (token) {
          stopCamera();
          status.className = "tqr-status";
          status.textContent = "识别成功，正在登录...";
          try {
            const res = await exchangeQrToken(token);
            if (closed) return;
            if (res.ok) {
              closeModal();
              window.location.reload();
              return;
            }
            status.className = "tqr-status tqr-error";
            status.textContent = `登录凭证无效或已过期 (${res.status})，请刷新电脑端二维码后重试`;
            return;
          } catch (err) {
            if (closed) return;
            status.className = "tqr-status tqr-error";
            status.textContent = `登录请求失败: ${err && err.message ? err.message : String(err)}`;
            return;
          }
        }
      }
    } catch (err) {
      if (closed) return;
      status.className = "tqr-status tqr-error";
      status.textContent = `扫码异常: ${err && err.message ? err.message : String(err)}`;
      stopCamera();
      return;
    }
    scheduleNext();
  };

  scheduleNext();
}

export function installQrLoginHelpers() {
  window.__topixShowQrLogin = () => {
    showQrLoginModal();
  };
  window.__topixScanQrLogin = () => {
    scanQrLoginModal();
  };
}
