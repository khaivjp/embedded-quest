"""Exercise the exported canvas through real mouse/touch events and restart Chromium."""
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
import os
from pathlib import Path
from tempfile import TemporaryDirectory
from threading import Thread
from playwright.sync_api import sync_playwright

root = Path(__file__).resolve().parents[1]
http = ThreadingHTTPServer(("127.0.0.1", 0), partial(SimpleHTTPRequestHandler, directory=root / "dist"))
Thread(target=http.serve_forever, daemon=True).start()
url = f"http://127.0.0.1:{http.server_port}/web/"
# Read Godot's exported user:// records through the browser's IndexedDB API.
read_state = """async () => {
 const dbs = await indexedDB.databases();
 const dbName = dbs.find(db => db.name.includes('userfs'))?.name;
 if (!dbName) return null;
 return await new Promise((resolve,reject) => {
 const req = indexedDB.open(dbName);
 req.onsuccess = () => {
  const db = req.result, records = db.transaction('FILE_DATA').objectStore('FILE_DATA');
  const iter = records.openCursor(), saves = [];
  iter.onsuccess = () => {
   const c = iter.result;
   if (!c) { db.close(); resolve(saves.sort((a,b)=>b.revision-a.revision)[0]?.state); return; }
   if (/bench_[01]\\.json$/.test(c.key)) saves.push(JSON.parse(new TextDecoder().decode(c.value.contents)));
   c.continue();
  };
  iter.onerror = () => reject(iter.error);
 }; req.onerror = () => reject(req.error);
 });
}"""
with sync_playwright() as pw:
    for width, height, points, mobile in [
        (1180,760,[(824,231),(150,434),(337,482),(948,361)], False),
        (390,844,[(108,580),(97,241),(183,263),(191,710)], True),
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
            for x,y in points:
                if mobile: page.touchscreen.tap(x,y)
                else: page.mouse.click(x,y)
                page.wait_for_timeout(180)
            page.wait_for_function("async () => (await ("+read_state+")())?.stage === 'diagnose'",timeout=20000)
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
            data = page.evaluate(read_state)
            assert data["stage"]=="diagnose" and data["reading"]=="3.30 V", data
            # Prove the restored scene accepts its next action while entirely offline.
            if mobile: page.touchscreen.tap(190,615)
            else: page.mouse.click(948,293)
            page.wait_for_function("async () => (await ("+read_state+")())?.stage === 'repair'",timeout=15000)
            assert not errors, errors
            browser.close()
            print(f"PASS restart and persisted TP1 measurement at {width}x{height}",flush=True)
http.shutdown()
