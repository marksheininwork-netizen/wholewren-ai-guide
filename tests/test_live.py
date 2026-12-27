"""Verify deployed source bytes, service-worker activation, and offline navigation."""
import hashlib,pathlib,time,urllib.request
from playwright.sync_api import sync_playwright
root=pathlib.Path(__file__).resolve().parents[1]/"web"
base="https://marksheininwork-netizen.github.io/wholewren-ai-guide/"
paths=["index.html","app.js","workspace.js","portal.js","lessons.js","styles.css","manifest.webmanifest","sw.js","privacy.html","terms.html","support.html"]
for attempt in range(10):
    mismatch=[]
    for name in paths:
        try:
            with urllib.request.urlopen(urllib.request.Request(base+name+"?release="+hashlib.sha256((root/name).read_bytes()).hexdigest()[:16],headers={"Cache-Control":"no-cache"}),timeout=12) as r:
                if r.status!=200 or r.read()!=(root/name).read_bytes(): mismatch.append(name)
        except Exception: mismatch.append(name)
    if not mismatch: break
    print("Waiting for exact deployment:",mismatch,flush=True)
    time.sleep(20)
assert not mismatch, f"Live revision mismatch: {mismatch}"
print("Exact live source assets verified:",len(paths))
with sync_playwright() as p:
    browser=p.chromium.launch(args=["--no-sandbox"])
    context=browser.new_context(viewport={"width":390,"height":844})
    page=context.new_page()
    assert page.goto(base,timeout=30000).status==200
    for _ in range(60):
        if page.evaluate("() => navigator.serviceWorker.controller !== null"):
            break
        time.sleep(0.5)
    else:
        raise AssertionError("Live worker did not activate")
    print("Activated live worker:",page.evaluate("navigator.serviceWorker.controller.scriptURL"))
    context.set_offline(True)
    page.reload(timeout=30000)
    page.get_by_role("button",name="Academy",exact=True).click()
    page.get_by_text("Learn AI, one step at a time.").wait_for(state="visible",timeout=15000)
    page.get_by_role("button",name="Learn",exact=True).click()
    page.get_by_role("heading",name="Learn at your pace").wait_for(state="visible",timeout=15000)
    page.get_by_role("button",name="Practice",exact=True).click()
    page.get_by_role("heading",name="Make your own prompt.").wait_for(state="visible",timeout=15000)
    page.get_by_role("button",name="Write",exact=True).click()
    page.get_by_role("button",name="Save to toolkit").click()
    page.get_by_role("button",name="Saved",exact=True).click()
    page.locator(".saved-text").first.wait_for(state="visible",timeout=15000)
    assert page.get_by_text("Draft a friendly email",exact=False).count()>0
    print("Live offline home, lessons, practice and saved prompts verified.")
    browser.close()
