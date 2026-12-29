# アクセス構成

この資料は必要な操作と権限境界を説明します。実際のユーザー、グループ、割り当ては格納していません。`infra/` は**ロールの定義・割り当てとアカウント（Microsoft Entra）を作成しません**。

## 参加者の権限

組み込みロールの**閲覧者（Reader）**を、グループのリソースグループに割り当てます。VM・ネットワーク・Bastion・アラート・メトリック・Log Analytics のログを参照できます。VM の開始・停止、設定変更、Run Command はできません。

## 作成後の手動設定

演習用ユーザーはデプロイ時に作成され、`participantPassword` が設定されます。グループごとに別の値にし、安全な経路で伝えます。忘れた場合は、管理者で接続して `sudo passwd <participantUsername>` で設定し直します。

参加者（または Microsoft Entra のセキュリティグループ）に、次を割り当てます。

| スコープ | ロール |
|---|---|
| グループのリソースグループ | 閲覧者（Reader） |

Azure ポータルでは、リソースグループの **アクセス制御 (IAM)** → **追加** → **ロールの割り当ての追加** から割り当てます。Bastion 経由の接続に必要な VM・NIC・Bastion の参照権限も含まれます。

## VM への SSH

| 項目 | 構成・要件 |
|---|---|
| 接続経路 | Azure ポータルのブラウザーから Basic Bastion を経由 |
| ネットワーク | Bastion サブネットから VM の TCP 22 を許可 |
| 認証 | Linux ローカルユーザーのパスワード |
| 管理者 | `adminUsername`。sudo 可。主催者が使用 |
| 演習用ユーザー | `participantUsername`。sudo 不可。パスワードはグループ内で共有 |

共有ユーザーでは、VM 内の操作を個人単位で識別できません。Azure の管理権限と OS 内のサインイン権限は別です。

## 権限の境界

リソースグループスコープの権限は、そのグループ内の現在および将来の対象リソースに作用します。サブスクリプション等の上位スコープから継承した権限があると、他のグループも参照できます。VNet の非接続や NSG の受信拒否は、Azure RBAC の代替ではありません。

## 公開する情報の境界

このリポジトリには汎用のリソース定義と架空の設定例だけを含めます。実際の識別子、個人・組織情報、パスワード、実環境の設定、認証キャッシュ、デプロイ出力は公開しないでください。

`.gitignore` に追加したファイルでも、すでに Git で追跡しているものや強制追加したものは公開され得ます。履歴、差分、添付ファイル、生成物を含めて公開対象を確認する必要があります。

## 公式資料

- [Azure RBAC のスコープ](https://learn.microsoft.com/azure/role-based-access-control/scope-overview)
- [Azure 組み込みロール: 閲覧者](https://learn.microsoft.com/azure/role-based-access-control/built-in-roles/general#reader)
- [Azure Bastion を使用した Linux VM への SSH 接続](https://learn.microsoft.com/azure/bastion/bastion-connect-vm-ssh-linux)
- [Log Analytics へのアクセス管理](https://learn.microsoft.com/azure/azure-monitor/logs/manage-access)
