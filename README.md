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

## 備考
  
`docker-compose.yml`は参考用。使用不可。
  