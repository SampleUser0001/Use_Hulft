#!/bin/bash
set -e

# ==============================
# 変数定義
# ==============================
REGION="ap-northeast-1"
ACCOUNT_ID="803549425051"
CLUSTER_NAME="hulft-cluster"
TASK_FAMILY="hulft-task"
SERVICE_NAME="hulft-service"
VPC_ID="vpc-71726815"
SUBNET_ID="subnet-a82b97e1"
SG_NAME="hulft-sg"
TASK_EXECUTION_ROLE="hulft-task-execution-role"
TASK_ROLE="hulft-task-role"

ECR_CONTROL="709825985650.dkr.ecr.us-east-1.amazonaws.com/saison-information-systems-co/hulft10-container-control:10.5.0-20250929"
ECR_TRANSFER="709825985650.dkr.ecr.us-east-1.amazonaws.com/saison-information-systems-co/hulft10-container-transfer:10.5.0-20250929"

echo "=== [1/6] セキュリティグループ作成 ==="
SG_ID=$(aws ec2 create-security-group \
  --group-name "$SG_NAME" \
  --description "Security group for HULFT ECS" \
  --vpc-id "$VPC_ID" \
  --region "$REGION" \
  --tag-specifications "ResourceType=security-group,Tags=[{Key=Name,Value=${SG_NAME}}]" \
  --query "GroupId" --output text)
echo "Security Group ID: $SG_ID"

# インバウンドルール追加
aws ec2 authorize-security-group-ingress --group-id "$SG_ID" --protocol tcp --port 8008 --cidr 0.0.0.0/0 --region "$REGION"
aws ec2 authorize-security-group-ingress --group-id "$SG_ID" --protocol tcp --port 9000 --cidr 0.0.0.0/0 --region "$REGION"
aws ec2 authorize-security-group-ingress --group-id "$SG_ID" --protocol tcp --port 9001 --cidr 0.0.0.0/0 --region "$REGION"
aws ec2 authorize-security-group-ingress --group-id "$SG_ID" --protocol tcp --port 5432 --cidr 0.0.0.0/0 --region "$REGION"
echo "セキュリティグループのインバウンドルール設定完了"

echo ""
echo "=== [2/6] IAMロール作成 ==="

# タスク実行ロール（ECSがコンテナを起動するためのロール）
aws iam create-role \
  --role-name "$TASK_EXECUTION_ROLE" \
  --assume-role-policy-document '{
    "Version": "2012-10-17",
    "Statement": [{
      "Effect": "Allow",
      "Principal": {"Service": "ecs-tasks.amazonaws.com"},
      "Action": "sts:AssumeRole"
    }]
  }' > /dev/null

aws iam attach-role-policy \
  --role-name "$TASK_EXECUTION_ROLE" \
  --policy-arn "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
echo "タスク実行ロール作成完了: $TASK_EXECUTION_ROLE"

# タスクロール（コンテナが AWS API を呼び出すためのロール）
aws iam create-role \
  --role-name "$TASK_ROLE" \
  --assume-role-policy-document '{
    "Version": "2012-10-17",
    "Statement": [{
      "Effect": "Allow",
      "Principal": {"Service": "ecs-tasks.amazonaws.com"},
      "Action": "sts:AssumeRole"
    }]
  }' > /dev/null

aws iam put-role-policy \
  --role-name "$TASK_ROLE" \
  --policy-name "hulft-marketplace-policy" \
  --policy-document '{
    "Version": "2012-10-17",
    "Statement": [{
      "Effect": "Allow",
      "Action": "aws-marketplace:RegisterUsage",
      "Resource": "*"
    }]
  }'
echo "タスクロール作成完了: $TASK_ROLE"

echo ""
echo "=== [3/6] CloudWatch Logsグループ作成 ==="
aws logs create-log-group --log-group-name "/ecs/hulft" --region "$REGION" || true
echo "ロググループ作成完了: /ecs/hulft"

echo ""
echo "=== [4/6] ECSタスク定義登録 ==="
# 全コンテナを1タスクにまとめ、localhost で通信
aws ecs register-task-definition \
  --family "$TASK_FAMILY" \
  --network-mode "awsvpc" \
  --requires-compatibilities "FARGATE" \
  --cpu "1024" \
  --memory "2048" \
  --execution-role-arn "arn:aws:iam::${ACCOUNT_ID}:role/${TASK_EXECUTION_ROLE}" \
  --task-role-arn "arn:aws:iam::${ACCOUNT_ID}:role/${TASK_ROLE}" \
  --container-definitions "[
    {
      \"name\": \"postgres\",
      \"image\": \"postgres:16-alpine\",
      \"essential\": true,
      \"portMappings\": [{\"containerPort\": 5432, \"protocol\": \"tcp\"}],
      \"environment\": [
        {\"name\": \"POSTGRES_DB\", \"value\": \"hulft\"},
        {\"name\": \"POSTGRES_USER\", \"value\": \"hulft\"},
        {\"name\": \"POSTGRES_PASSWORD\", \"value\": \"hulftpassword\"}
      ],
      \"healthCheck\": {
        \"command\": [\"CMD-SHELL\", \"pg_isready -U hulft\"],
        \"interval\": 10,
        \"timeout\": 5,
        \"retries\": 5,
        \"startPeriod\": 10
      },
      \"logConfiguration\": {
        \"logDriver\": \"awslogs\",
        \"options\": {
          \"awslogs-group\": \"/ecs/hulft\",
          \"awslogs-region\": \"${REGION}\",
          \"awslogs-stream-prefix\": \"postgres\"
        }
      }
    },
    {
      \"name\": \"hulft-transfer\",
      \"image\": \"${ECR_TRANSFER}\",
      \"essential\": true,
      \"portMappings\": [
        {\"containerPort\": 9000, \"protocol\": \"tcp\"},
        {\"containerPort\": 9001, \"protocol\": \"tcp\"}
      ],
      \"environment\": [
        {\"name\": \"HULFT_TRANSFER_CONTROL_URL\", \"value\": \"http://localhost:8008\"}
      ],
      \"dependsOn\": [
        {\"containerName\": \"hulft-control\", \"condition\": \"START\"}
      ],
      \"logConfiguration\": {
        \"logDriver\": \"awslogs\",
        \"options\": {
          \"awslogs-group\": \"/ecs/hulft\",
          \"awslogs-region\": \"${REGION}\",
          \"awslogs-stream-prefix\": \"hulft-transfer\"
        }
      }
    },
    {
      \"name\": \"hulft-control\",
      \"image\": \"${ECR_CONTROL}\",
      \"essential\": true,
      \"portMappings\": [{\"containerPort\": 8008, \"protocol\": \"tcp\"}],
      \"environment\": [
        {\"name\": \"AWS_DEFAULT_REGION\", \"value\": \"${REGION}\"}
      ],
      \"command\": [
        \"--column-encryption-key=HulftEncryptKey1\",
        \"--control-container-endpoint-url=http://localhost:8008\",
        \"--db-host=localhost\",
        \"--db-name=hulft\",
        \"--db-username=hulft\",
        \"--db-password=hulftpassword\",
        \"--transfer-container-endpoint-url=http://localhost:9000\",
        \"--transfer-container-direct-communication-port=9001\",
        \"--transfer-container-direct-communication-protocol=TCP\"
      ],
      \"dependsOn\": [
        {\"containerName\": \"postgres\", \"condition\": \"HEALTHY\"}
      ],
      \"logConfiguration\": {
        \"logDriver\": \"awslogs\",
        \"options\": {
          \"awslogs-group\": \"/ecs/hulft\",
          \"awslogs-region\": \"${REGION}\",
          \"awslogs-stream-prefix\": \"hulft-control\"
        }
      }
    }
  ]" \
  --region "$REGION" > /dev/null
echo "タスク定義登録完了: $TASK_FAMILY"

echo ""
echo "=== [5/6] ECSクラスター作成 ==="
aws ecs create-cluster \
  --cluster-name "$CLUSTER_NAME" \
  --region "$REGION" > /dev/null
echo "クラスター作成完了: $CLUSTER_NAME"

echo ""
echo "=== [6/6] ECSサービス作成 ==="
aws ecs create-service \
  --cluster "$CLUSTER_NAME" \
  --service-name "$SERVICE_NAME" \
  --task-definition "$TASK_FAMILY" \
  --desired-count 1 \
  --launch-type "FARGATE" \
  --network-configuration "awsvpcConfiguration={subnets=[${SUBNET_ID}],securityGroups=[${SG_ID}],assignPublicIp=ENABLED}" \
  --region "$REGION" > /dev/null
echo "サービス作成完了: $SERVICE_NAME"

echo ""
echo "=== セットアップ完了 ==="
echo "ECSサービスの起動状況はAWSコンソールまたは以下のコマンドで確認できます："
echo "  aws ecs describe-services --cluster $CLUSTER_NAME --services $SERVICE_NAME --region $REGION"
