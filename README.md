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
                "ec2:CreateSecurityGroup",
                "ec2:AuthorizeSecurityGroupIngress",
                "ec2:DescribeSecurityGroups",
                "iam:CreateRole",
                "iam:AttachRolePolicy",
                "iam:PutRolePolicy",
                "logs:CreateLogGroup",
                "ecs:RegisterTaskDefinition",
                "ecs:CreateCluster",
                "ecs:CreateService"
            ],
            "Resource": "*"
        }
    ]
}

```

  
## 備考
  
`docker-compose.yml`は参考用。使用不可。
  