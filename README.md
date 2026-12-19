# Daily Games Bot

Posts the day's games to a Slack channel. Each game gets its own post, with the
name linked and no link preview, then a reply underneath to start a thread for
results:

> [Wordle](https://www.nytimes.com/games/wordle) 1/5 :thread:
> └ Post your results in this thread

The bot runs once and exits. Cron schedules it.

## Configuration

Copy the examples and fill them in:

```sh
cp config.example.yaml config.yaml
cp .env.example .env
```

`config.yaml` sets the channel and the games:

```yaml
channel: C0123456789          # channel ID: channel details > About > bottom
thread_reply: "Post your results in this thread"   # optional, this is the default

games:
  - name: Wordle
    url: https://www.nytimes.com/games/wordle
  - name: Connections
    url: https://www.nytimes.com/games/connections
    thread_reply: "Connections results here"        # optional per-game override
```

Games are posted in the order listed. The date is `M/D` in the timezone from `TZ`.

`.env` holds the token and timezone:

```sh
SLACK_BOT_TOKEN=xoxb-...
TZ=America/New_York
```

`config.yaml`, `.env`, and `docker-compose.yaml` are gitignored.

## Slack setup

1. Create an app at https://api.slack.com/apps.
2. Under **OAuth & Permissions**, add the `chat:write` bot token scope.
3. Install the app to the workspace (or request install from an admin).
4. Copy the **Bot User OAuth Token** (`xoxb-...`) into `.env`.
5. Invite the bot to the channel: `/invite @botname`.

## Running

Locally (Ruby 4.0, no gems needed):

```sh
ruby bot.rb --dry-run                 # print the posts without sending
SLACK_BOT_TOKEN=xoxb-... ruby bot.rb  # post for real
```

With Docker, mounting the config:

```sh
docker build -t daily_games_bot .
docker run --rm --env-file .env -v "$PWD/config.yaml:/app/config.yaml:ro" daily_games_bot --dry-run
```

The exit code is non-zero if any post fails. The remaining games are still posted.

## Deployment

Pushing to `master` runs `.gitea/workflows/deploy.yml`, which builds the image,
pushes it to `registry.internal/daily_games_bot` (tagged `latest` and the short
commit hash), and runs `docker compose pull` on the deploy host. It only pulls,
since `docker compose up` would post immediately.

The workflow needs these Gitea Actions secrets:

| Secret | Value |
| --- | --- |
| `DEPLOY_SSH_KEY` | Private SSH key for the deploy host (full file, no passphrase) |
| `DEPLOY_USER` | SSH user on the deploy host |
| `DEPLOY_HOST` | Deploy host address |
| `DEPLOY_PATH` | Directory on the host with `docker-compose.yaml` |

On the host, `DEPLOY_PATH` contains `docker-compose.yaml` (from
`docker-compose.example.yaml`), `.env`, and `config.yaml`. The homelab repo
keeps this in `daily-games-bot/`. Cron runs the bot daily:

```
30 0 * * * cd /home/kthibodeaux/homelab/daily-games-bot && docker compose run --rm bot
```
