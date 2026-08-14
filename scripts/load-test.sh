#!/usr/bin/env bash

set -euo pipefail

ALB_URL="${1:-}"

if [[ -z "${ALB_URL}" ]]; then
  echo "Usage: $0 http://<ALB-DNS-NAME>"
  exit 1
fi

if ! command -v ab >/dev/null 2>&1; then
  echo "ApacheBench (ab) is not installed."
  echo "Ubuntu/Debian: sudo apt update && sudo apt install -y apache2-utils"
  echo "RHEL/Amazon Linux: sudo dnf install -y httpd-tools"
  exit 1
fi

echo "Starting load test against: ${ALB_URL}"
echo "Requests: 100000"
echo "Concurrency: 100"
echo

ab -n 100000 -c 100 "${ALB_URL%/}/"
