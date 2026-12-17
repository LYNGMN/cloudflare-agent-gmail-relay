// Gmail 중계 API — 좁은 범위만 허용한다.
// 비밀값: 에이전트별 *_BEARER_TOKEN (예: MUSE_BEARER_TOKEN, PICKLE_BEARER_TOKEN), GOOGLE_CLIENT_ID, GOOGLE_CLIENT_SECRET, GOOGLE_REFRESH_TOKEN
// 거부: 메일 발송, 휴지통 이동, 영구 삭제, 필터 전달, 시스템 라벨 변경

const ALLOWED_SYSTEM_LABELS = new Set(["INBOX", "UNREAD", "STARRED", "IMPORTANT"]);

function json(data, status = 200) {
  return new Response(JSON.stringify(data), {
    status,
    headers: { "content-type": "application/json" },
  });
}

function labelAllowed(id) {
  return ALLOWED_SYSTEM_LABELS.has(id) || /^Label_[A-Za-z0-9]+$/.test(id);
}

function checkLabelIds(ids) {
  if (!Array.isArray(ids)) return false;
  return ids.every((id) => typeof id === "string" && labelAllowed(id));
}

async function googleAccessToken(env) {
  const res = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "content-type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      client_id: env.GOOGLE_CLIENT_ID,
      client_secret: env.GOOGLE_CLIENT_SECRET,
      refresh_token: env.GOOGLE_REFRESH_TOKEN,
      grant_type: "refresh_token",
    }),
  });
  if (!res.ok) throw new Error("token_refresh_failed");
  const data = await res.json();
  return data.access_token;
}

async function gmail(env, path, init = {}) {
  const token = await googleAccessToken(env);
  const res = await fetch(`https://gmail.googleapis.com/gmail/v1/users/me${path}`, {
    ...init,
    headers: {
      authorization: `Bearer ${token}`,
      "content-type": "application/json",
      ...(init.headers || {}),
    },
  });
  const text = await res.text();
  return new Response(text, {
    status: res.status,
    headers: { "content-type": "application/json" },
  });
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    const path = url.pathname;

    if (path === "/health") {
      const hasToken = Object.keys(env).some((k) => k.endsWith("_BEARER_TOKEN") && env[k]);
      const configured = Boolean(
        hasToken && env.GOOGLE_CLIENT_ID &&
        env.GOOGLE_CLIENT_SECRET && env.GOOGLE_REFRESH_TOKEN
      );
      return json({ configured });
    }

    const auth = request.headers.get("authorization") || "";
    const tokens = Object.keys(env)
      .filter((k) => k.endsWith("_BEARER_TOKEN") && env[k])
      .map((k) => `Bearer ${env[k]}`);
    if (!tokens.includes(auth)) {
      return json({ error: "unauthorized" }, 401);
    }

    try {
      // 메일 목록 조회
      if (request.method === "GET" && path === "/messages") {
        const q = url.searchParams.toString();
        return gmail(env, `/messages${q ? `?${q}` : ""}`);
      }
      // 메일 한 통 조회
      const msgMatch = path.match(/^\/messages\/([A-Za-z0-9_-]+)$/);
      if (request.method === "GET" && msgMatch) {
        const q = url.searchParams.toString();
        return gmail(env, `/messages/${msgMatch[1]}${q ? `?${q}` : ""}`);
      }
      // 메일 한 통 라벨 변경
      const modifyMatch = path.match(/^\/messages\/([A-Za-z0-9_-]+)\/modify$/);
      if (request.method === "POST" && modifyMatch) {
        const body = await request.json();
        if (!checkLabelIds(body.addLabelIds || []) || !checkLabelIds(body.removeLabelIds || [])) {
          return json({ error: "label_not_allowed" }, 403);
        }
        return gmail(env, `/messages/${modifyMatch[1]}/modify`, {
          method: "POST",
          body: JSON.stringify({ addLabelIds: body.addLabelIds || [], removeLabelIds: body.removeLabelIds || [] }),
        });
      }
      // 일괄 라벨 변경
      if (request.method === "POST" && path === "/messages/batchModify") {
        const body = await request.json();
        if (!checkLabelIds(body.addLabelIds || []) || !checkLabelIds(body.removeLabelIds || [])) {
          return json({ error: "label_not_allowed" }, 403);
        }
        return gmail(env, "/messages/batchModify", {
          method: "POST",
          body: JSON.stringify({ ids: body.ids || [], addLabelIds: body.addLabelIds || [], removeLabelIds: body.removeLabelIds || [] }),
        });
      }
      // 라벨 목록 / 생성
      if (request.method === "GET" && path === "/labels") return gmail(env, "/labels");
      if (request.method === "POST" && path === "/labels") {
        const body = await request.json();
        return gmail(env, "/labels", { method: "POST", body: JSON.stringify(body) });
      }
      // 라벨 삭제 (사용자 라벨만)
      const labelMatch = path.match(/^\/labels\/(Label_[A-Za-z0-9]+)$/);
      if (request.method === "DELETE" && labelMatch) {
        return gmail(env, `/labels/${labelMatch[1]}`, { method: "DELETE" });
      }
      // 필터 목록 / 생성 (라벨 동작만)
      if (request.method === "GET" && path === "/filters") return gmail(env, "/settings/filters");
      if (request.method === "POST" && path === "/filters") {
        const body = await request.json();
        const action = body.action || {};
        if (action.forward) return json({ error: "forward_not_allowed" }, 403);
        if (!checkLabelIds(action.addLabelIds || []) || !checkLabelIds(action.removeLabelIds || [])) {
          return json({ error: "label_not_allowed" }, 403);
        }
        return gmail(env, "/settings/filters", {
          method: "POST",
          body: JSON.stringify({ criteria: body.criteria || {}, action: { addLabelIds: action.addLabelIds || [], removeLabelIds: action.removeLabelIds || [] } }),
        });
      }
      const filterMatch = path.match(/^\/filters\/([A-Za-z0-9_-]+)$/);
      if (request.method === "DELETE" && filterMatch) {
        return gmail(env, `/settings/filters/${filterMatch[1]}`, { method: "DELETE" });
      }

      return json({ error: "not_found" }, 404);
    } catch (e) {
      return json({ error: "upstream_failed", detail: String(e.message || e) }, 502);
    }
  },
};
