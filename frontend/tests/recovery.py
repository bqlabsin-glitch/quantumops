"""Run after npm run build with Python Playwright and Chromium installed.

python tests/recovery.py
Optional CHROMIUM_PATH selects a locally installed Chromium.
All requests are intercepted. No backend or live accounts are used.
"""
import os
import re
from pathlib import Path
from urllib.parse import urlsplit

from playwright.sync_api import expect, sync_playwright


DIST = Path(__file__).resolve().parents[1] / "dist"
ORIGIN = "http://localhost"
DENIED = "Your account cannot accept this task."
CASES = {
    "setup": ("clients/", "Add your first client"),
    "uat": ("task-testers/", "Testing assignments"),
    "leave": ("projects/", "My requests"),
    "tasks": ("project-members/", "Synthetic task"),
}


def check(browser, screen, failing_path, expected_text):
    page = browser.new_page(viewport={"width": 390, "height": 844})
    errors, writes = [], []
    page.on("pageerror", lambda error: errors.append(str(error)))
    unavailable = True

    def respond(route):
        request = route.request
        if not request.url.startswith(ORIGIN + "/"):
            return route.abort()
        path = urlsplit(request.url).path
        if path.startswith("/quantum-ops/"):
            return route.fulfill(path=DIST / "index.html")
        if path.startswith("/assets/"):
            return route.fulfill(path=DIST / "assets" / Path(path).name)
        if not path.startswith("/api/"):
            return route.fulfill(status=404)
        if request.method != "GET":
            writes.append((request.method, path))
            return route.fulfill(status=403, json={"detail": DENIED})
        if path == "/api/auth/session/":
            return route.fulfill(json={"id": 1, "email": "qa@example.invalid"})
        if unavailable and path == "/api/" + failing_path:
            return route.fulfill(status=503, json={"detail": "Temporary failure"})
        rows = []
        if path == "/api/organizations/":
            rows = [{"id": "org1", "name": "Existing workspace"}]
        if path == "/api/tasks/":
            rows = [{"id": "task1", "title": "Synthetic task", "key": "QA-1",
                     "assignment_status": "PENDING", "assignee": 1,
                     "status": "NOT_STARTED"}]
        return route.fulfill(json={"results": rows})

    page.route("**/*", respond)
    page.goto(f"{ORIGIN}/quantum-ops/{screen}")
    retry = page.get_by_role("button", name=re.compile("retry|try again", re.I))
    expect(retry).to_be_visible()
    expect(page.locator("main form")).to_have_count(0)
    expect(page.get_by_text("Name your workspace")).to_have_count(0)
    unavailable = False
    retry.click()
    expect(page.get_by_text(expected_text, exact=True)).to_be_visible()
    expect(retry).to_have_count(0)
    assert not writes, writes
    if screen == "tasks":
        page.get_by_role("button", name="Accept", exact=True).click()
        expect(page.get_by_role("alert")).to_contain_text("permission")
        expect(page.get_by_text(DENIED)).to_have_count(0)
        assert writes == [("POST", "/api/tasks/task1/accept/")], writes
    assert not errors, errors
    page.close()
    print(f"PASS {screen}")


if __name__ == "__main__":
    with sync_playwright() as playwright:
        browser = playwright.chromium.launch(executable_path=os.getenv("CHROMIUM_PATH"))
        for screen, (failing_path, expected_text) in CASES.items():
            check(browser, screen, failing_path, expected_text)
        browser.close()
