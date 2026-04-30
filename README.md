# Use Hulft

## 前提

Marketplaceで入手したHULFT10 for Container ServicesをECSで起動する。  

### Marketplace URL

https://aws.amazon.com/marketplace/pp/prodview-46o6kapgcvvey


## 手順

1. `setup-ecs.sh`の実行環境作成(IAMの設定)
    - 使用している環境のIAMに下記のインラインポリシーを設定する。
        1. IAM -> ロール -> 紐付いているロール検索
        2. 許可ポリシー -> 許可を追加 -> インラインポリシーを作成
        3. 下記のカスタムポリシーを登録
2. `setup-ecs.sh`を実行

### カスタムポリシー

``` json
{
    "Version": "2012-10-17",
    "Statement": [
        {
            "Effect": "Allow",
            "Action": [
                "aws-marketplace:RegisterUsage",
                "ec2:CreateSecurityGroup",
                "ec2:AuthorizeSecurityGroupIngress",
                "ec2:CreateTags",
                "iam:CreateRole",
                "iam:AttachRolePolicy",
                "iam:PutRolePolicy",
                "logs:CreateLogGroup",
                "ecs:RegisterTaskDefinition",
                "ecs:CreateCluster",
                "ecs:CreateService"
            ],
            "Resource": "*"
        },
        {
            "Effect": "Allow",
            "Action": "iam:PassRole",
            "Resource": [
                "arn:aws:iam::803549425051:role/hulft-task-execution-role",
                "arn:aws:iam::803549425051:role/hulft-task-role"
            ]
        }, 
        {
            "Effect": "Allow",
            "Action": [
                "ecs:DescribeServices",
                "ecs:DescribeTasks",
                "ecs:DescribeClusters",
                "ecs:ListTasks"
            ],
            "Resource": "*"
        }
    ]
}
```

## 作成されるリソース

作成されたリソース                                                                                                                                                                                                                                          

┌─────────────────────────┬─────────────────────────────────┐                                                                                                                                                                                               
│        リソース         │             名前/ID             │                                                                                                                                                                                               
├─────────────────────────┼─────────────────────────────────┤                                                                                                                                                                                               
│ セキュリティグループ    │ 一応隠す (hulft-sg) │
├─────────────────────────┼─────────────────────────────────┤                                                                                                                                                                                               
│ IAMロール（実行）       │ hulft-task-execution-role       │                                                                                                                                                                                               
├─────────────────────────┼─────────────────────────────────┤                                                                                                                                                                                               
│ IAMロール（タスク）     │ hulft-task-role                 │                                                                                                                                                                                               
├─────────────────────────┼─────────────────────────────────┤                                                                                                                                                                                               
│ CloudWatch Logsグループ │ /ecs/hulft                      │                                                                                                                                                                                               
├─────────────────────────┼─────────────────────────────────┤                                                                                                                                                                                               
│ ECSタスク定義           │ hulft-task                      │
├─────────────────────────┼─────────────────────────────────┤
│ ECSクラスター           │ hulft-cluster                   │
├─────────────────────────┼─────────────────────────────────┤                                                                                                                                                                                               
│ ECSサービス             │ hulft-service                   │
└─────────────────────────┴─────────────────────────────────┘                                                                                                                                                                                               

サービスの起動状況はAWSコンソール（ECS → hulft-cluster → hulft-service）または以下のコマンドで確認できます：

``` bash
aws ecs describe-services --cluster hulft-cluster --services hulft-service --region ap-northeast-1
```

コンテナ（postgres → hulft-transfer → hulft-control）の起動には数分かかる場合があります。

## 削除

1. ECSサービス
    - 下記で`hulft-cluster`を削除
        - [https://ap-northeast-1.console.aws.amazon.com/ecs/v2/clusters?region=ap-northeast-1](https://ap-northeast-1.console.aws.amazon.com/ecs/v2/clusters?region=ap-northeast-1)
2. IAMロール
    - 下記で`hulft`で検索して、引っかかったものを削除
        - [https://us-east-1.console.aws.amazon.com/iam/home?region=ap-northeast-1#/roles](https://us-east-1.console.aws.amazon.com/iam/home?region=ap-northeast-1#/roles)
3. セキュリティグループ
    - 下記で`hulft-sg`を削除
        - [https://ap-northeast-1.console.aws.amazon.com/ec2/home?region=ap-northeast-1#SecurityGroups:](https://ap-northeast-1.console.aws.amazon.com/ec2/home?region=ap-northeast-1#SecurityGroups:)

### タスクを0にする(課金を止める)

``` bash
# aws ecs update-service --cluster hulft-cluster --service hulft-service --desired-count 0 --region ap-northeast-1
bash restart-hulft-service.sh stop
```

### 再開する

``` bash
bash restart-hulft-service.sh start 
```

## 備考
  
`docker-compose.yml`は参考用。使用不可。
  