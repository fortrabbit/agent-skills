# Git and GitHub

A GitHub repo maps to an app, a branch to an environment. Pushes to the connected branch deploy through the fortrabbit GitHub App.

## Check what exists

```shell
git rev-parse --git-dir && git remote get-url origin && git branch --show-current
gh auth status          # GitHub CLI, optional but handy
```

Then `get_you`: `gitAppInstalled` and `gitInstallationAccounts` (the GitHub accounts and organizations the fortrabbit GitHub App is installed on; CLI: `frbit git installations --json`). `list_git_repositories` (CLI: `frbit git repositories`) shows which repos the app can access and which app each one is connected to.

## No repo yet

Ask before creating anything on GitHub.

```shell
git init && git add -A && git commit -m "Initial commit"
gh repo create <name> --private --source=. --remote=origin --push
```

Check `.gitignore` first: `.env`, `vendor/`, `node_modules/` and upload folders stay out of git. Statamic, Kirby and Grav: the template excludes the content folders from deployments ([software.md](software.md)), so content committed to git never reaches the environment. Add those folders to `.gitignore` and sync them with [files.md](files.md), or, when the person wants content in git, remove the folders from the exclude patterns after a yes.

Without `gh`, or when the person prefers the browser: they create an empty repo at `https://github.com/new` (no README, no license, so the first push does not conflict) and give you its `owner/repo`. Then:

```shell
git remote add origin git@github.com:<owner>/<repo>.git
git push -u origin "$(git branch --show-current)"
```

Use the `https://github.com/<owner>/<repo>.git` URL instead when the person has no SSH key on GitHub.

## Install the fortrabbit GitHub App

Needed once per GitHub account or organization that owns a repo to deploy. Sign-up with GitHub does not install it. `get_you` always lists the optional step `install_git_app`; its `done` says whether an installation is active. People usually meet it when they create their first app.

The app is missing for a repo when `get_you` has `gitAppInstalled: false`, or the repo's owner is not in `gitInstallationAccounts`. Installed on the owner but the repo is missing from `list_git_repositories`: the installation covers only selected repos. The person grants the app access to the repo on GitHub, with "Manage on GitHub" on the dashboard's GitHub App tab (`https://dash.fortrabbit.com/you/git-apps`).

The install is the person's step in the browser. Show them the `install_git_app` URL, or run `frbit git install --no-browser` in the background and show the URL it prints: it waits up to 15 minutes for the installation. The dashboard page lets GitHub authorize repository access first when needed, then opens GitHub's install screen, where the person picks the account or organization and the repos. Then call `get_you` (or `frbit git installations --json`) to confirm instead of waiting for "done". A repo of another account or organization needs one more installation there: `frbit git install --add`.

When every installation is suspended, the `install_git_app` instruction asks the person to unsuspend the fortrabbit GitHub App on GitHub, and its URL is the dashboard's GitHub App tab.

## Connect the repo

- New app: `create_app` with `initialEnvironment.deployment.git` (repository and branch): [mcp.md](mcp.md).
- New environment for another branch, e.g. staging: `create_environment` with `git`.
- Change the branch of an existing environment: `update_environment` with `git` holding the new `branch` and the current `directory` from `get_environment`, after a yes. The next push to that branch deploys. With a deploy file the change is refused: the person changes the branch in the dashboard.

Then deploy: [deploy.md](deploy.md).

## Notes

- Every push to the connected branch deploys, whoever pushed it. The person can limit that to app developers with the deployment permission setting in the dashboard.
- Uninstalling the fortrabbit GitHub App on GitHub stops all deployments of the connected apps.
