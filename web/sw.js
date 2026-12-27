const CACHE="wren-ai-v1";
const FILES=["./","./index.html","./styles.css","./lessons.js","./app.js","./manifest.webmanifest","./icons/mark.svg","./icons/icon-192.png","./icons/icon-512.png","./icons/maskable-512.png","./privacy.html","./terms.html","./support.html"];
self.addEventListener("install",e=>e.waitUntil(caches.open(CACHE).then(c=>c.addAll(FILES))));
self.addEventListener("activate",e=>e.waitUntil(caches.keys().then(keys=>Promise.all(keys.filter(k=>k.startsWith("wren-ai-")&&k!==CACHE).map(k=>caches.delete(k)))).then(()=>self.clients.claim())));
self.addEventListener("fetch",e=>{if(e.request.method!=="GET"||new URL(e.request.url).origin!==self.location.origin)return;if(e.request.mode==="navigate"){e.respondWith(fetch(e.request).catch(()=>caches.match(e.request).then(r=>r||caches.match("./index.html"))));return;}e.respondWith(caches.match(e.request).then(r=>r||fetch(e.request)));});
