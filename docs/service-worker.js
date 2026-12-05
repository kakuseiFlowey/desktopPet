const CACHE_NAME = "mofumofu-daisakusen-a9d3ea1905c3ab0eedac3c8dbf24f5b5695945b981c33aaeb630470297211009";
const CACHE_PREFIX = "mofumofu-daisakusen-";
const APP_FILES = new Set([
    "appdesktopPet.js",
    "appdesktopPet.wasm",
    "qtloader.js",
    "qtlogo.svg",
    "site.webmanifest",
    "icons/favicon-16.png",
    "icons/favicon-32.png",
    "icons/favicon-192.png",
    "icons/favicon-512.png"
]);

function storeResponse(event, cache, request, response) {
    const cacheWrite = cache.put(request, response.clone())
        .catch((error) => console.warn("Service Worker cache write failed:", error));
    try {
        event.waitUntil(cacheWrite);
    } catch (error) {
        console.warn("Service Worker could not extend the fetch event:", error);
    }
}

self.addEventListener("install", (event) => {
    event.waitUntil(self.skipWaiting());
});

self.addEventListener("activate", (event) => {
    event.waitUntil((async () => {
        const cacheNames = await caches.keys();
        await Promise.all(cacheNames
            .filter((name) => name.startsWith(CACHE_PREFIX) && name !== CACHE_NAME)
            .map((name) => caches.delete(name)));
        await self.clients.claim();
    })());
});

self.addEventListener("fetch", (event) => {
    const request = event.request;
    if (request.method !== "GET")
        return;

    const requestUrl = new URL(request.url);
    if (requestUrl.origin !== self.location.origin)
        return;

    const scopePath = new URL(self.registration.scope).pathname;
    if (!requestUrl.pathname.startsWith(scopePath))
        return;

    const relativePath = requestUrl.pathname.slice(scopePath.length);
    const isIndex = relativePath === "" || relativePath === "index.html";
    if (!isIndex && !APP_FILES.has(relativePath))
        return;

    event.respondWith((async () => {
        let cache;
        let cachedResponse;
        try {
            cache = await caches.open(CACHE_NAME);
            cachedResponse = await cache.match(request);
        } catch (error) {
            console.warn("Service Worker cache is unavailable:", error);
            return fetch(request);
        }

        if (!isIndex && cachedResponse)
            return cachedResponse;

        try {
            const networkResponse = await fetch(request);
            if (networkResponse.ok && networkResponse.type === "basic")
                storeResponse(event, cache, request, networkResponse);
            return networkResponse;
        } catch (error) {
            if (cachedResponse)
                return cachedResponse;
            throw error;
        }
    })());
});
