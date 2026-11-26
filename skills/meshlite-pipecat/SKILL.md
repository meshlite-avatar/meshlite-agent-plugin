---
name: meshlite-pipecat
description: Give a Pipecat voice bot, or any WebRTC voice agent, a talking MeshLite face. The bot keeps its own speech-to-text, language model, voice and transport; the MeshLite avatar in the page takes the bot's audio track and moves its lips in sync. Use when the user builds with Pipecat (SmallWebRTC, Daily, RTVI, pipecat-ai client) or another WebRTC voice agent and wants an avatar or face for it.
license: Apache-2.0
---

# MeshLite face for a Pipecat bot or a WebRTC voice agent

In the bot, `MeshLiteAvatarProcessor` (package `pipecat-meshlite`) creates the MeshLite session with the secret key when the page asks for it. It never changes, delays or copies the bot's audio. In the page, the MeshLite SDK takes the bot's voice from the WebRTC audio track the page already receives, follows Pipecat's speaking and interruption events, and animates the face. No MeshLite voice minutes are used. A session counts as a conversation and lasts at most 2 hours.

Rules: never ask for the secret key in the conversation (the user writes it in `.env`); there is no npm package for the MeshLite SDK; pin the SDK version from `https://console.meshlite.io/api/v1/sdk/stable` (JSON field `sdk`).

Package and full options: https://github.com/meshlite-avatar/pipecat-meshlite (community integration that works with Pipecat, maintained by Toda Labs). Human guide: https://meshlite.io/docs#pipecat

## Option A: run the example first (about 10 minutes)

Needs a MeshLite account (the Free plan works), an Azure AI Services resource with Speech and an Azure OpenAI chat deployment for the example bot, Python 3.11 or later, uv, Git and a browser with a microphone.

1. Console (Projects, For developers): in Allowed sites add `http://localhost:7860` as a test site; in Keys create a test publishable key and a test secret key; in Code copy the avatar ID.
2. Get the example:
   ```bash
   git clone https://github.com/meshlite-avatar/pipecat-meshlite
   cd pipecat-meshlite
   uv sync --extra example
   cp examples/env.example examples/.env     # Windows: copy examples\env.example examples\.env
   ```
3. The user fills `examples/.env`: `AZURE_API_KEY`, `AZURE_REGION`, `AZURE_OPENAI_ENDPOINT`, `AZURE_OPENAI_MODEL`, `MESHLITE_PUBLISHABLE_KEY`, `MESHLITE_SECRET_KEY`, `MESHLITE_AVATAR` (required by the example), `MESHLITE_ORIGIN=http://localhost:7860`.
4. Run `uv run examples/bot.py`. Expected log: `Uvicorn running on http://localhost:7860`. Use `--port <port>` if 7860 is taken, and change `MESHLITE_ORIGIN` and Allowed sites to match.
5. Open http://localhost:7860, press Start and allow the microphone.

## Option B: add the face to the user's own bot and page

**Bot** (Python 3.11 or later, Pipecat 1.15 or later):

```bash
uv add pipecat-meshlite     # or: pip install pipecat-meshlite
```

Put `MeshLiteAvatarProcessor` after the TTS service. It reads `MESHLITE_PUBLISHABLE_KEY`, `MESHLITE_SECRET_KEY`, `MESHLITE_ORIGIN` (the address of the page) and `MESHLITE_AVATAR` from the environment. Keep RTVI on (the default of `PipelineWorker`).

```python
from pipecat.pipeline.pipeline import Pipeline
from pipecat.transcriptions.language import Language
from pipecat_meshlite import MeshLiteAvatarProcessor

avatar = MeshLiteAvatarProcessor(language=Language.EN)  # reads MESHLITE_* from the environment
pipeline = Pipeline([
    transport.input(),
    stt,
    user_aggregator,
    llm,
    tts,
    avatar,              # after the TTS: it reads what the bot says
    transport.output(),
    assistant_aggregator,
])
```

- Lip language: when a reply is clearly in English, French or Mandarin Chinese and differs from the avatar's current lip-sync language, the processor sends `meshlite-language` and the page switches the lip sync to that language. A bot that switches language on purpose can call `await avatar.set_language("fr")`.
- `max_sessions` (default 3) limits the session requests of one connection, refusals included.
- Events: `on_session_created`, `on_session_error`.

**Page** (`@pipecat-ai/client-js` 1.x with any transport, MeshLite SDK 1.11.48 or later). Mount with `audio: "track"`, let the avatar ask the bot for its session, and attach the client before connecting. Keep the usual bot audio element: the SDK mutes it while the face plays the voice and unmutes it when the face cannot, so the visitor hears the bot once.

```html
<div id="avatar" style="width:340px;height:510px"></div>
<button id="start">Start</button>
<audio id="bot-audio" autoplay></audio>
<script src="https://console.meshlite.io/sdk/<version>/meshlite.js" crossorigin="anonymous"></script>
<script type="module">
  import { PipecatClient } from "https://cdn.jsdelivr.net/npm/@pipecat-ai/client-js@1.16.0/+esm";
  import { SmallWebRTCTransport } from "https://cdn.jsdelivr.net/npm/@pipecat-ai/small-webrtc-transport@1.11.2/+esm";
  document.getElementById("start").addEventListener("click", async () => {
    let botReady;
    const ready = new Promise((resolve) => { botReady = resolve; });
    const client = new PipecatClient({
      transport: new SmallWebRTCTransport(),
      enableMic: true,
      callbacks: {
        onBotReady: () => botReady(),
        onTrackStarted: (track, participant) => {   // the usual bot audio element
          if (track.kind === "audio" && !participant?.local) {
            document.getElementById("bot-audio").srcObject = new MediaStream([track]);
          }
        },
        // The bot changed language: the lips follow.
        onServerMessage: (m) => { if (m?.type === "meshlite-language") avatar.setLanguage(m.language); },
      },
    });
    const avatar = MeshLite.mount({
      container: "#avatar",
      avatar: "your-avatar-id",                       // the same avatar as MESHLITE_AVATAR
      publishableKey: "ml_pk_test_...",
      audio: "track",
      // The bot creates the session. Stays under the SDK's 15 s wait: 4 s for the bot, then 10 s.
      sessionToken: async () => {
        await Promise.race([ready, new Promise((_, fail) => setTimeout(() => fail(new Error("bot not ready")), 4000))]);
        try {
          const reply = await client.sendClientRequest("meshlite-session", {}, 10000);
          return (reply?.d ?? reply).sessionToken;
        } catch (e) {
          const error = e?.data?.error ?? e?.message ?? String(e);
          // A refusal or the session limit will not change: the SDK must not ask again.
          throw Object.assign(new Error(error), { retryable: !/^meshlite_session_(refused|limit)/.test(error) });
        }
      },
    });
    const link = avatar.attachPipecat(client);        // before client.connect
    link.on("ready", ({ output }) => console.log("avatar ready, voice played by", output));
    link.on("fallback", ({ code }) => console.warn("avatar unavailable, the voice continues", code));
    link.on("audio-blocked", () => showEnableSoundButton(() => link.resumeAudio()));
    await client.connect({ webrtcUrl: "/api/offer" });   // the usual Pipecat connection
  });
</script>
```

`showEnableSoundButton` is the page's own function: it shows a button whose click calls `link.resumeAudio()`. If MeshLite refuses the session, the page gets `meshlite_session_refused:<code>` (final) or `meshlite_session_unavailable:<code>` (worth another try), the bot keeps talking, and `link` emits `fallback`.

To give the page its session over HTTP instead, use `MeshLiteClient` from the same package (see its README); authenticate and rate-limit that route. Without `pipecat-meshlite`, create the session on the user's server (`POST https://console.meshlite.io/api/v1/client-sessions`, see the `meshlite-web` skill) with `audio: "track"` added to the body.

## Other WebRTC voice agents

Mount with `audio: "track"` and call `const link = avatar.attachAudioTrack(track)` with the agent's remote audio track. Optionally forward the agent's events with `link.hint("bot-started" | "bot-stopped" | "bot-interrupted" | "user-started" | "user-stopped")` and `link.interrupt()`; `link.setTrack(newTrack)` follows a renegotiated track. Options of `attachPipecat` and `attachAudioTrack`: `output` (`"auto"`), `fallback` (default `true`), `threshold`, `endSilenceMs`, `muteOthers`, `interruptTail`.

## Production

- Allowed sites: the production domain as a live site (HTTPS); live keys; `MESHLITE_ORIGIN` set to the HTTPS address of the page.
- Protect `/api/offer`: each connection starts a bot, and each bot can create MeshLite sessions. Sign visitors in or rate-limit the route.
- SmallWebRTC connects the browser straight to the server. Behind a firewall or NAT, add a STUN or TURN server, or use Daily or another Pipecat transport: `attachPipecat` works the same.
- Keep `MESHLITE_SECRET_KEY` and the model keys in the server's secret store, never in the page or in Git.

## Troubleshooting

- `meshlite_session_refused` with `ORIGIN_NOT_ALLOWED` or `ENVIRONMENT_MISMATCH`: add the page origin (port included) as a test site, and keep keys, avatar and site all test or all live.
- No sound: on `audio-blocked`, show an "Enable sound" button that calls `link.resumeAudio()`.
- "Avatar unavailable": the voice continues without the face, and the code says why, for example `SDK_UPGRADE_REQUIRED` for an SDK older than 1.11.48.
