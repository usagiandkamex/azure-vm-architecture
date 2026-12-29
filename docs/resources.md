# リソース仕様

## 定義するリソース（1 グループ分）

| 種別 | 数 |
|---|---:|
| リソースグループ | 1 |
| Linux VM | 1 |
| OS 管理ディスク | 1 |
| NIC | 1 |
| VNet | 1 |
| サブネット | 2 |
| NSG | 1 |
| NAT Gateway | 1 |
| Standard 静的パブリック IP | 2 |
| Azure Bastion | 1 |
| Log Analytics ワークスペース | 1 |
| データ収集ルールと関連付け | 各 1 |
| Azure Monitor Agent 拡張 | 1 |
| Custom Script Extension（演習用ユーザーの作成） | 1 |
| メトリックアラート | 1 |
| カスタムロール定義（サブスクリプションスコープで作成） | 2 |

OS ディスクは VM の配置時に作成されます。システム割り当てマネージド ID は VM に付随します。

## VM

| 項目 | 設定 |
|---|---|
| SKU | `Standard_D2as_v5` |
| OS | Ubuntu 24.04 LTS |
| イメージ | Publisher `Canonical`、Offer `ubuntu-24_04-lts`、SKU `server` |
| イメージバージョン | 既定は `latest`（デプロイ時点の最新版） |
| OS ディスク | 64 GiB、`StandardSSD_LRS`、キャッシュ `ReadWrite` |
| セキュリティ | Trusted Launch、Secure Boot、vTPM 有効 |
| 認証 | パスワード認証。root の SSH パスワード認証は無効 |
| ユーザー | 管理者（sudo 可）と演習用の一般ユーザー（デプロイ時に作成してパスワードを設定） |
| マネージド ID | システム割り当て（Azure Monitor Agent が使用） |
| VM Agent | 有効 |
| ブート診断 | 有効、専用ストレージアカウントは定義しない |
| Private IP | 動的割り当て |
| VM の Public IP | なし |
| VM 削除時 | OS ディスク・NIC の `deleteOption` は `Delete` |

リージョン、イメージ、Trusted Launch、OS ディスクの最小容量、vCPU クォータ、Azure Policy の適合性は配置先で確認してください。

## ネットワークと命名

`namePrefix` から、`-rg`、`-vnet`、`-nsg`、`-nic`、`-vm`、`-osdisk`、`-nat`、`-nat-pip`、`-bastion`、`-bastion-pip`、`-law`、`-syslog-dcr`、`-cpu-high` を生成します。コンピューター名は `namePrefix` です。

| NSG ルール | 優先度 | 対象 | 動作 |
|---|---:|---|---|
| `Allow-Ssh-From-Bastion` | 100 | Bastion サブネットから TCP 22 | Allow |
| `Deny-Other-Inbound` | 200 | VM サブネットへのその他の受信 | Deny |

Bastion サブネットは `/26` またはそれよりアドレス数の多い範囲が必要です。テンプレートは CIDR の包含・重複を検査しません。

テンプレートには VNet ピアリング、VPN、ルートテーブル、独自 DNS サーバー、アウトバウンドの宛先制限を定義していません。

## 監視

| 項目 | 設定 |
|---|---|
| メトリック | `Microsoft.Compute/virtualMachines` / `Percentage CPU` |
| 条件 | 5 分間の平均が 70% より大きい |
| 評価頻度 | 1 分 |
| Severity | 3 |
| 自動解決 | `autoMitigate: true` |
| 通知先 | なし、`actions: []` |
| Log Analytics | `PerGB2018`、保持 30 日 |
| 収集するログ | Syslog facility `local0`、レベル `Notice` |

診断設定と Action Group は定義していません。

## パラメーター

| 入力 | 意味 | 既定値 |
|---|---|---|
| `location` | 配置リージョン | なし |
| `namePrefix` | グループごとに一意な接頭辞（3〜16 文字） | なし |
| `adminUsername` | Linux 管理者名 | `labadmin` |
| `participantUsername` | 演習用の一般ユーザー名 | `labuser` |
| `adminPassword` | 管理者パスワード（`@secure`、12〜72 文字） | なし |
| `participantPassword` | 演習用ユーザーのパスワード（`@secure`、12〜72 文字）。Custom Script Extension の保護された設定で渡す | なし |
| `imageVersion` | Ubuntu 24.04 のイメージバージョン | `latest` |
| `vnetCidr` / `vmSubnetCidr` / `bastionSubnetCidr` | アドレス範囲 | `10.80.0.0/16` / `10.80.0.0/24` / `10.80.1.0/26` |

サブスクリプションとテナントはテンプレート内に固定していません。

## 出力

`resourceGroupName`、`vmId`、`workspaceName`、`cpuAlertId`、`alertReaderRoleName`、`vmInvestigatorRoleName` を返します。出力されるリソース ID は公開資料に格納しないでください。

`System`、`Environment`、`Group` をリソースのタグとして設定します。

## 公式資料

- [Trusted Launch](https://learn.microsoft.com/azure/virtual-machines/trusted-launch)
- [NSG の概要と既定ルール](https://learn.microsoft.com/azure/virtual-network/network-security-groups-overview)
- [メトリックアラート](https://learn.microsoft.com/azure/azure-monitor/alerts/alerts-metric-overview)
- [データ収集ルール](https://learn.microsoft.com/azure/azure-monitor/essentials/data-collection-rule-overview)
