# Git and GitHub

A GitHub repo maps to an app, a branch to an environment. Pushes to the connected branch deploy through the fortrabbit GitHub App.

## Check what exists

```shell
git rev-parse --git-dir && git remote get-url origin && git branch --show-current
gh auth status          # GitHub CLI, optional but handy
```

Then `get_you`: `gitAccountConnected` and `gitInstallationAccounts` (the GitHub accounts and organizations the app is installed on). `list_git_repositories` shows which repos fortrabbit can see and which app each one is connected to.

## No repo yet

Ask before creating anything on GitHub.

```shell
git init && git add -A && git commit -m "Initial commit"
gh repo create <name> --private --source=. --remote=origin --push
```

Check `.gitignore` first: `.env`, `vendor/`, `node_modules/` and upload folders stay out of git. Statamic and Kirby: the template excludes the content folders from deployments ([software.md](software.md)), so content committed to git never reaches the environment. Add those folders to `.gitignore` and sync them with [files.md](files.md), or, when the person wants content in git, remove the folders from the exclude patterns after a yes.

Without `gh`, or when the person prefers the browser: they create an empty repo at `https://github.com/new` (no README, no license, so the first push does not conflict) and give you its `owner/repo`. Then:

```shell
git remote add origin git@github.com:<owner>/<repo>.git
git push -u origin "$(git branch --show-current)"
```

Use the `https://github.com/<owner>/<repo>.git` URL instead when the person has no SSH key on GitHub.

## Install the fortrabbit GitHub App

Needed once per GitHub account or organization. The person installs it at `https://github.com/apps/fortrabbit` (or during sign-up with GitHub), picks the account and grants the repos. Then call `get_you` again to confirm instead of waiting for "done". A repo of an organization appears only after the app is installed on that organization.

## Connect the repo

- New app: `create_app` with `initialEnvironment.deployment.git` (repository and branch): [mcp.md](mcp.md).
- New environment for another branch, e.g. staging: `create_environment` with `git`.
- Change the branch of an existing environment: `update_environment` with `git` holding the new `branch` and the current `directory` from `get_environment`, after a yes. The next push to that branch deploys. With a deploy file the change is refused: the person changes the branch in the dashboard.

Then deploy: [deploy.md](deploy.md).

## Notes

- Every push to the connected branch deploys, whoever pushed it. The person can limit that to app developers with the deployment permission setting in the dashboard.
- Uninstalling the GitHub App on GitHub stops all deployments of the connected apps.
