# Cloudflare Pages deployment

The built browser runtime lives in web/build/link/. Cloudflare Pages needs a prepared output folder because the game also uses the hub artwork/fonts and the small disc-reading key stored elsewhere in this repository.

## Prepare the site on Windows

1. Download or clone this repository.
2. Double-click scripts/build-cloudflare.bat.
3. It creates cloudflare-dist/ at the repository root.
4. Upload the contents of cloudflare-dist to a Cloudflare Pages project using Direct Upload.

The packaging script copies the browser runtime, /app0/hub/, /app0/fonts/, the _headers file, and /iso/aes_key. It does not copy any game disc image or Title Update.

## Or connect the repository to Cloudflare Pages

Use the repository root as the project root, set the build command to:

~~~sh
bash scripts/build-cloudflare.sh
~~~

Set the build output directory to:

~~~text
cloudflare-dist
~~~

Use the default production branch. The build script prepares the same folder as the Windows batch file.

## Playing the game

Open the deployed site over its Cloudflare HTTPS URL. Select your own Xbox 360 GTA IV USA ISO and Title Update 8 file, then choose **Start GTA IV**.

The browser reads the selected files locally in small byte ranges through sw.js. The ISO and Title Update are not uploaded to Cloudflare, sent to a server, or copied into the site's deployment. Keep the game tab open while playing; after refreshing or reopening the site, select both files again.

The game installs data into the browser's origin storage. Allow about 8 GB of free browser storage for the install, in addition to the space used by the original files on your computer. Visit check.html first to check WebGPU, shared WebAssembly memory, cross-origin isolation, and available storage.

## Important

- Do not place your ISO or Title Update in cloudflare-dist, the Git repository, or a public release.
- This setup expects the matching USA Xbox 360 disc image and Title Update 8. Files with unexpected sizes may be the wrong edition or incomplete.
- The site must be served from the Cloudflare Pages project root because the game runtime uses /iso/... routes.
- This browser-only file bridge replaces the local server's disc and update routes. The optional /host/list/install folder import is not provided by the static site.
