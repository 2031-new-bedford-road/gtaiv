# Cloudflare Pages deployment

The GTA IV browser build is prepared for Cloudflare Pages using Git integration. The build script collects the runtime, hub artwork/fonts, the local disc-reading key, and splits the WebAssembly file into smaller assets to stay under Cloudflare Pages' per-file size limit.

## Create the Pages project

1. Open the Cloudflare dashboard and go to **Workers & Pages**.
2. Choose **Create application** and then **Pages**.
3. Choose **Connect to Git** (not Direct Upload).
4. Connect GitHub if prompted, then select the repository **2031-new-bedford-road/gtaiv**.
5. Choose the production branch **main**.
6. Set the framework preset to **None** (or **Other** if None is not shown).
7. Set the build command to:

~~~sh
bash scripts/build-cloudflare.sh
~~~

8. Set the build output directory to:

~~~text
cloudflare-dist
~~~

9. Save and deploy.

Cloudflare will run the packaging script on its build machine whenever the connected branch changes. The script creates the deployable folder and divides gta4.wasm into 20 MiB pieces. The browser combines those pieces before starting the game.

## Playing the game

Open the deployed Cloudflare Pages HTTPS URL. Select your own Xbox 360 GTA IV USA ISO and Title Update 8 file, then choose **Start GTA IV**.

The browser reads the selected files locally in small byte ranges through sw.js. The ISO and Title Update are not uploaded to Cloudflare, sent to a server, or copied into the site's deployment. Keep the game tab open while playing; after refreshing or reopening the site, select both files again.

The game installs data into the browser's origin storage. Allow about 8 GB of free browser storage for the install, in addition to the space used by the original files on your computer. Visit check.html first to check WebGPU, shared WebAssembly memory, cross-origin isolation, and available storage.

## Important

- Do not put your ISO or Title Update in the Git repository, Cloudflare build output, or a public release.
- The Windows script scripts/build-cloudflare.bat can prepare a local cloudflare-dist folder for inspection, but the recommended deployment method is Git integration because the site contains more than 1,000 assets.
- Cloudflare Pages does not allow switching an existing Direct Upload project to Git integration. If you already created a Direct Upload project, create a separate Pages project and select Connect to Git.
- This browser-only file bridge replaces the local server's disc and update routes. The optional /host/list/install folder import is not provided by the static site.
