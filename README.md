# Azure System Configuration

Azure 上のシステム構成を説明する、公開用の参照資料と Bicep です。特定の組織や実環境とは紐づけていません。

グループ単位の演習環境（VM の CPU 負荷を発生させ、アラートとゲストログから原因を調査する）を想定した構成です。1 回のデプロイで 1 グループ分を作成し、`namePrefix` を変えて繰り返します。

## 資料

| ファイル | 内容 |
|---|---|
| [構成図](docs/architecture.md) | リソースの配置、ネットワーク、管理経路、監視の流れ |
| [リソース仕様](docs/resources.md) | VM、ネットワーク、監視設定、入力と出力 |
| [アクセス構成](docs/access.md) | 認証、カスタムロール、参照権限、作成後の手動設定 |
| [main.bicep](infra/main.bicep) | 1 グループ分のリソースグループとカスタムロール定義 |
| [environment.bicep](infra/environment.bicep) | リソースグループ内のリソースを定義 |
| [parameters.example.bicepparam](infra/parameters.example.bicepparam) | 架空の名前・アドレスと、外部入力を使う設定例 |

## 構成の概要

- Linux VM（パスワード認証、管理者と演習用の一般ユーザー）、専用 VNet、NSG、NAT Gateway、Azure Bastion（Basic）。
- Log Analytics ワークスペース、Azure Monitor Agent、データ収集ルール（Syslog `local0` / `Notice`）。
- CPU 使用率のメトリックアラート。
- 参照用カスタムロールの定義 2 件。**割り当ては含みません**。
- VM にパブリック IP を付与せず、VM サブネットの既定のアウトバウンドアクセスを無効にします。
- グループ間の VNet は接続しません。

この資料は構成の定義であり、稼働中のリソース、接続成功、実際の権限を保証するものではありません。

## デプロイ

サブスクリプションスコープで実行します。管理者パスワードは実行時のプロンプトで入力し、コマンドやファイルに書きません。

```bash
az deployment sub create --subscription <subscription-id> --location japaneast \
  --name <prefix>-deploy --template-file infra/main.bicep \
  --parameters location=japaneast namePrefix=<prefix> owner=<owner> \
    expiresAt=<YYYY-MM-DD> imageVersion=<image-version> \
  --confirm-with-what-if
```

作成後に、演習用ユーザーのパスワード設定とロールの割り当てを行います。手順は[アクセス構成](docs/access.md#作成後の手動設定)を参照してください。

必要な権限は、サブスクリプションの所有者、または共同作成者とユーザー アクセス管理者などの組み合わせです（カスタムロール定義を作成するため）。

## 環境固有の値

設定例のリソース名と IP アドレスは架空です。実際のサブスクリプション、テナント、アカウント、ユーザー、リソース ID は格納していません。

設定例は次の環境変数を参照します。未設定の場合はパラメーターファイルのコンパイルに失敗します。

| 環境変数 | 用途 |
|---|---|
| `SYSTEM_ADMIN_PASSWORD` | Linux 管理者のパスワード（12〜72 文字）。履歴やファイルに残さない |
| `SYSTEM_IMAGE_VERSION` | 配置先で利用可能な Ubuntu イメージの固定バージョン |
| `SYSTEM_OWNER` | 所有者タグ |
| `SYSTEM_EXPIRES_AT` | 配置先で承認された ISO 8601 形式の保持期限 |

環境変数やローカル設定、生成されたパラメーター JSON、デプロイ出力、認証情報は公開対象にしないでください。環境変数を使用しても、生成物や Azure のデプロイ履歴に値が記録される可能性があります。`.gitignore` だけでは公開を防止できません。

## 利用上の注意

- Bicep の適用は既存リソースを変更する可能性があります。対象のテナント・サブスクリプション、派生するリソース名、CIDR、SKU、クォータ、Policy を確認し、差分をレビューしてから、別途明示的な承認を得てください。本資料の作成や参照は、Azure の変更・削除を許可するものではありません。
- カスタムロール名は Microsoft Entra テナント内で一意である必要があります。同じテナントの別サブスクリプションでは別の `namePrefix` を使ってください。
- 初回起動スクリプト（`customData`）は作成後に変更できません。`participantUsername` などを変えた再デプロイは失敗します。OS ディスクの SKU をテンプレート外で変えた場合も、再デプロイが失敗します。
- `ExpiresAt` タグは保持期限のメタデータです。自動削除機能はありません。VM を停止しても、ディスク、Bastion、NAT Gateway、パブリック IP などの課金は継続し得ます。
- リソースグループを削除してもカスタムロール定義は残ります。割り当てと定義は別に削除してください。

## 公式資料

- [Bicep の概要](https://learn.microsoft.com/azure/azure-resource-manager/bicep/overview)
- [Bicep パラメーターファイル](https://learn.microsoft.com/azure/azure-resource-manager/bicep/parameter-files)
- [Azure Bastion](https://learn.microsoft.com/azure/bastion/bastion-overview)
- [Azure NAT Gateway](https://learn.microsoft.com/azure/nat-gateway/nat-overview)
- [Azure Monitor Agent による Syslog の収集](https://learn.microsoft.com/azure/azure-monitor/vm/data-collection-syslog)
- [Azure カスタムロール](https://learn.microsoft.com/azure/role-based-access-control/custom-roles)
