const CACHE="wren-ai-91697215fb38d20a71c6";
const FILES=["./","./index.html","./styles.css","./lessons.js","./app.js","./workspace.js","./portal.js","./manifest.webmanifest","./icons/mark.svg","./icons/icon-192.png","./icons/icon-512.png","./icons/maskable-512.png","./privacy.html","./terms.html","./support.html"];
self.addEventListener("install",event=>event.waitUntil(caches.open(CACHE).then(cache=>cache.addAll(FILES.map(path=>new Request(path,{cache:"reload"}))))));
self.addEventListener("activate",event=>event.waitUntil(caches.keys().then(keys=>Promise.all(keys.filter(key=>key.startsWith("wren-ai-")&&key!==CACHE).map(key=>caches.delete(key)))).then(()=>self.clients.claim())));
self.addEventListener("fetch",event=>{
  const url=new URL(event.request.url);
  if(event.request.method!=="GET"||url.origin!==self.location.origin||!url.href.startsWith(self.registration.scope))return;
  if(event.request.mode==="navigate"){
    event.respondWith(fetch(event.request).catch(async()=>{
      const cache=await caches.open(CACHE);
      return await cache.match(event.request,{ignoreSearch:true}) || await cache.match("./index.html") || new Response("Offline",{status:503});
    }));return;
  }
  event.respondWith(caches.open(CACHE).then(cache=>cache.match(event.request)).then(response=>response||fetch(event.request)));
});
