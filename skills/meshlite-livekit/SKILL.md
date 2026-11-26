---
name: meshlite-livekit
description: Give a LiveKit Agents voice agent a talking MeshLite face. The agent keeps its own brain and voice; the MeshLite avatar in the web page plays the agent's voice with matching lips. Use when the user builds with LiveKit (livekit-agents, LiveKit Cloud, livekit-server) and wants an avatar or face for the agent, or wants to run the MeshLite LiveKit example.
license: Apache-2.0
---

# MeshLite face for a LiveKit agent

The agent sends its voice to the page over the LiveKit data channel, and the MeshLite SDK in the page plays it in sync with the face. There is no extra participant in the room and no MeshLite voice minutes are used. A session counts as a conversation (simultaneous conversations, statistics) and lasts at most 2 hours.

Rules: never ask for the secret key in the conversation (the user writes it in `.env`); there is no npm package for the MeshLite SDK; pin the SDK version from `https://console.meshlite.io/api/v1/sdk/stable` (JSON field `sdk`).

Full options and example code: https://github.com/meshlite-avatar/livekit-plugins-meshlite. Human guide: https://meshlite.io/docs#livekit

## Option A: run the example first (about 10 minutes)

Needs a MeshLite account (the Free plan works), a LiveKit project (LiveKit Cloud, or a local `livekit-server`), an OpenAI or Azure OpenAI key for the example agent, Python 3.9 or later, Git and a browser with a microphone.

1. Console (Projects, For developers): in Allowed sites add `http://localhost:8080` as a test site; in Keys create a test publishable key (`ml_pk_test_...`) and a test secret key (`ml_sk_test_...`); in Code copy the avatar ID.
2. Get the example:
   ```bash
   git clone https://github.com/meshlite-avatar/livekit-plugins-meshlite
   cd livekit-plugins-meshlite/examples/browser-avatar
   cp .env.example .env     # Windows: copy .env.example .env
   ```
3. The user fills `.env`: `LIVEKIT_URL`, `LIVEKIT_API_KEY`, `LIVEKIT_API_SECRET` (LiveKit Cloud project, or `ws://localhost:7880` with `devkey` and `secret` for a local `livekit-server --dev` that the launcher starts), `OPENAI_API_KEY` (or the three `AZURE_OPENAI_*` lines), `MESHLITE_PUBLISHABLE_KEY`, `MESHLITE_SECRET_KEY`, `MESHLITE_AVATAR`, and `PUBLIC_ORIGIN=http://localhost:8080` (change `PORT` too if 8080 is taken).
4. Run `python run.py`. It creates a virtual environment, installs the dependencies, checks `.env` without printing values (`python run.py --check` only checks), starts the agent and the web server, and opens the page. Expected log: `[agent] registered worker`, then `[run] Ready: http://localhost:8080`.
5. In the page, press Start and allow the microphone. The status reads "Avatar ready", then the face greets the visitor.

## Option B: add the face to the user's own agent and page

**Agent (Python, `livekit-agents` 1.x):**

```bash
pip install livekit-plugins-meshlite
```

```python
from livekit.agents import Agent, AgentSession, JobContext
from livekit.plugins import meshlite

async def entrypoint(ctx: JobContext):
    await ctx.connect()
    session = AgentSession(
        # stt=..., llm=..., tts=...  or a realtime model
        resume_false_interruption=False,
    )
    avatar = meshlite.AvatarSession()
    await avatar.start(session, room=ctx.room)   # after ctx.connect(), before session.start()
    await session.start(agent=Agent(instructions="..."), room=ctx.room)
```

The agent then publishes no audio track: its voice reaches the page as data. Keep false-interruption resume off, as above.

**Server:** create the MeshLite session with the secret key (see the `meshlite-web` skill, section 2) with `audio: "livekit"` added to the body, and create the visitor's LiveKit participant token in the same route:

```js
body: JSON.stringify({
  publishableKey: process.env.MESHLITE_PUBLISHABLE_KEY,
  origin: process.env.MESHLITE_ORIGIN,   // from configuration, never from the request
  avatar: process.env.MESHLITE_AVATAR,
  audio: "livekit",
}),
```

**Page** (`livekit-client` 2.9 or later, MeshLite SDK 1.11.45 or later). Mount with `audio: "livekit"` and attach the room before connecting, so no speech is missed. Do not subscribe to the agent's audio yourself: the SDK plays the voice.

```html
<div id="avatar" style="width:340px;height:510px"></div>
<button id="start">Start</button>
<script src="https://console.meshlite.io/sdk/<version>/meshlite.js" crossorigin="anonymous"></script>
<script type="module">
  import { Room } from "https://cdn.jsdelivr.net/npm/livekit-client@2.23.0/+esm";
  document.getElementById("start").addEventListener("click", async () => {
    // Your server returns sessionToken, livekitUrl and participantToken.
    const s = await (await fetch("/api/session", { method: "POST" })).json();
    const avatar = MeshLite.mount({
      container: "#avatar",
      avatar: s.avatar,
      publishableKey: s.publishableKey,
      sessionToken: s.sessionToken,
      audio: "livekit",
    });
    const room = new Room();
    const link = avatar.attachLiveKit(room);          // before room.connect
    link.on("ready", ({ output }) => console.log("avatar ready, voice played by", output));
    link.on("fallback", ({ code }) => console.warn("avatar unavailable, the voice continues", code));
    link.on("audio-blocked", () => showEnableSoundButton(() => link.resumeAudio()));
    await room.connect(s.livekitUrl, s.participantToken);
    await room.localParticipant.setMicrophoneEnabled(true);
  });
</script>
```

`showEnableSoundButton` is the page's own function: it shows a button whose click calls `link.resumeAudio()`. The avatar never blocks the conversation: if the face cannot start or stops, the page plays the agent's voice itself and `link` emits `fallback` with an error code. Pass `fallback: false` to `attachLiveKit` to stop instead. LiveKit recordings (egress) do not contain the agent's voice.

On Chrome, Edge and Safari the voice plays in the avatar frame. On Firefox the page plays the voice and the avatar moves its lips silently (by design).

## Production

- Allowed sites: the production domain as a live site (HTTPS); live keys in the server's secret store; `PUBLIC_ORIGIN` (or `MESHLITE_ORIGIN`) set to the HTTPS address.
- Protect `/api/session`: it creates a conversation. Sign visitors in or rate-limit the route.
- Run the agent as a LiveKit worker (`python agent.py start` in the example), not on a laptop.
- Keep `MESHLITE_SECRET_KEY` and the LiveKit secret out of the page and out of Git.

## Troubleshooting

- `ORIGIN_NOT_ALLOWED`: the page origin, port included, is not under Allowed sites for the keys' environment.
- `ENVIRONMENT_MISMATCH`: the publishable key, secret key, avatar and site must all be test, or all live.
- No sound: browsers play sound only after a click. On `audio-blocked`, show an "Enable sound" button that calls `link.resumeAudio()`.
- Microphone does not start: it opens only after a click, on HTTPS or `http://localhost`.
- The avatar shows but the agent stays silent: the agent log must say `registered worker`; check `OPENAI_API_KEY` or the `AZURE_OPENAI_*` settings.
