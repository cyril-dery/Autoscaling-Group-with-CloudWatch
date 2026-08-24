# Homelab: Auto Scaling Group triggered by simulated CPU load

## What this builds
- Launch Template (Amazon Linux 2023, t3.micro, detailed monitoring on)
- Auto Scaling Group (default: min 1, max 4, desired 1) spread across your default VPC's subnets
- IAM role for SSM Session Manager (connect without opening SSH)
- `stress.py` baked into every instance at `/opt/cpu-stress/stress.py`, wrapped as a
  disabled-by-default systemd service `cpu-stress.service`
- Two CloudWatch alarms on the ASG's average `CPUUtilization`:
  - `>60%` for 2 minutes → scale-out policy (+1 instance)
  - `<30%` for 3 minutes → scale-in policy (-1 instance)

## Prerequisites
- Terraform >= 1.3
- AWS CLI configured with credentials that can create IAM roles, EC2, ASG, CloudWatch resources
- Session Manager plugin for the AWS CLI (for `aws ssm start-session`) — or set
  `enable_ssh = true` and `key_name = "your-key"` in a `terraform.tfvars` if you'd rather SSH

## Deploy

```bash
terraform init
terraform plan
terraform apply
```

## Trigger the scale-out

1. Find a running instance:
   ```bash
   aws autoscaling describe-auto-scaling-groups \
     --auto-scaling-group-name homelab-cpu-asg-asg \
     --query "AutoScalingGroups[0].Instances[].InstanceId" --output text
   ```
2. Connect to it:
   ```bash
   aws ssm start-session --target <instance-id>
   ```
3. Start the stress load (runs until you stop it):
   ```bash
   sudo systemctl start cpu-stress
   ```
   Or run it directly for a fixed window instead of the service:
   ```bash
   python3 /opt/cpu-stress/stress.py --duration 600
   ```
4. Watch the alarm and the ASG activity:
   ```bash
   aws cloudwatch describe-alarms --alarm-names homelab-cpu-asg-high-cpu
   aws autoscaling describe-scaling-activities --auto-scaling-group-name homelab-cpu-asg-asg
   ```
   Within a couple of minutes the alarm should flip to `ALARM` and you should see a new
   instance launch, up to `asg_max_size`.

## Stop the load / trigger scale-in

```bash
sudo systemctl stop cpu-stress
```
CPU will drop, and after 3 consecutive minutes under 30% average the low-cpu alarm fires
and the ASG terminates an instance.

## Notes / gotchas
- Detailed monitoring (1-minute metrics) is enabled on the launch template so the alarms
  can use 60s periods; this costs a small per-instance monthly fee (~$2.10/instance) rather
  than being covered by basic 5-minute monitoring. Fine for a short-lived homelab test —
  just remember to destroy when done.
- `t3.micro` is free-tier eligible only on accounts within their 12-month free tier window.
- CPUUtilization in this alarm is the *ASG-wide average* across all instances, not any
  single instance — this matches the standard target-tracking-style pattern AWS
  recommends, so scaling one instance to 100% CPU with only 1 instance running in the ASG
  is what drives the average past 60%.

## Tear down

```bash
terraform destroy
```
