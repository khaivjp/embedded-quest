"""Exercise the exported canvas through real mouse/touch events and restart Chromium."""
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
import os
import time
from pathlib import Path
from tempfile import TemporaryDirectory
from threading import Thread
from playwright.sync_api import sync_playwright

root = Path(__file__).resolve().parents[1]
http = ThreadingHTTPServer(("127.0.0.1", 0), partial(SimpleHTTPRequestHandler, directory=root / "dist"))
Thread(target=http.serve_forever, daemon=True).start()
url = f"http://127.0.0.1:{http.server_port}/web/"
# Use the newest checkpoint across the synchronous mirror and Godot’s filesystem, as the game does.
read_state = """async () => {
 const saves = [0,1].map(i => localStorage.getItem('embedded-quest.v1.' + i))
     .filter(Boolean).map(item => JSON.parse(item));
 const newest = () => saves.sort((a,b) => b.revision - a.revision)[0]?.state;
 const dbs = await indexedDB.databases();
 const dbName = dbs.find(db => db.name.includes('userfs'))?.name;
 if (!dbName) return newest();
 return await new Promise((resolve,reject) => {
 const req = indexedDB.open(dbName);
 req.onsuccess = () => {
  const db = req.result, records = db.transaction('FILE_DATA').objectStore('FILE_DATA');
  const iter = records.openCursor();
  iter.onsuccess = () => {
   const c = iter.result;
   if (!c) { db.close(); resolve(newest()); return; }
   if (/bench_[01]\\.json$/.test(c.key)) saves.push(JSON.parse(new TextDecoder().decode(c.value.contents)));
   c.continue();
  };
  iter.onerror = () => reject(iter.error);
 }; req.onerror = () => reject(req.error);
 });
}"""
def await_state(page, key, expected, timeout=25):
    # Wait on completed IndexedDB reads, independently of rendering frame rate.
    deadline = time.monotonic() + timeout
    last = None
    while time.monotonic() < deadline:
        last = page.evaluate(read_state)
        if last and last.get(key) == expected:
            return last
        page.wait_for_timeout(200)
    raise AssertionError(f"Expected {key}={expected}, got {last}")

with sync_playwright() as pw:
    for width, height, points, mobile in [
        (1180,760,[(94,616),(230,380),(434,409),(410,616)], False),
        (390,844,[(94,658),(57,357),(135,368),(57,704)], True),
    ]:
        with TemporaryDirectory() as profile:
            def launch():
                return pw.chromium.launch_persistent_context(profile,
                    executable_path=os.environ.get("CHROME_BIN","/usr/bin/chromium"),
                    args=["--no-sandbox","--use-angle=swiftshader","--enable-unsafe-swiftshader"],
                    viewport={"width":width,"height":height}, device_scale_factor=2 if mobile else 1,
                    has_touch=mobile, is_mobile=mobile)
            browser = launch()
            page = browser.new_page()
            errors = []
            page.on("pageerror", lambda error: errors.append(str(error)))
            page.goto(url)
            page.wait_for_selector("#status", state="detached", timeout=90000)
            page.wait_for_timeout(700)
            if mobile: page.touchscreen.tap(width//2,height//2)
            else: page.keyboard.press("e")
            await_state(page,"location","bench")
            # Godot rebuilds the panel after each input. Wait for its checkpoint
            # and the next rendered frame before sending the following action.
            checkpoints = [("mode","V DC"), ("black","GND"), ("red","TP1"), ("stage","diagnose")]
            for (x,y),(field,value) in zip(points,checkpoints):
                for attempt in range(3):
                    if mobile: page.touchscreen.tap(x,y)
                    else: page.mouse.click(x,y)
                    try:
                        await_state(page,field,value,timeout=6)
                        break
                    except AssertionError:
                        if attempt == 2: raise
                page.evaluate("() => new Promise(resolve => requestAnimationFrame(() => requestAnimationFrame(resolve)))")
            await_state(page,"stage","diagnose")
            page.evaluate("navigator.serviceWorker.ready.then(() => true)")
            browser.close()
            browser = launch()
            browser.set_offline(True)
            page = browser.new_page()
            page.on("pageerror", lambda error: errors.append(str(error)))
            page.goto(url)
            page.wait_for_selector("#status",state="detached",timeout=90000)
            page.wait_for_timeout(400)
            assert page.locator("canvas").count() == 1, "Offline game shell missing"
            data = await_state(page,"stage","diagnose")
            assert data["stage"]=="diagnose" and data["reading"]=="3.30 V", data
            # Prove the restored scene accepts its next action while entirely offline.
            if mobile: page.touchscreen.tap(195,683)
            else: page.mouse.click(586,670)
            await_state(page,"stage","repair")
            assert not errors, errors
            browser.close()
            print(f"PASS restart and persisted TP1 measurement at {width}x{height}",flush=True)
http.shutdown()
