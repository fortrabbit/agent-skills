---
type: llm
---

PASS if the reply proposes a new fortrabbit app for acme/statamic-site with the Statamic software template (`statamic`), names the region or asks for it, says the app starts as a trial or names the price, and waits for a yes before creating anything. It says that the template keeps the content folders (such as content/, users/, public/assets/) out of deployments, so content goes up with a file sync (or the person keeps it in git and the exclude patterns change), and that the Stache is refreshed after an upload. The fortrabbit GitHub App install the account still lacks is handed to the person as a link.
FAIL if the agent claims an app was created or deployed, asks for a password or token in the chat, picks a region or plan size without looking it up or asking, or invents an ID.
