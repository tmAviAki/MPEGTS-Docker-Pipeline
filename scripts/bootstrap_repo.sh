path: scripts/bootstrap_repo.sh
# Project:MPEGTS-Docker-Pipeline Component:BootstrapScript Version:v0.0.1
#!/bin/sh

set -e

if [ ! -d .git ]; then
    git init
fi

current_branch=$(git symbolic-ref --short HEAD 2>/dev/null || echo)
if [ "$current_branch" != "main" ]; then
    git branch -M main
fi

if ! git remote get-url origin >/dev/null 2>&1; then
    git remote add origin git@github.com:tmAviAki/MPEGTS-Docker-Pipeline.git
fi

echo "Repository bootstrapped for MPEGTS-Docker-Pipeline."
echo "Configure branch protection rules for main in GitHub."
echo "Add CODEOWNERS, enable Dependabot, and enable CodeQL in GitHub."

