# Emberaide

The Emberaide desktop app, made with Flutter. It uses the engine in
`../engine`.

```sh
cd ../engine && EMBERAIDE_GLSLANG=/usr/bin/glslang cargo build --release
cd ../app && fvm flutter run -d linux
```

## Flatpak

```sh
./scripts/package-flatpak.sh   # in the root of the repository
flatpak install --user release/Emberaide-*.flatpak
```

In Zed it is the task **Build Flatpak**. It needs `flatpak`, `flatpak-builder`,
`glslang`, Rust and Flutter, and takes the version from `pubspec.yaml`.

- **Models** are in `~/.local/share/Emberaide/models`, shared with the app
  outside of Flatpak. Chats and settings are separate.
- **Sandbox:** the app can use your home folder, the GPU and the network. The
  AI's commands run inside the sandbox, so programs of your system are missing
  there, and controlling other windows does not work.

## API server

Turn on **Settings → API server**, and programs that support the OpenAI API can
use your models. Copy the base URL, the model name and the key from there:

```sh
curl http://127.0.0.1:8642/v1/chat/completions \
  -H "Authorization: Bearer emberaide-..." \
  -H "Content-Type: application/json" \
  -d '{"model": "qwen4-35b-a3b", "messages": [{"role": "user", "content": "Hello!"}]}'
```

- **Addresses:** `/v1/models` and `/v1/chat/completions`.
- **Supported:** streaming, function calling, images, `response_format`,
  `reasoning_effort`, `temperature`, `top_p`, `top_k`, `max_tokens` and `stop`.
  The model is asked for JSON, but not forced to write it.
- **Images** have to be base64 data URLs, in user or tool messages. Web addresses
  are not loaded.
- **One at a time:** requests wait in line, also for the chats in the app.
  Asking for another model switches the loaded one.
- **Safety:** it is off by default, always needs the key, and only this PC can
  connect unless you turn on **Allow other devices**. The connection is plain
  HTTP, so do that only in a network you trust.
