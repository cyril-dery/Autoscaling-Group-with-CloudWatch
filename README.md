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

To Start the stress load (runs until you stop it):

   ```bash
   sudo systemctl start cpu-stress
   ```
     
     ```bash
   python3 /opt/cpu-stress/stress.py --duration 600
   ```

   Within a couple of minutes the alarm on CloudWatch should flip to `ALARM` and you should see
   ASG will launch a new instance, up to `asg_max_size`.

## To trigger scale-in

```bash
sudo systemctl stop cpu-stress
```
CPU will drop, and after 3 consecutive minutes under 30% average the low-cpu alarm fires
and the ASG terminates an instance.


