# アクセス構成

この資料は必要な操作と権限境界を説明します。実際のユーザー、グループ、ロール定義 ID、割り当ては格納していません。`infra/` はロール定義・割り当てやアカウントを作成しません。

## Azure の参照と管理

権限を付与する場合は、必要な操作と対象リソースを明確にし、最小のスコープに限定してください。

| 用途 | Azure RBAC の操作 |
|---|---|
| アラートインスタンスの参照 | `Microsoft.AlertsManagement/alerts/read` |
| メトリックアラートルールの参照 | `Microsoft.Insights/metricAlerts/read` |
| VM の構成の参照 | `Microsoft.Compute/virtualMachines/read` |
| VM のインスタンス状態の参照 | `Microsoft.Compute/virtualMachines/instanceView/read` |
| メトリックの参照 | `Microsoft.Insights/Metrics/Read` |
| Action Run Command | `Microsoft.Compute/virtualMachines/runCommand/action` |

これらは操作の例示であり、各用途の利用に必要な UI・CLI の追加参照権限まで保証する一覧ではありません。特定の主体への割り当てを推奨したり、現在の権限を示したりするものではありません。

Action Run Command は、Linux VM 内で強い権限の任意コマンドを実行できる管理操作です。参照専用の権限とは分離して扱ってください。この操作を許可する RBAC は、実行するコマンドの内容を制限しません。

リソースグループスコープの権限は、そのグループ内の現在および将来の対象リソースに作用します。Primary と Secondary が別グループでも、サブスクリプション等の上位スコープから継承した権限で両方にアクセスできる場合があります。VNet の非接続や NSG の受信拒否は、Azure RBAC の代替ではありません。

## Primary VM への SSH

| 項目 | 構成・要件 |
|---|---|
| 接続経路 | Azure ポータルのブラウザーから Basic Bastion を経由 |
| ネットワーク | Bastion サブネットから VM の TCP 22 を許可 |
| VM 側 | システム割り当てマネージド ID と `AADSSHLoginForLinux` 拡張 |
| OS サインイン | 必要に応じて `Virtual Machine User Login` または `Virtual Machine Administrator Login` |
| リソースの参照 | VM、NIC、Bastion 等に必要な Reader 権限 |
| 追加条件 | 認証先への通信、拡張の正常性、条件付きアクセスなど |

ブラウザー接続とネイティブクライアント接続は異なります。本構成の Basic SKU はブラウザー接続用です。ネイティブクライアントで Microsoft Entra 認証を使う構成には Standard 以上などの追加要件があります。

Microsoft Entra サインイン拡張だけではログインできません。必要な権限、サポートされる主体、通信と配置先の条件を確認してください。Azure の管理権限と OS 内のサインイン権限も別です。

Linux VM の初期作成には公開鍵を指定します。秘密鍵やパスワードはこのリポジトリに格納せず、鍵の生成・保持・破棄方針は配置先で決めてください。

## 公開する情報の境界

このリポジトリには汎用のリソース定義と架空の設定例だけを含めます。実際の識別子、個人・組織情報、公開鍵を含む実環境の設定、認証キャッシュ、デプロイ出力は公開しないでください。

`.gitignore` に追加したファイルでも、すでに Git で追跡しているものや強制追加したものは公開され得ます。履歴、差分、添付ファイル、生成物を含めて公開対象を確認する必要があります。

## 公式資料

- [Azure RBAC のスコープ](https://learn.microsoft.com/azure/role-based-access-control/scope-overview)
- [Bastion の Microsoft Entra 認証](https://learn.microsoft.com/azure/bastion/bastion-entra-id-authentication)
- [Linux VM の Microsoft Entra サインイン](https://learn.microsoft.com/entra/identity/devices/howto-vm-sign-in-azure-ad-linux)
- [Linux の Action Run Command](https://learn.microsoft.com/azure/virtual-machines/linux/run-command)
