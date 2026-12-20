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
4. Use `docker exec` to replace `Build info: pending` in
   `/usr/share/nginx/html/index.html` inside the running container with the current
   GitHub Actions run number.
5. Request the page and confirm the new build info is served from inside the container.
6. Remove the container.

Only pushes to `main` or `master` trigger the workflow, and you can also run it
manually from the **Actions** tab using **Run workflow**.

## Trying it locally

The same steps work without GitHub:

```bash
docker build -t demo-site:latest .
docker run -d --name demo-site -p 8080:80 demo-site:latest
docker exec demo-site sh -c \
  "sed -i 's/Build info: pending/Build info: local test/' /usr/share/nginx/html/index.html"
curl http://localhost:8080/
docker rm -f demo-site
```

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