# MeshLite plugin for coding agents

This plugin gives a coding agent the skills to add a live, talking [MeshLite](https://meshlite.io) AI avatar to a website, a web app or a voice agent. The agent follows MeshLite's integration guide, writes the server route and the page code, and keeps the MeshLite secret key out of the conversation.

## Skills

| Skill | Use it for |
|---|---|
| `meshlite` | Start here. Picks the path and applies the key-safety rules. |
| `meshlite-web` | A website or web app with its own server: session-token route and page code (HTML, Express, Next.js, React, Vue). |
| `meshlite-livekit` | A face for a LiveKit Agents voice agent. |
| `meshlite-pipecat` | A face for a Pipecat bot or another WebRTC voice agent. |
| `meshlite-elevenlabs` | ElevenLabs Agents voices and brain for a MeshLite avatar (Console setup, no voice code). |

Ask your agent, for example: "Add a MeshLite talking avatar to this website" or "Give my LiveKit agent a face with MeshLite".

## Install

Claude Code:

```bash
claude plugin marketplace add meshlite-avatar/meshlite-agent-plugin
claude plugin install meshlite@meshlite
```

ChatGPT and Codex: install MeshLite from the plugin directory once it is listed.

## What you need

- A MeshLite account: free, no card, at https://console.meshlite.io/console?plan=free#signup
- A publishable key and a secret key from the Console (Projects, For developers). Your agent asks for the publishable key only; you paste the secret key into your `.env` file yourself.
- A voice provider account (OpenAI, Azure OpenAI Realtime, Azure AI Speech, ElevenLabs or Mistral), connected in the Console.

## Links

- Developer guide: https://meshlite.io/docs
- Guide for coding agents: https://meshlite.io/llms.txt
- Pricing: https://meshlite.io/#pricing
- Contact: hello@meshlite.io

## License

Apache-2.0. MeshLite is made by Toda Labs.
