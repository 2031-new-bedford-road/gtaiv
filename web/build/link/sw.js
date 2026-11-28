/* GTA IV Web: bridge the emulated disc reads to the user's local file pickers.
   ISO and Title Update bytes are requested from the open page in small ranges.
   Nothing is posted to the hosting provider or stored in the website's files. */
const CHUNK_SIZE = 1 << 20;
const FILE_SIZES = new Map();

self.addEventListener("install", event => {
  event.waitUntil(self.skipWaiting());
});

self.addEventListener("activate", event => {
  event.waitUntil(self.clients.claim());
});

self.addEventListener("message", event => {
  if (event.data && event.data.type === "GTA4_FILES_CHANGED") FILE_SIZES.clear();
});

self.addEventListener("fetch", event => {
  const url = new URL(event.request.url);
  if (url.origin !== self.location.origin) return;

  if (url.pathname === "/iso/gta4.iso") {
    event.respondWith(serveLocalFile(event, "iso"));
    return;
  }
  if (url.pathname === "/iso/tu8") {
    event.respondWith(serveLocalFile(event, "tu8"));
    return;
  }
  if (url.pathname === "/host/info") {
    event.respondWith(textResponse("install\t/browser\n"));
    return;
  }
  if (url.pathname === "/host/list/install") {
    event.respondWith(textResponse(""));
    return;
  }
  if (url.pathname === "/host/free") {
    event.respondWith(browserStorageFree());
    return;
  }
  if (url.pathname.startsWith("/host/file/install/")) {
    event.respondWith(new Response("No host install folder is configured.", {
      status: 404,
      headers: commonHeaders("text/plain; charset=utf-8")
    }));
  }
});

function commonHeaders(contentType) {
  return {
    "Content-Type": contentType,
    "Accept-Ranges": "bytes",
    "Cache-Control": "no-store",
    "Cross-Origin-Resource-Policy": "same-origin",
    "X-Content-Type-Options": "nosniff"
  };
}

function textResponse(value) {
  return new Response(value, { status: 200, headers: commonHeaders("text/plain; charset=utf-8") });
}

async function browserStorageFree() {
  try {
    const estimate = await navigator.storage.estimate();
    return textResponse(String(Math.max(0, (estimate.quota || 0) - (estimate.usage || 0))));
  } catch (_) {
    return textResponse("0");
  }
}

async function findPageClient(event) {
  if (event.clientId) {
    try {
      const source = await self.clients.get(event.clientId);
      if (source && source.type === "window") return source;
    } catch (_) {}
  }
  const windows = await self.clients.matchAll({ type: "window", includeUncontrolled: true });
  const scopePath = new URL(self.registration.scope).pathname;
  return windows.find(client => {
    try {
      const path = new URL(client.url).pathname;
      return path === scopePath || path === scopePath + "index.html";
    } catch (_) {
      return false;
    }
  }) || windows[0] || null;
}

async function askPageForBytes(event, fileKey, start, end) {
  const client = await findPageClient(event);
  if (!client) throw new Error("The game launcher tab is closed. Reopen the page and select the files again.");

  return new Promise((resolve, reject) => {
    const channel = new MessageChannel();
    const timer = setTimeout(() => {
      channel.port1.close();
      reject(new Error("Timed out reading a local game file. Keep the launcher tab open."));
    }, 30000);

    channel.port1.onmessage = messageEvent => {
      clearTimeout(timer);
      channel.port1.close();
      const data = messageEvent.data || {};
      if (!data.ok) reject(new Error(data.error || "Could not read the selected game file."));
      else resolve(data);
    };

    try {
      client.postMessage({
        type: "GTA4_FILE_READ",
        file: fileKey,
        start: start,
        end: end
      }, [channel.port2]);
    } catch (error) {
      clearTimeout(timer);
      channel.port1.close();
      reject(error);
    }
  });
}

function parseByteRange(header, size) {
  if (!header) return null;
  const match = /^bytes=(\d*)-(\d*)$/.exec(header.trim());
  if (!match || (!match[1] && !match[2])) return false;

  let start;
  let end;
  if (!match[1]) {
    const suffix = Number(match[2]);
    if (!Number.isSafeInteger(suffix) || suffix <= 0) return false;
    start = Math.max(0, size - suffix);
    end = size - 1;
  } else {
    start = Number(match[1]);
    end = match[2] ? Number(match[2]) : size - 1;
  }
  if (!Number.isSafeInteger(start) || !Number.isSafeInteger(end) || start < 0 || start >= size || end < start) return false;
  end = Math.min(end, size - 1);
  return { start, end };
}

async function serveLocalFile(event, fileKey) {
  try {
    let size = FILE_SIZES.get(fileKey);
    if (!size) {
      const info = await askPageForBytes(event, fileKey, null, null);
      size = info.size;
      if (!Number.isSafeInteger(size) || size <= 0) throw new Error("The selected file is empty or unavailable.");
      FILE_SIZES.set(fileKey, size);
    }

    const headers = commonHeaders("application/octet-stream");
    headers["Content-Length"] = String(size);

    if (event.request.method === "HEAD") {
      return new Response(null, { status: 200, headers });
    }

    const rangeHeader = event.request.headers.get("Range");
    if (rangeHeader) {
      const range = parseByteRange(rangeHeader, size);
      if (!range) {
        headers["Content-Range"] = "bytes */" + size;
        return new Response(null, { status: 416, headers });
      }
      const chunk = await askPageForBytes(event, fileKey, range.start, range.end);
      const bytes = new Uint8Array(chunk.buffer);
      const rangeHeaders = commonHeaders("application/octet-stream");
      rangeHeaders["Content-Length"] = String(bytes.byteLength);
      rangeHeaders["Content-Range"] = "bytes " + range.start + "-" + (range.start + bytes.byteLength - 1) + "/" + size;
      return new Response(bytes, { status: 206, headers: rangeHeaders });
    }

    // The game normally uses Range requests. This fallback streams a whole-file
    // request in bounded chunks instead of allocating a multi-gigabyte buffer.
    let offset = 0;
    const body = new ReadableStream({
      async pull(controller) {
        try {
          if (offset >= size) {
            controller.close();
            return;
          }
          const end = Math.min(size - 1, offset + CHUNK_SIZE - 1);
          const part = await askPageForBytes(event, fileKey, offset, end);
          const bytes = new Uint8Array(part.buffer);
          if (!bytes.byteLength) throw new Error("The browser returned an empty file range.");
          controller.enqueue(bytes);
          offset += bytes.byteLength;
        } catch (error) {
          controller.error(error);
        }
      }
    });
    return new Response(body, { status: 200, headers });
  } catch (error) {
    return new Response("Local game-file read failed: " + (error && error.message ? error.message : String(error)), {
      status: 500,
      headers: commonHeaders("text/plain; charset=utf-8")
    });
  }
}
