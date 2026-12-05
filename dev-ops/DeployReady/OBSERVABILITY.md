# DeployReady Observability

## Application logs

The deployment workflow starts `kora-analytics-api` and Docker captures 
the logs on the EC2 host.

```bash
docker logs --since 30m --timestamps kora-analytics-api
docker logs --follow --tail 50 kora-analytics-api
```

These logs belong to the container and are removed with it. When a new release
fails its health check, the workflow prints its last 100 log lines in GitHub
Actions before removing the failed container.

## Health and crashes

Docker probes `/health` every 30 seconds and marks the container unhealthy after
three consecutive failures outside the startup grace period. The deployment
workflow also checks `/health` on the VM's published HTTP port before accepting
a release.

```bash
# On EC2, check the container state, health, and restart count.
docker inspect --format \
  'status={{.State.Status}} health={{.State.Health.Status}} restarts={{.RestartCount}}' \
  kora-analytics-api

# From outside EC2, check the same endpoint a client would reach.
curl -fsS --max-time 5 "http://${PUBLIC_IP}/health"

# Inspect application uptime and memory usage.
curl -fsS --max-time 5 "http://${PUBLIC_IP}/metrics"
```

## Debugging

- **Failed deployment** — Open the failed `DeployReady` run in GitHub Actions
  and inspect `Deploy and verify`. If the new release fails and a previous
  container exists, the workflow attempts to restore it and still fails the run.
- **Crash or restart loop** — Look for `exited` or `restarting`, a growing
  restart count, or unexpectedly low uptime for the same release. Review
  timestamped container logs for errors near the restart.