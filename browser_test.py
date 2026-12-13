"""Optional: Python + Playwright + Chromium, with the book already running."""
from playwright.sync_api import sync_playwright, expect
import shutil

with sync_playwright() as pw:
    browser = pw.chromium.launch(executable_path=shutil.which("chromium"))
    page = browser.new_page()
    page.set_default_timeout(4000)
    errors = []
    page.on("pageerror", lambda e: errors.append(str(e)))
    page.goto("http://127.0.0.1:8787/")
    for n in range(8):
        page.locator("nav a").nth(n).click()
        expect(page.locator("nav .active")).to_have_attribute("href", f"#{n+1}")
        assert not page.locator("details[open]").count()
        if n in (1, 5):
            page.select_option("#guess", "403")
            for i in range(2):
                page.click("#steps button")
                expect(page.locator("#steps table")).to_have_count(i+1)
            codes = page.locator("#steps tbody tr:nth-child(4) td:nth-child(3)").all_text_contents()
            assert codes == (["403","200"] if n == 1 else ["200","403"])
            page.locator("#steps summary").first.click()
            expect(page.locator("#steps pre").first).to_contain_text("9101")
        page.locator("header a").click()
        page.fill("#note", "予想")
        for i in range(2 if n < 7 else 0):
            page.locator("[data-mode]").nth(i).click()
            expect(page.locator("#logs pre").first).to_contain_text("HTTP 200")
        page.click("#src summary")
        page.wait_for_selector("#ruby span")
        if n == 5:
            page.select_option("#src select", "practice.rb")
            expect(page.locator("#ruby")).to_contain_text("def authorize")
        page.click("#solution summary")
        assert page.locator("#solution pre").count() == (4 if n in (1,5) else 3)
        page.click("#finish")
        page.reload()
        assert page.input_value("#note") == "予想"
        assert "✓" in page.inner_text("#finish")
        page.click("#reset")
        assert page.input_value("#note") == ""
        print("PASS", page.inner_text("h1"))
    page.set_viewport_size({"width":390, "height":844})
    page.goto("http://127.0.0.1:8787/#1")
    page.wait_for_selector("svg",state="attached")
    assert page.evaluate("document.documentElement.scrollWidth <= innerWidth")
    assert not errors, errors
    browser.close()
