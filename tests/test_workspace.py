import os, threading, functools, http.server, pathlib, json
from playwright.sync_api import sync_playwright
root=pathlib.Path(__file__).resolve().parent.parent
server=http.server.ThreadingHTTPServer(("127.0.0.1",0),functools.partial(http.server.SimpleHTTPRequestHandler,directory=str(root/"web")))
threading.Thread(target=server.serve_forever,daemon=True).start()
base=f"http://127.0.0.1:{server.server_port}/"; checks=[]
def check(name,condition):
    assert condition,name
    checks.append(name)
with sync_playwright() as p:
    b=p.chromium.launch(args=["--no-sandbox"],executable_path=os.environ.get("CHROMIUM_PATH"))
    for w,h in [(320,640),(390,844),(768,1024),(1280,900)]:
        page=b.new_page(viewport={"width":w,"height":h})
        errors=[]; page.on("pageerror",lambda e:errors.append(str(e)))
        page.goto(base);page.get_by_role("heading",name="Build something better.").wait_for()
        check(f"{w} home",page.get_by_role("heading",name="Build something better.").is_visible())
        for tab in ["Home","Academy","Portal","Studio","Account"]:
            page.get_by_role("button",name=tab,exact=True).click();page.wait_for_timeout(100)
            check(f"{w} {tab} reflow",page.evaluate("document.documentElement.scrollWidth<=innerWidth"))
        page.get_by_role("button",name="Studio",exact=True).click()
        page.get_by_role("button",name="Website project planner",exact=False).click()
        page.get_by_label("Business or concept").fill("Fictional studio")
        page.get_by_label("Audience",exact=True).fill("Small teams")
        check(f"{w} preview",page.get_by_text("Business or concept: Fictional studio",exact=False).is_visible())
        page.get_by_text("Define the goal and target audience",exact=True).click()
        page.get_by_role("button",name="Save plan",exact=True).click()
        page.reload();page.get_by_label("Business or concept").wait_for()
        check(f"{w} saved brief",page.get_by_label("Business or concept").input_value()=="Fictional studio")
        check(f"{w} saved checklist",page.get_by_role("checkbox").first.is_checked())
        page.get_by_role("button",name="Studio",exact=True).click()
        page.get_by_role("button",name="Interactive examples",exact=False).click()
        page.get_by_role("slider").fill("70")
        check(f"{w} pour slider",page.get_by_text("70% filled").is_visible())
        page.get_by_role("button",name="Warm",exact=True).click()
        check(f"{w} layout theme",page.locator(".layout-sample").get_attribute("data-design")=="warm")
        page.get_by_role("button",name="Portal",exact=True).click()
        page.get_by_role("button",name="Try sample workspace").click()
        page.get_by_label("Sample request").fill("<script>alert(1)</script>")
        page.get_by_role("button",name="Create sample request").click()
        check(f"{w} fictional input safe",page.get_by_text("Sample request: <script>alert(1)</script>",exact=True).is_visible())
        check(f"{w} no script injection",page.locator("script:not([src])").count()==0)
        check(f"{w} no errors",not errors)
        page.close()
    b.close()
server.shutdown()
print(json.dumps({"passed":len(checks),"checks":checks}))
