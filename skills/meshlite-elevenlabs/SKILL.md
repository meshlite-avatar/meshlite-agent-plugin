---
name: meshlite-elevenlabs
description: Make a MeshLite avatar talk with ElevenLabs Agents, so visitors hear ElevenLabs voices (including cloned voices) with a brain chosen among the models ElevenLabs offers. Setup is done in the MeshLite Console with a restricted ElevenLabs key; no server code for the voice. Use when the user mentions ElevenLabs Agents, ElevenLabs voices or a cloned voice for a MeshLite avatar.
license: Apache-2.0
---

# MeshLite avatar with ElevenLabs Agents

Visitors talk to an ElevenLabs Agents conversation, and the MeshLite avatar moves its lips in sync. MeshLite creates the ElevenLabs agent in the user's own ElevenLabs account, with the avatar's personality, language and voice. For each conversation, the visitor's browser gets a short single-use pass and talks directly to ElevenLabs. The ElevenLabs key stays with MeshLite and never reaches a browser. The user pays ElevenLabs for the conversation on their own account.

This path needs no code for the voice. The page still needs the avatar: if it is not on the site yet, follow the `meshlite` skill first (paste-in project code or the `meshlite-web` integration). The same `MeshLite.mount(...)` call works; the page code does not change.

Rules: never ask the user to paste the ElevenLabs key or a MeshLite secret key into the conversation. The user enters keys in the Console.

Human guide: https://meshlite.io/docs#elevenlabs

## Steps for the user

1. **Create a restricted ElevenLabs key.** In ElevenLabs, create an API key only for MeshLite, with these permissions: Agents: write and Voices: read. Set a credit limit on the key, so the cost stays bounded.
2. **Connect it in the Console.** In https://console.meshlite.io/console, open the LLM (brains) tab, Your AI provider:
   - Choose ElevenLabs Agents and paste the key. MeshLite checks it against the ElevenLabs account.
   - Choose the brain (the model that answers) and the voice. The list shows the account's voices, including cloned voices.
   - Set the limits: minutes per visitor per day, minutes per day for all visitors, and a monthly budget. Each conversation gets the smallest time left among these limits.
   When this provider is ready, it takes precedence over the voice service chosen in the TTS (voices) tab.
3. **Talk to the avatar.** Open the page or the project link and start a conversation. The avatar answers with the ElevenLabs voice and matching lips.

## Production

- Keep the credit limit on the ElevenLabs key and the minute limits in the Console.
- Protect the session route of a custom integration (sign-in or rate limit).
- One conversation lasts at most 30 minutes.

## Troubleshooting

- The key is refused: check the two permissions (Agents: write, Voices: read) and that the key has not expired.
- No voice in the list: the ElevenLabs account has no usable voice. Add one in ElevenLabs, then reload the tab.
- The avatar uses another voice: check that Your AI provider shows "Ready" with ElevenLabs Agents.
- To stop: remove the key in Your AI provider. MeshLite deletes it, and visitors can no longer talk with this provider.
