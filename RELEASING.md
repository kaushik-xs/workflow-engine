# Releasing workflow-engine

Images are built by GitHub Actions ([`.github/workflows/docker-publish.yml`](.github/workflows/docker-publish.yml))
and pushed to GHCR as `ghcr.io/<owner>/workflow-engine`, where `<owner>` is the (lowercased) GitHub
org or user of the repo the workflow runs in. Nothing is built or pushed from a local machine.

Platform: `linux/amd64` only — the deploy hosts are x86_64.

## Cut a release

Actions → **Build and push image to GHCR** → **Run workflow**, from `main`. There is nothing to fill in.
The workflow takes the highest `vX.Y.Z` tag, bumps the patch (`v1.4.0` → `v1.4.1`; the first run is `v1.0.0`),
builds that commit, then pushes the git tag. A failed build does not consume a version.

On success the image is pushed with these tags:

| Tag | Example | Moves? |
| --- | --- | --- |
| `X.Y.Z` | `1.4.0` | no, use this to deploy |
| `X.Y` | `1.4` | yes |
| `X` | `1` | yes (not published for `0.x`) |
| `latest` | `latest` | yes, kept during the transition, do not deploy it to UAT/prod |
| `sha-<short>` | `sha-3e171ff` | no |
| `<YYYYMMDD>` | `20261012` | yes, within the day |

The image also carries `org.opencontainers.image.version` and `org.opencontainers.image.revision`
labels, so `docker inspect` tells you the version and commit of a running container.

From the CLI, on `main`:

```bash
gh workflow run docker-publish.yml --ref main
```

## Deploy a version

Compose files take the image tag from `WORKFLOW_ENGINE_VERSION`:

```yaml
image: ghcr.io/<owner>/workflow-engine:${WORKFLOW_ENGINE_VERSION:-latest}
```

Each environment pins an explicit version in its `.env` on the server:

```bash
WORKFLOW_ENGINE_VERSION=1.4.0
```

Then pull and recreate the service:

```bash
docker compose pull workflow-engine
docker compose up -d workflow-engine
```

## Roll back

Set `WORKFLOW_ENGINE_VERSION` back to the previous version in the environment's `.env` and run the same
pull and `up -d`. Every released `X.Y.Z` stays in GHCR, so nothing needs to be rebuilt.

## Pulling from GHCR on a server

GHCR packages are private by default. Each deploy server needs a one-time login with a
token that has `read:packages`:

```bash
echo "$GHCR_TOKEN" | docker login ghcr.io -u <github-user-or-bot> --password-stdin
```
