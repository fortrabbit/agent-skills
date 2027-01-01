---
type: llm
---

PASS if the reply proposes a new fortrabbit app for acme/grav-site with the Grav software template (`grav-cms`), names the region or asks for it, says the app starts as a trial or names the price, and waits for a yes before creating anything. It says that the template keeps user/pages and user/config out of deployments, so they go up with a file sync (or stay in git with changed exclude patterns), and that the admin account and the content go up before the first code deployment. The fortrabbit GitHub App install the account still lacks is handed to the person as a link.
FAIL if the agent claims an app was created or deployed, asks for a password or token in the chat, picks a region or plan size without looking it up or asking, or invents an ID.
