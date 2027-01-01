# Software: detection, templates, local development

When an app is created, fortrabbit applies a software template: root path, environment variables in the names the software expects (mapped from the platform's `FORTRABBIT_DB_*` and `FORTRABBIT_MAIN_DOMAIN`), build and post deploy commands. Read the live values with `get_environment` instead of assuming them. `list_software_templates` lists what is supported.

## Detect the software

First match wins:

1. `wp-config.php` or `wp-content/` → WordPress
2. `craftcms/cms` in `composer.json` → Craft CMS (version 6 is built on Laravel)
3. `statamic/cms` → Statamic
4. `getkirby/cms` → Kirby
5. `getgrav/cache`, or `getgrav/grav` as the package name → Grav
6. `laravel/framework` or an `artisan` file → Laravel
7. `symfony/framework-bundle` → Symfony
8. Any other `composer.json` → plain PHP

With a GitHub repo, `detect_repository_stack` gives the matching software template directly (`softwareTemplateSlug`).

## Per software

| Software | Root path | Post deploy commands (template) | Production settings |
|---|---|---|---|
| Laravel | `public` | `php artisan migrate --force` | `APP_ENV=production`, `APP_DEBUG=false`, `APP_KEY` set by the template |
| Craft CMS 4, 5 | `web` | `php craft migrate/all`, `php craft project-config/apply`, `php craft clear-caches/all` | `CRAFT_ENVIRONMENT`, `CRAFT_DEV_MODE=false`, `CRAFT_ALLOW_ADMIN_CHANGES=false`, `CRAFT_SECURITY_KEY` |
| Craft CMS 6 | `public` | `php artisan migrate --force`, `php artisan craft:up`, `php artisan craft:clear-caches` | Laravel-style `APP_*` variables |
| Statamic | `public` | `php artisan migrate --force` | `APP_*` like Laravel |
| Kirby | code root | `rm -rf site/cache/*/pages` | `APP_MODE`, `APP_DEBUG` |
| Grav 1, 2 | code root | `mkdir -p` for the folders Grav needs and git does not hold | `GRAV_CONFIG=true`, `GRAV_CONFIG__system__errors__display=0` |
| Symfony | `public` | `cache:clear`, `assets:install public`, `doctrine:migrations:migrate` | `APP_ENV`, `APP_DEBUG`, `APP_SECRET`, `DATABASE_URL` |
| WordPress | code root | none | reads its own `wp-config.php` |

A debug switch depends on the software: Laravel and Statamic use `APP_DEBUG`, Craft CMS 4 and 5 use `CRAFT_DEV_MODE`, not `APP_DEBUG`. When the person names a variable the software does not read, say so and ask which one to set. Change it with `update_environment`, then restart or deploy: [mcp.md](mcp.md).

## Notes per software

- **Queue workers and scheduler** (Laravel, Statamic, Craft CMS): need the `jobs` component and a job per process; `frbit jobs list <env>` shows `Jobs: <count> of <limit>` (limit 0 means not booked, create answers 403). Commands must start with `php ` or `bash `. MCP: `create_job`. CLI:
  - Laravel queue worker: `frbit jobs create <env> --name queue --type worker --command "php artisan queue:work"`
  - Craft CMS queue runner: `frbit jobs create <env> --name queue --type worker --command "php craft queue/listen"`
  - Scheduler: `frbit jobs create <env> --name scheduler --type cron --interval minute --max-runtime 300 --command "php artisan schedule:run"`
  - Custom schedule: `--interval custom --expression "0 */2 * * *"`; a worker takes no `--interval`, `--expression` or `--max-runtime`. Stop one with `frbit jobs update <job> --inactive`.
- **Craft CMS**: project config in `config/project/` deploys with git; content and assets do not. Volumes on local disk need [files.md](files.md); the database needs [database.md](database.md).
- **Statamic, Kirby**: content is flat files. The templates exclude the content folders from deployments (Statamic: `content/`, `users/`, `public/assets/` and the folders under `resources/` that the Control Panel writes; Kirby: `content/`, `media/`, `site/accounts/`, `site/sessions/`, `data/`, among others), so a deployment neither overwrites nor updates them, unless a deploy file without these `excludePatterns` replaces them ([deploy.md](deploy.md#deploy-file)). Content edited locally reaches the live site with rsync, and the reverse: [files.md](files.md). Statamic watches content files only locally: after a push, `frbit ssh <env> -- php please stache:refresh`. The exclude patterns are not in the deploy file: `frbit environments get <env>`, or the dashboard under Deployment.
- **Statamic Git Automation** (Control Panel edits committed on the environment): not supported on fortrabbit. Don't set `STATAMIC_GIT_ENABLED` or run `git init` on an environment. Pull Control Panel edits down with [files.md](files.md) and commit them locally when the person keeps content in git. Committed content reaches the environment only without the exclude patterns: [git-github.md](git-github.md).
- **Grav**: the template excludes what Grav writes at runtime: `user/pages`, `user/accounts`, `user/data`, `user/config`, and `images`, `assets`, `cache`, `logs`, `tmp`, `backup`. Plugins and themes are code: install them locally and commit, since a deployment removes what the admin panel installed.
  - The repo holds the whole Grav project, not only `user/`. In `.gitignore`, write `/vendor` with the leading slash: plugins ship their own `vendor/` folders.
  - Keep the post deploy `mkdir -p` command, also in a deploy file: Grav answers 500 when `logs`, `backup`, `images`, `assets`, `user/pages` or `user/accounts` is missing.
  - The first deployment has no pages, config or accounts. Push `user/pages` and `user/config` ([files.md](files.md)) and create the admin account right away: with the admin plugin and no account, the site sends every visitor to the form that creates the first admin. The person runs `php bin/plugin login new-user -P b` in their own `frbit ssh <env>` session, so the password stays out of the chat.
  - Any config value can come from an environment variable, dots written as double underscores: `GRAV_CONFIG__plugins__email__mailer__engine=smtp`. The e-mail plugin defaults to `sendmail`, which fortrabbit does not have.
  - Grav 2 needs PHP 8.3 or newer.
- **WordPress**: usually deployed by rsync, not git. One `wp-config.php` can work locally and live: on fortrabbit, set `DB_NAME`, `DB_USER`, `DB_PASSWORD` and `DB_HOST` from the platform's `FORTRABBIT_DB_*` environment variables, with the local values as fallback, and `WP_HOME` and `WP_SITEURL` from `FORTRABBIT_MAIN_DOMAIN`. The variables exist only on the environment, so the file reads nothing from the person's machine.

  Show the diff and ask before editing an existing `wp-config.php`.

## Local development

Detect what exists before suggesting anything: `.ddev/config.yaml` (DDEV), `.lando.yml` (Lando), `docker-compose.yml`, `.devcontainer/`, Laravel Herd or Valet. Keep an existing setup.

Without one, propose DDEV and ask before setting it up; another local setup the person prefers is fine too. Match the environment: `frbit environments get <env> --json` shows `phpVersion` and `rootPath`, the folder the web server serves.

```shell
ddev config --project-type=<type> --php-version=<phpVersion> --docroot=<rootPath>
ddev start
```

- `<type>`: `craftcms`, `laravel` (also for Statamic), `wordpress`, else `php`.
- `rootPath` empty or missing: leave out `--docroot`; DDEV then serves the project root, like the environment.
- `phpVersion` missing: leave out `--php-version` and tell the person which version DDEV picked.

Kirby and Statamic without a database also run on `php -S localhost:8000 -t public` (Kirby: without `-t`).

New project from scratch: install the software locally first (`composer create-project craftcms/craft .`, `laravel new`, …), commit it, then continue with [boarding.md](boarding.md).
