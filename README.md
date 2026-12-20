# demotest

A small demo of a GitHub Actions workflow that changes a file inside a Docker container
when you push to `main`.

## Files

| Path | Purpose |
| --- | --- |
| `.github/workflows/docker-update.yml` | The workflow. Runs on pushes to `main` or `master`. |
| `app/index.html` | The page the container serves; the workflow edits a copy of it inside the container. |
| `Dockerfile` | Builds a tiny nginx site from `app/`. |

## What happens on push

1. Check out the repository.
2. Build the Docker image from `app/`.
3. Start the container and wait for nginx.
4. Update the `<p id="build-info">` element in
   `/usr/share/nginx/html/index.html` inside the running container with the current
   GitHub Actions run number. The workflow targets the element by its id, not its
   text, so editing the page does not break the update.
5. Request the page and confirm the new build info is served from inside the container.
6. Remove the container.

Only pushes to `main` or `master` trigger the workflow, and you can also run it
manually from the **Actions** tab using **Run workflow**.

## Trying it locally

The same steps work without GitHub (use port 8090 if 8080 is already taken):

```bash
docker build -t demo-site:latest .
docker run -d --name demo-site -p 8090:80 demo-site:latest
BUILD_INFO="Build info: local test" \
  python3 .github/scripts/update-build-info.py app/index.html /tmp/index.local.html
docker cp /tmp/index.local.html demo-site:/usr/share/nginx/html/index.html
curl http://localhost:8090/
docker rm -f demo-site
```

## Updating the local container on push

The GitHub Action runs on a GitHub-hosted runner, so it cannot update containers on this machine. This repo also has a local `pre-push` hook that rebuilds `demotest:latest` and recreates `gracious_margulis` on port 8090 before you push from this machine (when `main` or `master` is being pushed).

The hook calls `scripts/pre-push.sh`, which calls `scripts/update-local-container.sh`. The update script:

1. creates a temporary build context with copies of `app/` and the `Dockerfile`;
2. updates the `<p id="build-info">` element to `Build info: local push <short-sha>`;
3. builds `demotest:latest`;
4. removes and recreates `gracious_margulis` on port 8090;
5. verifies the page serves the new build info.

The hook itself is local and not tracked by Git. After cloning, create it with:

```bash
cat > .git/hooks/pre-push <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
scripts/pre-push.sh
EOF
chmod +x .git/hooks/pre-push
```

Important: `pre-push` runs **before** the push, not after. The local container is updated with the current `HEAD` just before the push. If the push fails, the local container is still updated. If you need strictly after-success updates, use a wrapper such as `git push && scripts/update-local-container.sh` or a self-hosted runner. If Docker fails, the hook prints a warning and the push still proceeds; run `scripts/update-local-container.sh` manually to update the container. The GitHub Action remains the cloud CI check; this hook is the local trigger.

## Important: GitHub-hosted runners and your local Docker

`ubuntu-latest` runners are separate cloud machines. They can build and run their own
containers, but they cannot reach the Docker daemon or containers on your computer.
So this workflow changes a container created during the job, not your local
WordPress container.

To change a file inside a container on your own machine, you need one of these:

- a **self-hosted GitHub Actions runner** installed on that machine (then the workflow
  can use the local `docker` command), or
- a workflow that connects to a server over **SSH** and runs `docker exec` there.

Tell me which of those you want and I'll adapt the workflow.