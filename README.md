<p align="center">
  <img src="app/linux/flatpak/icon.svg" width="128" alt="Emberaide logo: a small ember with a face">
</p>

<h1 align="center">Emberaide</h1>

<p align="center">A private AI assistant that runs on your own computer.</p>

Emberaide runs large Mixture-of-Experts models on everyday graphics cards. It
keeps the parts a model uses most on the GPU and runs the rest on the CPU at the
same time. The models are downloaded once and then work without the internet.

- **Chat** with Qwen 4, LFM2.5 and DeepSeek V4.1 Flash, with attachments and
  pictures
- **Tools** to work with your files, run commands and look things up online
- **Images** with Qwen-Image
- **Jobs** that run while you do something else
- **API server** for programs that support the OpenAI API

## Folders

| Folder | Content |
|---|---|
| [`app/`](app) | The desktop app, made with Flutter |
| [`engine/`](engine) | The engine that runs the models, made with Rust and Vulkan |
| [`scripts/`](scripts) | Packaging |

## Build

You need Rust, Flutter and `glslang`.

```sh
cd engine && EMBERAIDE_GLSLANG=/usr/bin/glslang cargo build --release
cd ../app && fvm flutter run -d linux
```

`./scripts/package-flatpak.sh` builds a Flatpak for Linux. More about it, and
about the API server, is in [`app/README.md`](app/README.md).

## Origin

Emberaide is based on [LocalMaxxer](https://github.com/LocalMaxxer/LocalMaxxer),
which is available under the [MIT License](LICENSE). It still uses models and
chats from the folders of LocalMaxxer if there are no newer ones.
