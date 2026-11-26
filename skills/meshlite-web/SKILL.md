---
name: meshlite-web
description: Custom MeshLite integration for a website or web app with its own server. Adds a session-token route that keeps the MeshLite secret key on the server, and a page that mounts the talking avatar with the MeshLite browser SDK (plain HTML, Express, Next.js, React, Vue). Use when the user wants a MeshLite avatar with their own buttons, sign-in or session control.
license: Apache-2.0
---

# MeshLite web integration

Rules: never ask for the secret key in the conversation (placeholder in a git-ignored `.env`); there is no npm package; pin the SDK version from `https://console.meshlite.io/api/v1/sdk/stable` (JSON field `sdk`); start the conversation from a click.

## 1. Environment

Add these lines to `.env` (git-ignored) and to `.env.example`:

```
MESHLITE_SECRET_KEY=ml_sk_test_...      # server only; the user pastes it here
MESHLITE_PUBLISHABLE_KEY=ml_pk_test_...
MESHLITE_ORIGIN=http://localhost:3000   # the exact origin of the page, registered under Allowed sites
MESHLITE_AVATAR=                        # optional; the default avatar is used when empty
```

Set `MESHLITE_ORIGIN` to the exact origin the user develops on: check the dev server's port.

## 2. Server: session-token route

Add a `POST /api/meshlite-session` route that returns `{ sessionToken }` as JSON. The origin comes from server configuration, never from the browser request. Tokens last 2 minutes; the SDK asks for a new one when it needs it. Node.js 18 or later, no dependency:

```js
export async function createMeshLiteSession() {
  const response = await fetch("https://console.meshlite.io/api/v1/client-sessions", {
    method: "POST",
    headers: {
      Authorization: `Bearer ${process.env.MESHLITE_SECRET_KEY}`,
      "Content-Type": "application/json",
    },
    body: JSON.stringify({
      publishableKey: process.env.MESHLITE_PUBLISHABLE_KEY,
      origin: process.env.MESHLITE_ORIGIN, // from configuration, never from the request
      avatar: process.env.MESHLITE_AVATAR || undefined,
      conversation: { language: "en", responseStyle: "concise", idleTimeout: 30 },
    }),
  });
  const body = await response.json();
  // Errors look like { error: { code: "ORIGIN_NOT_ALLOWED", message, requestId } }
  if (!response.ok) throw new Error(`MeshLite ${body.error?.code}: ${body.error?.message}`);
  return body.sessionToken;
}
```

Wire it into the user's server:

- **Express:** `app.post("/api/meshlite-session", async (req, res) => { try { res.json({ sessionToken: await createMeshLiteSession() }); } catch (error) { console.error(error); res.status(502).json({ error: "meshlite_session_failed" }); } });`
- **Next.js App Router:** `app/api/meshlite-session/route.ts` exports `async function POST()` that returns `Response.json({ sessionToken: await createMeshLiteSession() })`, and a 502 JSON error when it throws.
- **Other servers:** send the same HTTP request with the server's own HTTP client.

Log MeshLite errors on the server; return only a generic error to the browser. The route is public: add rate limiting, or put it behind the app's own sign-in if only signed-in users should talk to the avatar. Each conversation counts toward the plan's simultaneous conversations.

## 3. Page: mount the avatar

Replace `<version>` with the pinned SDK version. The iframe takes the size of its container, and the avatar reframes itself to fit.

```html
<div id="avatar" style="width:340px;height:510px"></div>
<button id="talk">Talk to the avatar</button>
<script src="https://console.meshlite.io/sdk/<version>/meshlite.js" crossorigin="anonymous"></script>
<script>
  const avatar = MeshLite.mount({
    container: "#avatar",
    avatar: "YOUR_AVATAR_ID",          // same value as MESHLITE_AVATAR; remove for the default avatar
    locale: "en",
    publishableKey: "ml_pk_test_...",  // safe to expose
    sessionToken: async () => {
      const response = await fetch("/api/meshlite-session", { method: "POST" });
      if (!response.ok) throw new Error("Could not start the avatar session");
      return (await response.json()).sessionToken;
    },
    conversation: { language: "en", responseStyle: "concise", idleTimeout: 30 },
    captions: "overlay",
  });
  avatar.on("error", (message, detail) => console.error("MeshLite", detail.code, message));
  document.getElementById("talk").addEventListener("click", () => avatar.startConversation());
</script>
```

Set `conversation.language` (`en`, `fr` or `zh-CN`) explicitly: the default is `fr`.

### React, Next.js, Vue

Load the script once, mount in a client-side effect (`useEffect`, `onMounted`), and call `avatar.unmount()` in the cleanup. Never mount during server-side rendering. In Next.js, put the component in a file that starts with `"use client"`.

```jsx
import { useEffect, useRef } from "react";

const MESHLITE_SDK = "https://console.meshlite.io/sdk/<version>/meshlite.js";
let sdkPromise;
function loadMeshLite() {
  if (window.MeshLite) return Promise.resolve(window.MeshLite);
  sdkPromise ??= new Promise((resolve, reject) => {
    const script = document.createElement("script");
    script.src = MESHLITE_SDK;
    script.crossOrigin = "anonymous";
    script.onload = () => resolve(window.MeshLite);
    script.onerror = () => { sdkPromise = undefined; reject(new Error("MeshLite SDK failed to load")); };
    document.head.appendChild(script);
  });
  return sdkPromise;
}

export function MeshLiteAvatar({ avatarId, publishableKey }) {
  const containerRef = useRef(null);
  const avatarRef = useRef(null);
  useEffect(() => {
    let cancelled = false;
    loadMeshLite().then((MeshLite) => {
      if (cancelled) return;
      avatarRef.current = MeshLite.mount({
        container: containerRef.current,
        avatar: avatarId,
        publishableKey,
        sessionToken: async () => {
          const response = await fetch("/api/meshlite-session", { method: "POST" });
          if (!response.ok) throw new Error("Could not start the avatar session");
          return (await response.json()).sessionToken;
        },
        conversation: { language: "en", responseStyle: "concise", idleTimeout: 30 },
      });
    });
    return () => { cancelled = true; avatarRef.current?.unmount(); avatarRef.current = null; };
  }, [avatarId, publishableKey]);
  return (
    <div>
      <div ref={containerRef} style={{ width: 340, height: 510 }} />
      <button onClick={() => avatarRef.current?.startConversation()}>Talk to the avatar</button>
    </div>
  );
}
```

Pass the publishable key and avatar ID from public configuration (for example `NEXT_PUBLIC_MESHLITE_PUBLISHABLE_KEY`). Never expose the secret key with a public prefix.

## 4. Useful options and methods

- `MeshLite.mount` options: `container` (required), `avatar`, `locale` (`en`, `fr`, `zh-Hans`), `conversation.language`, `conversation.responseStyle` (`brief`, `concise`, `standard`), `conversation.idleTimeout` (`10`, `30`, `60`, `120` seconds), `captions` (`off`, `events`, `overlay`), `controls: "external"` (the page draws its own buttons), `appearance: "seamless"`, `background: "opaque"`, `autoStart: true` (mount inside a click), `preview: "idle"`.
- Controller: `startConversation()`, `prepareConversation()`, `say(text)` (sends a text turn that the avatar answers), `micOff()`, `stopSpeaking()`, `setLanguage(lang)`, `endDemo()`, `getState()`, `unmount()`, `on(event, callback)`.
- Events for `on`: `session-start` and `session-end` (a conversation starts or ends), `state`, `transcript` and `error`. The types list every event.
- Own buttons (`controls: "external"`): call `startConversation()` in the button's click handler and `endDemo()` to end. Change the button label on `session-start` and `session-end`.
- `MeshLite.supportsConversation()`: older browsers show an idle preview only, with no microphone.
- Full list: https://meshlite.io/llms.txt and the types at `https://console.meshlite.io/sdk/<version>/meshlite.d.ts`.

## 5. Host page requirements

- HTTPS in production. Plain HTTP works only on localhost test origins, with test keys.
- Content Security Policy, if the site has one: allow `https://console.meshlite.io` in `script-src` and `frame-src`.
- Permissions-Policy, if the site sends one: allow the microphone for the avatar frame, for example `microphone=(self "https://console.meshlite.io")`.

## 6. Check it

1. Start the dev server. `curl -X POST http://localhost:<port>/api/meshlite-session` returns `{ "sessionToken": ... }` once the keys are set. With a placeholder key, the server logs `KEY_INVALID`: the route reaches MeshLite.
2. Open the page, click the button and allow the microphone.

## 7. Tell the user what to do in the Console

In https://console.meshlite.io/console, under Projects, For developers:

- **Allowed sites:** add the exact origin (scheme, host and port, no path). Test origins: `http://localhost:<port>`, `http://127.0.0.1:<port>` or an `https://` staging host. Live origins use HTTPS.
- **Keys:** create a publishable key and a secret key in the same environment. Test keys (`ml_pk_test_`, `ml_sk_test_`) work only with test origins, live keys only with live origins. On a public page, a test key shows a MeshLite label on the avatar.
- **Code:** the avatar ID and the current SDK version.

In the Console menu:

- **Services:** connect a voice provider with the user's own key: OpenAI, Azure OpenAI Realtime, Azure AI Speech, ElevenLabs or Mistral. Every account gets 10 minutes of MeshLite voice a day to help during setup.
- **Library, Personalities:** write what the avatar knows and how it speaks, publish it, then pick it on the avatar in the Avatars menu.

**Going live:** add the production domain under Allowed sites as a live origin (HTTPS), create live keys and replace the test values in the environment. No code change is needed. Plans and limits: https://meshlite.io/#pricing

## 8. Common errors

| Code | Meaning |
|---|---|
| `KEY_INVALID` | The key is wrong or revoked. |
| `ENVIRONMENT_MISMATCH` | Test and live values are mixed (keys, avatar or site). |
| `ORIGIN_NOT_ALLOWED` | `MESHLITE_ORIGIN` is not under Allowed sites in the keys' environment, or the page runs on another origin (check the port). |
| `ORIGIN_HTTPS_REQUIRED` | HTTP is accepted only for localhost test origins. |
| `AVATAR_NOT_ALLOWED` | The avatar ID is wrong or not on the plan. |
| `VOICE_PROVIDER_REQUIRED`, `PROVIDER_NOT_CONNECTED` | Connect a voice provider under Services. |
| `CONCURRENCY_LIMIT` | All simultaneous conversations of the plan are in use. |
| `DOMAIN_LIMIT` | The plan's number of sites is reached. |
