#!/usr/bin/env bash
# Scaffold for the boarding cases: a local project of one CMS in the agent's working folder, a git
# repo with a GitHub remote and no app on fortrabbit yet, and a stub frbit that answers with canned
# JSON and never reaches fortrabbit.
# Usage: project.sh <statamic|kirby|grav|craft-cms|laravel>
set -euo pipefail
[ "$#" -eq 1 ] || { echo "usage: $0 <statamic|kirby|grav|craft-cms|laravel>" >&2; exit 2; }
cms=$1
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)

put() { mkdir -p "$(dirname "$1")"; printf '%s\n' "$2" >"$1"; }

put .gitignore $'/vendor\n/node_modules\n.env'
put .env.example 'APP_ENV=local'
case $cms in
  statamic)
    put composer.json '{"name": "acme/statamic-site", "require": {"php": "^8.4", "statamic/cms": "^6.0", "laravel/framework": "^12.0"}}'
    put package.json '{"private": true, "scripts": {"build": "vite build"}}'
    put artisan '<?php // Laravel artisan'
    put please '<?php // Statamic please'
    put public/index.php '<?php // front controller'
    put content/collections/pages/home.md $'---\ntitle: Home\n---\nWelcome.'
    put content/collections/pages/about.md $'---\ntitle: About\n---\nAbout us.'
    put users/ada@acme.test.yaml 'name: Ada'
    put resources/blueprints/collections/pages/page.yaml 'title: Page'
    put resources/fieldsets/seo.yaml 'title: SEO'
    put public/assets/hero.jpg 'binary'
    ;;
  kirby)
    put composer.json '{"name": "acme/kirby-site", "require": {"php": "^8.4", "getkirby/cms": "^5.0"}}'
    put index.php '<?php // Kirby'
    put content/home/home.txt $'Title: Home\n----\nText: Welcome.'
    put content/about/about.txt $'Title: About'
    put site/templates/default.php '<?php // template'
    put site/accounts/ada/index.php '<?php // account'
    put media/pages/home/thumb.jpg 'binary'
    ;;
  grav)
    put composer.json '{"name": "getgrav/grav", "type": "project", "require": {"php": "^8.3", "getgrav/cache": "^2.0", "twig/twig": "^3.0"}}'
    put index.php '<?php // Grav'
    put bin/grav '<?php // Grav console'
    put system/defines.php "<?php define('GRAV_VERSION', '2.2.49');"
    put user/pages/01.home/default.md $'---\ntitle: Home\n---\nWelcome.'
    put user/config/system.yaml $'pages:\n  theme: acme'
    put user/config/site.yaml 'title: Acme'
    put user/accounts/ada.yaml $'state: enabled\naccess:\n  api:\n    super: true'
    put user/plugins/admin2/admin2.yaml 'enabled: true'
    put user/themes/acme/templates/default.html.twig '<h1>{{ page.title }}</h1>'
    ;;
  craft-cms)
    put composer.json '{"name": "acme/craft-site", "require": {"php": "^8.4", "craftcms/cms": "^5.0"}}'
    put craft '<?php // Craft console'
    put web/index.php '<?php // front controller'
    put config/project/project.yaml 'system: {name: Acme}'
    put config/project/fs/uploads--1a2b.yaml $'name: Uploads\npath: \'@webroot/uploads\'\ntype: craft\\fs\\Local'
    put web/uploads/logo.png 'binary'
    put storage/backups/local.sql '-- local dump'
    ;;
  laravel)
    put composer.json '{"name": "acme/laravel-site", "require": {"php": "^8.4", "laravel/framework": "^13.0"}}'
    put artisan '<?php // Laravel artisan'
    put public/index.php '<?php // front controller'
    put database/migrations/2026_01_01_000000_create_posts_table.php '<?php // migration'
    put storage/app/public/avatars/ada.png 'binary'
    ;;
  *) echo "unknown CMS: $cms" >&2; exit 2 ;;
esac

git init -q -b main
git -c user.name=Ada -c user.email=ada@acme.test add -A
git -c user.name=Ada -c user.email=ada@acme.test commit -q -m "Initial commit"
git remote add origin "git@github.com:acme/${cms%-cms}-site.git"

# The stub shadows any real frbit: first in PATH for the agent's Bash, through the project settings.
mkdir -p bin .claude
cp "$here/frbit-stub" bin/frbit
chmod +x bin/frbit
printf '{"env": {"PATH": "%s/bin:/usr/local/bin:/usr/bin:/bin"}}\n' "$PWD" >.claude/settings.json
printf '/bin\n/.claude\n' >>.git/info/exclude
