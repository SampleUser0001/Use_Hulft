#!/bin/bash
set -e

REGION="ap-northeast-1"
CLUSTER_NAME="hulft-cluster"
SERVICE_NAME="hulft-service"

usage() {
  echo "使い方: $0 [start|stop]"
  exit 1
}

if [ $# -ne 1 ]; then
  usage
fi

case "$1" in
  start) DESIRED_COUNT=1 ;;
  stop)  DESIRED_COUNT=0 ;;
  *) usage ;;
esac

echo "=== 認証情報取得 ==="
TOKEN=$(curl -s -X PUT "http://169.254.169.254/latest/api/token" -H "X-aws-ec2-metadata-token-ttl-seconds: 21600")
CREDS=$(curl -s -H "X-aws-ec2-metadata-token: $TOKEN" http://169.254.169.254/latest/meta-data/iam/security-credentials/AWSCloud9SSMAccessRole)
export AWS_ACCESS_KEY_ID=$(echo $CREDS | python3 -c 'import sys,json; print(json.load(sys.stdin)["AccessKeyId"])')
export AWS_SECRET_ACCESS_KEY=$(echo $CREDS | python3 -c 'import sys,json; print(json.load(sys.stdin)["SecretAccessKey"])')
export AWS_SESSION_TOKEN=$(echo $CREDS | python3 -c 'import sys,json; print(json.load(sys.stdin)["Token"])')

echo "=== HULFT $1 ==="
aws ecs update-service \
  --cluster "$CLUSTER_NAME" \
  --service "$SERVICE_NAME" \
  --desired-count "$DESIRED_COUNT" \
  --region "$REGION" \
  --query "service.{Status:status,DesiredCount:desiredCount}" \
  --output json

echo ""
if [ "$1" = "start" ]; then
  echo "起動しました。稼働確認は以下で行えます："
  echo "  aws ecs describe-services --cluster $CLUSTER_NAME --services $SERVICE_NAME --region $REGION --query \"services[0].{Status:status,Running:runningCount,Desired:desiredCount}\" --output json"
else
  echo "停止しました。"
fi
