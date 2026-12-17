# Deployment

## Target

| | |
| --- | --- |
| Server | Shared hosting; connection values: ask the maintainer |
| Domain | `https://optcg.ch` |
| Checkout | `/optcg.ch` (chroot, `~` is `/`) |
| Document root | `optcg.ch/public` |
| PHP | domain 8.5 (FPM, Apache); no PHP runs over SSH |
| Database | none |
| Git remote on the server | `git@github-optcg:ditshej/optcg.ch.git` |
| Deploy key | `~/.ssh/optcg-deploy` on the server, read-only on GitHub (named after the hosting account) |

## Deploy

```bash
cp .env.deploy.example .env.deploy   # once, values: ask the maintainer
./deploy.sh          # newest release tag (v*)
./deploy.sh v1.2.0   # a given release tag
```

Requirements on the Mac: PHP 8.5, Composer, rsync, and the SSH key for the
server.

What happens:

1. `deploy.sh` fetches the tags from GitHub and takes the newest `v*` tag
   (or the one given).
2. It runs `composer install --no-dev --optimize-autoloader` in a temporary
   directory, with `composer.json`, `composer.lock` and `src/` of that tag.
   The local `vendor/` (with dev packages) is not touched.
3. It uploads that `vendor/` with `rsync --delete` to the server.
4. It runs `_deploy.sh` on the server over SSH: clean working tree check,
   fetch the tags, check the tag out (detached).

`main` is never deployed: what is not released does not go live. The old
`DEPLOY_BRANCH` setting is gone; remove it from `.env.deploy`.

Composer runs on the Mac because the SSH shell on the server has no PHP 8.5
(the newest there is 8.3). The web server runs PHP 8.5, set per domain in
the hosting panel. `vendor/` is in `.gitignore`, so the upload does not make the working
tree dirty.

**Nobody runs a deploy against the live server without an explicit go from
the repository owner.**

## Rollback

Deploy the older release tag: `./deploy.sh <older tag>`. Never change files
on the server: the next deploy aborts on a dirty working tree.

## When the deploy aborts

- "no release tag (v*) found": make a release first (e.g. `v0.1.0`) and push
  the tag.
- "tag … not found on origin": the tag is missing on GitHub or misspelt;
  push it or check `git tag --list 'v*'`.
- "not a release tag (v*)": the argument must start with `v`.
- "uncommitted changes …": on the server `git status`, find out where the
  change came from, then `git checkout -- <file>`.
- Permission denied (publickey) towards GitHub: `ssh -T git@github-optcg`
  on the server; is the deploy key still on GitHub?
- Composer fails on the Mac: check `php -v` (must be 8.5) and the extensions
  `curl`, `dom` and `gd`.
- The page shows "Composer detected issues in your platform": the domain PHP
  in the hosting panel is not 8.5, or an extension is missing there.

## First setup

Started on 2026-10-23, guided by an agent.
Finished on 2026-10-24; first deploy was `faf3182`.

- [x] Domain set up in the hosting panel and served
- [x] Document root, PHP version, SSL
- [x] Backup of `~/.ssh/config`, key created, `Host` block added
- [x] Deploy key on GitHub, read-only; `ssh -T` names the right repository
- [x] Scripts merged, checkout on the server, placeholders removed
- [x] First `./deploy.sh` ran through
- [x] Site loads; `.git/config`, `composer.json` and `vendor/autoload.php`
  answer 404

## Specific to this project

- `vendor/` comes from the Mac, not from the server (see above). If the
  server's SSH shell gets PHP 8.5 later, Composer can move back into
  `_deploy.sh`.
- `bin/fetch-icons.php` and `bin/check-links.php` never run on the server.
  They run locally or in GitHub Actions.
- Link icons live in `public/link-icons/`, not `public/icons/`. Apache on
  the server has a global `Alias /icons/` to its own icon set, so every URL
  under `/icons/` misses the document root (`/icons/folder.gif` answers 200).
