# DeployReady

DeployReady automates the release of a Node.js API for Kora Analytics. The API
runs in Docker on Amazon EC2, and GitHub Actions tests, builds, and deploys it
on every push to `main`.

## Architecture overview

![DeployReady architecture showing GitHub Actions, Docker Hub, AWS Systems Manager, and Amazon EC2](architecture.png)

GitHub Actions runs the tests and pushes a tagged image to Docker Hub.
The deploy job connects to EC2 over SSH through AWS Systems Manager Session
Manager. EC2 pulls the image and runs the API in Docker, mapping host port 80
to container port 3000.

Public clients reach the API over HTTP on port 80. Direct SSH on port 22 is
restricted to my public IPv4 address. The pipeline uses a scoped AWS IAM role
through GitHub OIDC, and the deployment SSH key and Docker Hub token are stored
as GitHub repository secrets.

## Run locally

From the repository root, run:

```bash
cd dev-ops/DeployReady
cp -n .env.example .env
docker compose up --build
```

With the default `PORT=3000`, check the API from another terminal:

```bash
curl -fsS http://localhost:3000/health
```

Expected response:

```json
{"status":"ok"}
```

## API endpoints

| Method | Endpoint | Purpose |
| --- | --- | --- |
| `GET` | `/health` | Returns the API health status |
| `GET` | `/metrics` | Returns uptime, memory usage, and Node.js version |
| `POST` | `/data` | Accepts and echoes a non-empty JSON body |

## Run tests

From `dev-ops/DeployReady`, run:

```bash
cd app
npm ci
npm test
```

## Deployment and monitoring

The workflow is defined in [`.github/workflows/deploy.yml`](../../.github/workflows/deploy.yml)
at the repository root. It pulls the new image before stopping the current
container and keeps the previous container until the new release passes
`/health`. If the check fails, the workflow captures recent logs, restores the
previous container if one exists, and marks the run as failed.

The image runs the API as a non-root user. Docker periodically probes `/health`
and captures application output using its `local` logging driver on EC2.

- [Deployment guide](DEPLOYMENT.md) covers EC2 setup, Docker installation,
  image deployment, and verification.
- [Observability guide](OBSERVABILITY.md) covers health checks, logs, and how
  to investigate failed releases and crashes.