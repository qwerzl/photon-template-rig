# Rig Agent

An assistant you text over iMessage, written in Rust on [Rig](https://github.com/0xPlaygrounds/rig) and connected through [Photon](https://photon.codes). It is one file, [src/main.rs](src/main.rs): an [axum](https://github.com/tokio-rs/axum) server takes Photon's webhooks, a Rig agent answers, and the reply goes back through Photon's Rust SDK, [`photonhq-api`](https://crates.io/crates/photonhq-api), which also verifies the webhook signatures.

- **Tools.** `add` shows how a Rig tool is written; add your own next to it with `#[rig_tool]` and `.tool(...)`.
- **Saved conversations.** Each Photon Space is one Rig conversation, kept as a file under `DATA_DIR`, so the agent remembers earlier messages across restarts.
- **Any model.** Calls go through [OpenRouter](https://openrouter.ai). Swap `openrouter` for another of Rig's providers in `main` to call one directly.

Deploy it from the Photon Beta dashboard: <https://app.beta.photon.codes/project/new?template=rig-agent>. Photon builds the `Dockerfile` on Railway, sets the Photon variables and asks for your OpenRouter key.

## Run it yourself

You need Rust 1.97.1 or newer and a public HTTPS URL for the agent, because Photon delivers messages by webhook.

1. Create a project in the [Photon Beta dashboard](https://app.beta.photon.codes) and connect iMessage. Create a project API key with `project:read` and `project:write`.
2. Copy `.env.example` to `.env` and fill in `PHOTON_PROJECT_ID`, `PHOTON_API_KEY` and `OPENROUTER_API_KEY`.
3. Add a webhook destination on the project's Webhooks page with the URL `https://<host>/photon`, API version `2026-07-01` and the `message.received` event. Put its signing secret in `PHOTON_WEBHOOK_SECRET`. On your own machine, `<host>` is a tunnel, such as ngrok, pointed at port 3000.
4. Start the agent, then text the line you connected:

   ```sh
   set -a; . ./.env; set +a
   cargo run --release --locked
   ```

`cargo test --locked` runs the agent against a scripted model and a stand-in for Photon's API, with no keys or network.

## Environment variables

| Variable | Required | What it is |
| --- | --- | --- |
| `PHOTON_PROJECT_ID` | Yes | Your Photon project ID. |
| `PHOTON_API_KEY` | Yes | A project API key with `project:read` and `project:write`. The agent sends replies with it. |
| `PHOTON_WEBHOOK_SECRET` | Yes | Signing secret of the webhook destination that points to `https://<host>/photon`. |
| `OPENROUTER_API_KEY` | Yes | [OpenRouter key](https://openrouter.ai/settings/keys) that pays for the model. |
| `OPENROUTER_MODEL` | No | An OpenRouter model that supports tool calling. Unset means `openrouter/auto`. |
| `PHOTON_ALLOWED_USERS` | No | Comma-separated handles the agent answers, such as `+15551234567`. Empty means everyone. |
| `PHOTON_API_URL` | No | The Photon API the agent calls. Unset means `https://api.photon.codes`. |
| `PORT` | No | Port to listen on, `3000` by default. Railway sets it. |
| `DATA_DIR` | No | Where conversations are saved, `data` by default and `/data` in the container. |

## How it handles messages

- Every delivery's [Standard Webhooks](https://www.standardwebhooks.com/) signature is checked against the raw body; one that fails gets `400`.
- A verified delivery is answered with `204` at once and the reply is written by a background worker, so a slow model never makes Photon retry.
- The message is parsed with the SDK's `Message` type. Only iMessage text messages from people are answered, and only from `PHOTON_ALLOWED_USERS` when it is set. Messages from other agents, and the agent's own, are ignored.
- Replies carry the idempotency key `reply:<message id>`, so Photon sends each one once.

The worker is one in-memory queue: replies are written one at a time, and a message accepted just before a crash is not answered. Move it to a durable queue if that matters to you.

## License

[MIT](LICENSE)
