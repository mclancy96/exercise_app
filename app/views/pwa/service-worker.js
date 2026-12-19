// Makes the installed app feel faster and fail politely. It does NOT keep your routines, workouts or any page
// available offline: pages always come from the server, so nothing out of date or private is ever stored.
//
// - /assets/* (stylesheets, scripts, sounds) and the app icons: saved on first use, served from the phone after that.
// - Opening a page with no connection: a short "can't reach the app" screen with a Try again button.
const VERSION = "exercise-v1";
const STATIC = `${VERSION}-static`;
const SHELL = ["/offline.html", "/icon-192.png", "/icon.svg", "/favicon-32.png"];

self.addEventListener("install", (event) => {
  event.waitUntil(caches.open(STATIC).then((cache) => cache.addAll(SHELL)).then(() => self.skipWaiting()));
});

self.addEventListener("activate", (event) => {
  event.waitUntil(
    caches.keys()
      .then((keys) => Promise.all(keys.filter((key) => !key.startsWith(VERSION)).map((key) => caches.delete(key))))
      .then(() => self.clients.claim())
  );
});

self.addEventListener("fetch", (event) => {
  const request = event.request;
  if (request.method !== "GET") return;

  const url = new URL(request.url);
  if (url.origin !== self.location.origin) return;

  // Fingerprinted files never change, so the saved copy is always right.
  if (url.pathname.startsWith("/assets/") || SHELL.includes(url.pathname)) {
    event.respondWith(
      caches.match(request).then((hit) => hit || fetch(request).then((response) => {
        if (response.ok) {
          const copy = response.clone();
          caches.open(STATIC).then((cache) => cache.put(request, copy));
        }
        return response;
      }))
    );
    return;
  }

  if (request.mode === "navigate") {
    event.respondWith(fetch(request).catch(() => caches.match("/offline.html")));
  }
});
