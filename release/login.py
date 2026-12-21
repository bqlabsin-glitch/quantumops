"""Run in frontend after build. Only serve local files."""
import os
from pathlib import Path
from urllib.parse import urlsplit
from playwright.sync_api import sync_playwright, expect

with sync_playwright() as pw:
    browser = pw.chromium.launch(executable_path=os.getenv("CHROMIUM_PATH"))
    page = browser.new_page(viewport={"width": 390, "height": 844})
    errors = []
    page.on("pageerror", lambda e: errors.append(str(e)))

    def serve(route):
        url = urlsplit(route.request.url)
        if url.netloc != "localhost":
            return route.abort()
        if url.path.startswith("/assets/"):
            return route.fulfill(path=Path("dist/assets") / Path(url.path).name)
        if url.path == "/quantum-ops/login":
            return route.fulfill(path=Path("dist/index.html"))
        route.abort()

    page.route("**/*", serve)
    page.goto("http://localhost/quantum-ops/login")
    for kind in ("email", "password"):
        expect(page.locator(f'input[type="{kind}"]')).to_be_visible()
    expect(page.get_by_role("button", name="Sign in securely")).to_be_visible()
    assert not errors, errors
    browser.close()
