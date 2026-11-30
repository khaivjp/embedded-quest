"""Play Chip Quest in desktop and touch layouts. Verify learning records and resume."""
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from threading import Thread
import os
from playwright.sync_api import sync_playwright

root = Path(__file__).resolve().parents[1]
server = ThreadingHTTPServer(("127.0.0.1", 0), partial(SimpleHTTPRequestHandler, directory=root))
Thread(target=server.serve_forever, daemon=True).start()
with sync_playwright() as driver:
    browser = driver.chromium.launch(executable_path=os.environ.get("CHROME_BIN", "/usr/bin/chromium"),
                                     args=["--no-sandbox"])
    for touch in [False, True]:
        ctx = browser.new_context(viewport={"width":390 if touch else 1180,"height":844},
                                  has_touch=touch, is_mobile=touch, reduced_motion="reduce")
        page = ctx.new_page()
        errors = []
        page.on("pageerror", lambda err: errors.append(str(err)))
        page.goto(f"http://127.0.0.1:{server.server_port}/english/")
        def press(locator):
            locator.tap() if touch else locator.click()
        def current():
            return page.evaluate("""() => {
                const r=state.sessions[state.active], c=byId[r.ids[r.index]];
                const answer=r.phase===0?c.term:c.answers[0];
                return {card:c.id, solution:r.order.indexOf(answer), options:r.order};
            }""")
        def solve():
            press(page.locator(".option").nth(current()["solution"]))
            press(page.locator("#next"))
        assert page.locator(".specimen svg").count()==1
        start = current()
        press(page.locator(".option").nth((start["solution"]+1)%3))
        assert page.locator(".wrong:disabled").count()==1
        page.reload()
        assert current()==start and page.locator(".wrong:disabled").count()==1
        solve()
        assert page.locator("h2[lang=en]").text_content().find("___")>=0
        solve()
        press(page.locator('[data-deck="review"]'))
        assert current()["card"]==start["card"]
        solve()
        solve()
        assert page.locator(".done").count()==1 and page.locator("#count").text_content()=="1/18"
        for deck in range(3):
            press(page.locator(f'[data-deck="{deck}"]'))
            while page.locator(".option").count():
                solve()
        assert page.locator("#count").text_content()=="18/18"
        press(page.locator("#book"))
        assert page.locator("dialog[open] .entry svg").count()==18
        assert page.evaluate("document.documentElement.scrollWidth<=innerWidth")
        press(page.locator("#close"))
        page.reload()
        assert page.locator("#count").text_content()=="18/18"
        assert not errors, errors
        ctx.close()
        print("PASS English game", "touch" if touch else "desktop", flush=True)
    browser.close()
server.shutdown()
