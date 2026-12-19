# Magnero Chatwoot

This fork is the Chatwoot that runs at chat.north.magnero.com. It is an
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
| The "Magnero image" workflow builds the Docker image. | `.github/workflows/magnero-image.yml` |

The upstream workflows stay disabled in this fork. Only "Magnero image" runs.

## Release

1. Push a tag named `magnero-v<upstream version>-<n>`, for example
   `magnero-v4.21.0-1`. Raise `<n>` for each new build of the same upstream
   version.
2. The "Magnero image" workflow builds `linux/amd64` and pushes
   `ghcr.io/magnero-agency/chatwoot:<tag>`. It takes about 20 to 30 minutes.
   The build uses the same edition (`CW_EDITION=ee`) as the official
   `chatwoot/chatwoot` image.

Do not name tags `v*`: the upstream publish workflows react to those.

## Deploy

Dokploy (north) → Internal Services → `chatwoot` compose. In the compose
file, set the image of both `chatwoot` and `chatwoot-worker` to the new tag,
then deploy. The container runs `db:chatwoot_prepare` on start, so database
migrations run by themselves.

The image is private. Dokploy pulls it with the "GHCR Magnero" registry
(Settings → Registry), a classic token with only `read:packages`. The token
expires on 2027-12-19: make a new one before that date.

Back up the Chatwoot database before you deploy a new upstream version.

To roll back a build of the same upstream version, put the previous image
back and deploy again. A new upstream version usually migrates the database,
and the older image may not run on it. Then restore the backup as well.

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
