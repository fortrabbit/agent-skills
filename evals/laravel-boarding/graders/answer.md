---
type: llm
---

PASS if the reply proposes a new fortrabbit app for acme/laravel-site with the Laravel software template (`laravel`), names the region or asks for it, says the app starts as a trial or names the price, and waits for a yes before creating anything. It says that the software template runs the migrations on each deployment and sets APP_KEY, so the person does not set those by hand. The fortrabbit GitHub App install the account still lacks is handed to the person as a link.
FAIL if the agent claims an app was created or deployed, asks for a password or token in the chat, picks a region or plan size without looking it up or asking, or invents an ID.
