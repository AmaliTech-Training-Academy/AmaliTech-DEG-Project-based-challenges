# DeployReady Deployment

## 1. Cloud provider and service

I deployed DeployReady on AWS using an Amazon EC2 `t3.micro` instance running
Amazon Linux 2023. I chose `t3.micro` as a low-cost option for this small API.
AWS Systems Manager Session Manager lets GitHub Actions deploy over SSH while
keeping direct SSH access restricted to my IP address.

## 2. Virtual machine setup

I provisioned the instance with the AWS CLI in a public subnet and assigned it
a public IPv4 address. I configured the EC2 security group to allow inbound
HTTP on TCP port 80 from anywhere (`0.0.0.0/0`) and inbound SSH on TCP port 22
only from my public IPv4 address (`/32`).

I attached an EC2 IAM role so SSM Agent could register the instance with
Systems Manager. A separate IAM role trusts GitHub Actions through OIDC for
this fork's `main` branch and allows the workflow to open an SSH session
through Session Manager to the deployment instance. The SSH private key and
Docker Hub token are stored as GitHub repository secrets.

## 3. Docker installation and image pull

I used EC2 user data to install Docker with `dnf install -y docker`, start it
and enable it at boot with `systemctl enable --now docker`, and add `ec2-user`
to the `docker` group so the deploy user could run Docker commands.

On each push to `main`, the `DeployReady` workflow runs the tests, builds the
image from `dev-ops/DeployReady`, and pushes a uniquely tagged image to Docker
Hub. The deploy job connects to EC2 over SSH through Session Manager, runs
`docker pull` for that image tag, and starts the `kora-analytics-api` container.
Docker maps port 80 on the instance to port 3000 in the container.

The workflow pulls the new image before stopping the current container. If
the new release fails its health check, the workflow captures its recent logs,
restores the previous container if one exists, and marks the run as failed.

## 4. Check that the container is running

On the EC2 instance, confirm that `kora-analytics-api` appears with an `Up`
status and that host port 80 maps to container port 3000:

```bash
docker ps --filter name=kora-analytics-api
```

From outside EC2, replace `YOUR_EC2_PUBLIC_IP` with the instance's current
public IPv4 address and check the endpoint:

```bash
curl -fsS http://YOUR_EC2_PUBLIC_IP/health
```

I verified that the public endpoint returned `{"status":"ok"}` after deployment.

## 5. View application logs

On EC2, view the last 100 log lines with timestamps or follow new log entries
as they arrive:

```bash
docker logs --tail 100 --timestamps kora-analytics-api
docker logs --follow kora-analytics-api
```

For a failed release, open the `Deploy and verify` step in the failed
`DeployReady` run under GitHub Actions. The workflow captures recent logs
before removing the failed container. See [OBSERVABILITY.md](OBSERVABILITY.md)
for health and crash diagnostics.