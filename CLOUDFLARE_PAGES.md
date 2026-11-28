# Cloudflare Pages deployment

This repository's browser build is in `web/build/link/`.

## Deploy the static frontend

1. In Cloudflare, create a Pages project connected to this GitHub repository.
2. Set the production branch to the repository's default branch.
3. Set the build command to blank (there is no frontend build step).
4. Set the build output directory to `web/build/link`.
5. Deploy. The `_headers` file in that directory supplies the COOP/COEP/CORP headers needed by the shared-memory WebAssembly build.

## Important: static hosting is not enough to launch the game

The current game build is **not a self-contained static website**. Its runtime expects the local launcher/server to provide:

- `/iso/gta4.iso` — the user's own Xbox 360 disc image, served with HTTP byte-range support
- `/iso/tu8` — the user's own Title Update 8 file
- `/iso/aes_key` — the local key file
- `/app0/hub/*` and `/app0/fonts/*` — assets from the repository's `ps5/` directory
- `/host/list/install` and `/host/file/install/*` — local installed-game files

GitHub Pages and Cloudflare Pages static hosting cannot provide these local filesystem routes. The existing `play.py` + `web/scripts/serve.py` workflow remains the supported way to play: put the game files in `game-files/` and run `Play GTA IV` / `python play.py`. Keep the launcher running while playing.

**Do not upload the disc image or update to this public repository.** The disc image is several gigabytes; publishing it would expose your copy and can create repository/hosting limits and rights issues.

A public homepage that accepts browser file selections and launches the game still needs a separate, tested local-file bridge. This deployment config deliberately does not pretend that a static upload form can replace that server.
