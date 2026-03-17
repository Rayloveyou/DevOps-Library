#!/bin/bash

# Update system
apt-get update -y
apt-get upgrade -y

# Install essential tools
apt-get install -y \
    git \
    curl \
    wget \
    unzip \
    jq \
    htop \
    vim \
    netcat-openbsd \
    telnet \
    tree \
    ca-certificates \
    gnupg \
    lsb-release

# Install AWS CLI v2
cd /tmp
curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
unzip awscliv2.zip
sudo ./aws/install
rm -rf aws awscliv2.zip

# Install Session Manager Plugin
cd /tmp
curl "https://s3.amazonaws.com/session-manager-downloads/plugin/latest/ubuntu_64bit/session-manager-plugin.deb" -o "session-manager-plugin.deb"
dpkg -i session-manager-plugin.deb
rm -f session-manager-plugin.deb

# Install Docker
curl -fsSL https://download.docker.com/linux/ubuntu/gpg | gpg --dearmor -o /usr/share/keyrings/docker-archive-keyring.gpg
echo "deb [arch=amd64 signed-by=/usr/share/keyrings/docker-archive-keyring.gpg] https://download.docker.com/linux/ubuntu $$(lsb_release -cs) stable" | tee /etc/apt/sources.list.d/docker.list > /dev/null
apt-get update -y
apt-get install -y docker-ce docker-ce-cli containerd.io docker-compose-plugin
systemctl start docker
systemctl enable docker
usermod -a -G docker ubuntu

# Set default region
echo "export AWS_DEFAULT_REGION=${region}" >> /home/ubuntu/.bashrc

# Set proper ownership
chown ubuntu:ubuntu /home/ubuntu/.bashrc

# Create a reference guide
cat << 'EOF' > /etc/motd

🚀 UBUNTU 24.04 BASTION HOST - ECS Fargate Debugging
===================================================

AWS CLI Commands Reference:

📋 List ECS Resources:
  aws ecs list-clusters
  aws ecs list-services --cluster <cluster-name>
  aws ecs list-tasks --cluster <cluster-name> --service-name <service-name>
  aws ecs list-tasks --cluster <cluster-name> --desired-status RUNNING

🔍 Describe ECS Resources:
  aws ecs describe-clusters --clusters <cluster-name>
  aws ecs describe-services --cluster <cluster-name> --services <service-name>
  aws ecs describe-tasks --cluster <cluster-name> --tasks <task-arn>
  aws ecs describe-task-definition --task-definition <task-def-arn>

🖥️  Execute into Container:
  aws ecs execute-command \
    --cluster <cluster-name> \
    --task <task-arn> \
    --container <container-name> \
    --interactive \
    --command "/bin/sh"

📊 CloudWatch Logs:
  aws logs describe-log-groups
  aws logs describe-log-streams --log-group-name <log-group>
  aws logs get-log-events \
    --log-group-name <log-group> \
    --log-stream-name <log-stream>
  aws logs tail <log-group> --follow

🔎 Search Logs:
  aws logs filter-log-events \
    --log-group-name <log-group> \
    --filter-pattern "<search-term>"

📝 Example Workflow:
  1. aws ecs list-clusters
  2. aws ecs list-tasks --cluster izakaya-backend-cluster --desired-status RUNNING
  3. aws ecs execute-command --cluster izakaya-backend-cluster --task <task-id> --container izakaya-backend --interactive --command "/bin/sh"
  4. aws logs tail /ecs/izakaya-be --follow

System Info:
  - OS: Ubuntu 24.04 LTS (Noble Numbat)
  - User: ubuntu
  - Docker: Installed and ready
  - AWS CLI: v2 installed
  - Session Manager: Ready

Note: Make sure ECS service has enableExecuteCommand = true

EOF

echo "Ubuntu 24.04 Bastion host setup completed!" > /var/log/user-data.log 