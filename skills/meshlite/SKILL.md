---
name: meshlite
description: Add a live, talking MeshLite AI avatar to a website, web app or voice agent. Use when the user wants a talking avatar, an AI face, a video avatar or a digital human that speaks with visitors, or mentions MeshLite. Picks the integration path (paste-in project code, custom web integration, LiveKit agent, Pipecat bot, ElevenLabs Agents) and applies the key-safety rules. Not for profile pictures or static avatar images.
license: Apache-2.0
---

# MeshLite: add a talking avatar

MeshLite adds a photoreal AI avatar that talks with visitors. The avatar runs in an iframe served by MeshLite and is rendered in the visitor's browser. Voice and AI come from the user's own provider account, connected in the MeshLite Console.

- Human guide: https://meshlite.io/docs
- Guide for coding agents: https://meshlite.io/llms.txt

## Rules (always)

1. Never ask the user to paste a secret key (`ml_sk_...`) into the conversation. Write a placeholder in `.env` and `.env.example`, make sure `.env` is git-ignored, and tell the user to paste the key there.
2. Ask for the publishable key (`ml_pk_...`) and, optionally, the avatar ID. If the user does not have them yet, use placeholders and say where to find them: Console, Projects, For developers, tab Code.
3. If the user has no MeshLite account, send them to https://console.meshlite.io/console?plan=free#signup (free, no card, activated by email). You cannot create the account for them.
4. There is no npm package. Load the SDK with a `<script>` tag from `https://console.meshlite.io/sdk/<version>/meshlite.js`. Never install an npm package named `meshlite`.
5. Pin the current SDK version. Read it from `https://console.meshlite.io/api/v1/sdk/stable` (JSON field `sdk`). If you cannot fetch it, ask the user for the version shown in the Console's Code tab.
6. Start the conversation from a click: browsers open the microphone only after a visitor gesture.
7. The secret key stays on the server: never in browser code, logs, chat or Git.

## Pick the path

| The user has or wants | Path |
|---|---|
| A site builder or a simple site (WordPress, Shopify, Wix, Webflow, Squarespace, static HTML) and MeshLite's own buttons | Paste-in project code (below). No keys, no server. |
| Their own server, their own buttons, sign-in or session control | `meshlite-web` skill |
| A LiveKit Agents voice agent | `meshlite-livekit` skill |
| A Pipecat bot, or another WebRTC voice agent | `meshlite-pipecat` skill |
| ElevenLabs Agents, or ElevenLabs voices with a ready brain | `meshlite-elevenlabs` skill |

If the request is unclear, ask one question: "Do you want MeshLite's ready-made buttons (paste one code, no server), or your own buttons with your own server?"

### Paste-in project code

In the Console, the user opens Projects, clicks New project, enters the site address and chooses an avatar. The project shows a code to paste once before `</body>`. If the user gives you that code (a `<div id="meshlite-avatar">`, a `<div id="meshlite-buttons">` and an inline script with a project ID), paste it exactly as it is. Add no keys, no server route and no SDK tag. In Next.js or React, render the two `div`s in a component and run the script once on the client.

## Finish

End with a short checklist of what the user still does in the Console (https://console.meshlite.io/console):

- Allowed sites: the exact origin the page runs on (scheme, host and port, no path).
- Keys: a publishable key and a secret key from the same environment (test or live).
- Services: a voice provider connected with the user's own key.
- Where to paste the secret key (`.env`), and how to start the app and test it.
