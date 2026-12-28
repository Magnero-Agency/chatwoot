# Magnero Chatwoot

This fork is the Chatwoot that runs at chat.magnero.com (Magnero Chat). It is an
upstream Chatwoot release with a few small patches. The `magnero` branch
holds them on top of the upstream tag.

## Patches

Every changed line has a `Magnero:` comment. `git grep "Magnero:"` lists
them.

| Patch | Files |
|---|---|
| The web widget opens straight into the chat. It skips the home view with "Start Conversation". If the inbox has a pre-chat form and the visitor has no conversation yet, the form opens first. The chat has no back button. | `app/javascript/widget/App.vue`, `app/javascript/widget/components/layouts/ViewWithHeader.vue` |
| No "Powered by Chatwoot" footer in the widget or on the CSAT survey page. It uses Chatwoot's own `disableBranding` switch. | `app/views/widgets/show.html.erb`, `app/javascript/survey/views/Response.vue` |
| When an agent or a bot types, the contact sees "typing…" on WhatsApp (Twilio) and Facebook Messenger too, not only in the web widget. Twilio also marks the contact's message as read. Not for private notes, Instagram or messages older than a day. | `app/services/conversations/typing_status_manager.rb`, `app/jobs/conversations/channel_typing_job.rb`, `spec/jobs/conversations/channel_typing_job_spec.rb` |
| Public legal pages for Magnero Chat, in English and Turkish: `/privacy`, `/terms`, `/data-deletion`, `/gizlilik`, `/kullanim-kosullari`, `/veri-silme`. The Meta app links to them, and App Review checks them. They are cached for one hour. Edit both languages together. | `app/controllers/legal_pages_controller.rb`, `app/views/legal_pages/`, `app/views/layouts/legal.html.erb`, `config/routes.rb`, `spec/requests/legal_pages_spec.rb` |
| Super Admin has a "Sign in with Google" button. Only a super admin account signs in, into the same session as the password form; two-factor authentication still applies when it is on. The Super Admin pages show the installation name and the logo settings. | `app/controllers/devise_overrides/omniauth_callbacks_controller.rb`, `app/controllers/super_admin/devise/sessions_controller.rb`, `app/views/super_admin/devise/sessions/new.html.erb`, `app/views/super_admin/application/_standalone.html.erb`, `app/views/super_admin/application/_brand.html.erb`, `config/locales/en.yml`, `spec/requests/super_admin_google_login_spec.rb` |
| Magnero logos for the logo settings: `logo.svg` (light theme), `logo_dark.svg` (dark theme), `logo_thumbnail.png` (512 px, sidebar and icon; `logo_thumbnail.svg` is its source). New file names, because files in `public/` are cached for a year. | `public/brand-assets/magnero/` |
| The dashboard and login page show the installation name where a translation names Chatwoot, in every language. Links, header names such as `X-Chatwoot-Client` and placeholders stay. Nothing changes while the name is Chatwoot. | `app/javascript/dashboard/i18n/brandMessages.js`, `app/javascript/dashboard/i18n/index.js`, `app/javascript/dashboard/i18n/specs/brandMessages.spec.js` |
| Magnero icons for the browser tab, the unread badge and home-screen apps, and the manifest says Magnero Chat. The icon links end in `?v=magnero`, because files in `public/` are cached for a year: change it when the icons change. Their sources are in `public/brand-assets/magnero/`: `favicon.svg`, `favicon_badge.svg`, `app_icon.svg` (Apple and Windows) and `app_icon_rounded.svg` (Android). | `public/*.png`, `public/favicon.ico` (new; pages without icon links, such as Super Admin, asked for it and got a 404), `public/manifest.json`, `app/views/layouts/vueapp.html.erb`, `app/javascript/dashboard/helper/AudioAlerts/faviconHelper.js` |
| An Instagram contact without a display name is named by their Instagram username, not by a generated name such as "Dark-Star-133". Only new contacts; existing names stay. | `app/services/instagram/webhooks_base_service.rb`, `spec/services/instagram/message_text_unified_login_spec.rb` |
| The account deletion emails use the brand name in their text. Their subjects still say Chatwoot. | `app/views/mailers/administrator_notifications/` |
| The "Magnero image" workflow builds the Docker image. | `.github/workflows/magnero-image.yml` |
| The "Magnero specs" workflow runs specs on pull requests. | `.github/workflows/magnero-specs.yml` |

The upstream workflows stay disabled in this fork. Only "Magnero image" and
"Magnero specs" run. "Magnero specs" runs on each pull request to `magnero`:
the spec files it adds or changes, and the spec that mirrors a changed app
file. Run other specs by hand: `gh workflow run magnero-specs.yml -f specs="spec/..."`.

## Release

1. Push a tag named `magnero-v<upstream version>-<n>`, for example
   `magnero-v4.21.0-1`. Raise `<n>` for each new build of the same upstream
   version.
2. The "Magnero image" workflow builds `linux/amd64` and pushes
   `ghcr.io/magnero-agency/chatwoot:<tag>`. It also moves the tag without
   `-<n>`, for example `magnero-v4.21.0`, to this build. The build is the
   community edition (`CW_EDITION=ce`): see "Edition".
3. The build cache is the `buildcache` tag in the same registry. A build that
   changes no gems takes about 5 to 10 minutes. A new upstream version takes
   20 to 30 minutes.

Do not name tags `v*`: the upstream publish workflows react to those. Push one
build tag at a time: the workflow runs one build at a time, and GitHub drops a
waiting build when another one is queued after it.

## Edition

Since `magnero-v4.21.0-6` the image is Chatwoot's community edition, like the
official `chatwoot/chatwoot:*-ce` images: the workflow deletes `enterprise/`
before the build. Only MIT code runs.

Why: the name and logos (`INSTALLATION_NAME`, `BRAND_NAME`, `LOGO*`,
`BRAND_URL`, `WIDGET_BRAND_URL`, `TERMS_URL`, `PRIVACY_URL`) are a paid
enterprise feature. With the enterprise code on the community plan, Super
Admin hides them and a daily job resets them to Chatwoot's values. Without the
enterprise code they are ordinary installation settings. None of the paid
features was in use: the community plan turns them all off.

Current values: `INSTALLATION_NAME` and `BRAND_NAME` Magnero Chat, `LOGO`,
`LOGO_DARK` and `LOGO_THUMBNAIL` the files in `public/brand-assets/magnero/`,
`BRAND_URL` and `WIDGET_BRAND_URL` https://magnero.com, `TERMS_URL` and
`PRIVACY_URL` the legal pages on chat.magnero.com.

Super Admin has no form for them. Change them with a Rails runner in the
`chatwoot` service, for example:

```sh
bundle exec rails runner 'InstallationConfig.find_by!(name: "INSTALLATION_NAME").update!(value: "Magnero Chat")'
```

Saving clears the settings cache. Going back to the enterprise edition resets
these settings to Chatwoot's values.

## Deploy

Dokploy (north) → Internal Services → `chatwoot` compose. The services
`chatwoot` and `chatwoot-worker` share one image line in the `x-chatwoot-base`
block. It names the moving tag of the upstream version and always pulls:

```yaml
image: ghcr.io/magnero-agency/chatwoot:magnero-v4.21.0
pull_policy: always
```

- A new build of the same upstream version: press Deploy. Nothing changes in
  the compose file.
- A new upstream version: back up the database, change the tag in the image
  line, then deploy.

The container runs `db:chatwoot_prepare` on start, so database migrations run
by themselves.

The image is private. Dokploy pulls it with the "GHCR Magnero" registry
(Settings → Registry), a classic token with only `read:packages`. The token
expires on 2027-12-19: make a new one before that date.

Back up the Chatwoot database before you deploy a new upstream version.

To roll back a build of the same upstream version, put the previous build's
own tag in the image line, for example `magnero-v4.21.0-2`, and deploy again.
Go back to the moving tag after the fix. A new upstream version usually
migrates the database, and the older image may not run on it. Then restore the
backup as well.

## Upgrade to a new upstream version

```sh
git fetch upstream tag v<new> --no-tags
git rebase --onto v<new> v<old> magnero
git grep "Magnero:"     # check each patch still makes sense
git push --force-with-lease origin magnero
git tag magnero-v<new>-1 && git push origin magnero-v<new>-1
```

Read the upstream release notes before you deploy, especially for database
migrations. Test the widget on the test inbox before you switch production.
Test the first open with an empty browser cache too: the widget loads its
views on demand, and a site that opens the widget at once must still land in
the chat.
