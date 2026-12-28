# Azure System Configuration

Azure 上のシステム構成を説明する、公開用の参照資料と Bicep です。特定の組織や実環境とは紐づけていません。

## 資料

| ファイル | 内容 |
|---|---|
| [構成図](docs/architecture.md) | リソースの配置、ネットワーク、管理経路 |
| [リソース仕様](docs/resources.md) | VM、ネットワーク、監視設定、入力と出力 |
| [アクセス構成](docs/access.md) | 認証、参照権限、管理操作の権限境界 |
| [main.bicep](infra/main.bicep) | 独立した 2 つのリソースグループを定義 |
| [environment.bicep](infra/environment.bicep) | 各リソースグループ内のリソースを定義 |
| [parameters.example.bicepparam](infra/parameters.example.bicepparam) | 架空の名前・アドレスと、外部入力を使う設定例 |

## 構成の概要

- Primary: Linux VM、専用 VNet、NSG、NAT Gateway、Azure Bastion、Microsoft Entra サインイン拡張、メトリックアラート。
- Secondary: Linux VM、専用 VNet、NSG、NAT Gateway。Primary とは接続しません。
- VM にパブリック IP を付与せず、各 VM サブネットの既定のアウトバウンドアクセスを無効にします。
- ロール定義・割り当て、ユーザーやグループの作成はテンプレートに含めません。

この資料は構成の定義であり、稼働中のリソース、接続成功、実際の権限を保証するものではありません。複数の環境へ展開する場合も、名前・アドレス・権限を環境ごとに分離してください。

## 環境固有の値

設定例のリソース名と IP アドレスは架空です。実際のサブスクリプション、テナント、アカウント、ユーザー、リソース ID は格納していません。

設定例は次の環境変数を参照します。未設定の場合はパラメーターファイルのコンパイルに失敗します。

| 環境変数 | 用途 |
|---|---|
| `SYSTEM_ADMIN_USERNAME` | 配置先で承認された Linux 初期管理者名 |
| `SYSTEM_ADMIN_SSH_PUBLIC_KEY` | 初期認証に必要な SSH 公開鍵。秘密鍵は渡さない |
| `SYSTEM_IMAGE_VERSION` | 配置先で利用可能な Ubuntu イメージの固定バージョン |
| `SYSTEM_EXPIRES_AT` | 配置先で承認された ISO 8601 形式の保持期限 |

環境変数やローカル設定、生成されたパラメーター JSON、デプロイ出力、認証情報は公開対象にしないでください。環境変数を使用しても、生成物や Azure のデプロイ履歴に値が記録される可能性があります。`.gitignore` だけでは公開を防止できません。

## 利用上の注意

Bicep の適用は既存リソースを変更する可能性があります。対象のテナント・サブスクリプション、異なる専用リソースグループ名、派生するリソース名、CIDR、SKU、クォータ、Policy を確認し、差分をレビューしてから、別途明示的な承認を得てください。本資料の作成や参照は、Azure の変更・削除を許可するものではありません。

`ExpiresAt` タグは保持期限のメタデータです。自動削除機能はありません。VM を停止しても、ディスク、Bastion、NAT Gateway、パブリック IP などの課金は継続し得ます。

## 公式資料

- [Bicep の概要](https://learn.microsoft.com/azure/azure-resource-manager/bicep/overview)
- [Bicep パラメーターファイル](https://learn.microsoft.com/azure/azure-resource-manager/bicep/parameter-files)
- [Azure Bastion](https://learn.microsoft.com/azure/bastion/bastion-overview)
- [Azure NAT Gateway](https://learn.microsoft.com/azure/nat-gateway/nat-overview)
