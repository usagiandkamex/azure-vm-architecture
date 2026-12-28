# リソース仕様

## 定義するリソース

| 種別 | Primary | Secondary | 合計 |
|---|---:|---:|---:|
| リソースグループ | 1 | 1 | 2 |
| Linux VM | 1 | 1 | 2 |
| OS 管理ディスク | 1 | 1 | 2 |
| NIC | 1 | 1 | 2 |
| VNet | 1 | 1 | 2 |
| サブネット | 2 | 1 | 3 |
| NSG | 1 | 1 | 2 |
| NAT Gateway | 1 | 1 | 2 |
| Standard 静的パブリック IP | 2 | 1 | 3 |
| Azure Bastion | 1 | 0 | 1 |
| Microsoft Entra サインイン拡張 | 1 | 0 | 1 |
| メトリックアラート | 1 | 0 | 1 |

OS ディスクは VM の配置時に作成されます。Primary のシステム割り当てマネージド ID は VM に付随します。リソースグループ内にはモジュールのデプロイ記録も作成されます。

## VM

| 項目 | 設定 |
|---|---|
| SKU | `Standard_D2as_v5` |
| OS | Ubuntu 24.04 LTS |
| イメージ | Publisher `Canonical`、Offer `ubuntu-24_04-lts`、SKU `server` |
| イメージバージョン | 外部入力で固定 |
| OS ディスク | 64 GiB、`StandardSSD_LRS`、キャッシュ `ReadWrite` |
| セキュリティ | Trusted Launch、Secure Boot、vTPM 有効 |
| 初期認証 | SSH 公開鍵、SSH パスワード認証無効 |
| VM Agent | 有効 |
| ブート診断 | 有効、専用ストレージアカウントは定義しない |
| Private IP | 動的割り当て |
| VM の Public IP | なし |
| VM 削除時 | OS ディスク・NIC の `deleteOption` は `Delete` |

リージョン、イメージ、Trusted Launch、OS ディスクの最小容量、vCPU クォータ、Azure Policy の適合性は配置先で確認してください。

## ネットワークと命名

`primaryPrefix` と `secondaryPrefix` から、それぞれ `-vnet`、`-nsg`、`-nic`、`-vm`、`-osdisk`、`-nat`、`-nat-pip` を生成します。Primary のみ `-bastion`、`-bastion-pip`、`-cpu-high` を追加します。

VM サブネット名は `snet-vm`、Bastion サブネット名は `AzureBastionSubnet` です。Bastion は Basic、NAT Gateway は Standard です。パブリック IP は Standard / Static です。

| NSG ルール | 優先度 | 対象 | 動作 |
|---|---:|---|---|
| `Allow-Ssh-From-Bastion` | 100 | Primary の Bastion サブネットから TCP 22 | Allow |
| `Deny-Other-Inbound` | 200 | 両 VM サブネットへのその他の受信 | Deny |

Bastion サブネットは `/26` またはそれよりアドレス数の多い範囲が必要です。各サブネットが親 VNet に含まれ、サブネット同士・VNet 同士・既存環境と重複しないことを確認してください。テンプレートは CIDR の包含・重複を検査しません。

テンプレートには VNet ピアリング、VPN、ルートテーブル、独自 DNS サーバー、アウトバウンドの宛先制限を定義していません。

## 監視

Primary VM のホストメトリックを対象とするメトリックアラートを定義します。

| 項目 | 設定 |
|---|---|
| メトリック | `Microsoft.Compute/virtualMachines` / `Percentage CPU` |
| 条件 | 5 分間の平均が 70% より大きい |
| 評価頻度 | 1 分 |
| Severity | 3 |
| 有効状態 | 有効 |
| 自動解決 | `autoMitigate: true` |
| 通知先 | なし、`actions: []` |

Log Analytics、Azure Monitor Agent、診断設定、Action Group は定義していません。ホストメトリックのアラート設定は、ゲスト内のログ収集設定とは別です。

## パラメーター

| 入力 | 意味 |
|---|---|
| `location` | 配置リージョン |
| `primaryResourceGroupName` / `secondaryResourceGroupName` | 異なる専用リソースグループ名 |
| `primaryPrefix` / `secondaryPrefix` | 派生するリソースの名前 |
| `primaryVnetCidr` / `secondaryVnetCidr` | 専用 VNet のアドレス空間 |
| `primaryVmSubnetCidr` / `secondaryVmSubnetCidr` | VM サブネットのアドレス範囲 |
| `bastionSubnetCidr` | Primary の Bastion サブネットのアドレス範囲 |
| `adminUsername` | 配置先で指定する Linux 初期管理者名 |
| `adminSshPublicKey` | SSH 公開鍵のみ |
| `primaryComputerName` / `secondaryComputerName` | OS 内のコンピューター名 |
| `imageVersion` | 利用可能なイメージの固定バージョン |
| `expiresAt` | ISO 8601 形式の保持期限。自動削除ではない |

サブスクリプションとテナントはテンプレート内に固定していません。デプロイを行う場合は、実行環境で接続先を明示的に確認する必要があります。

## 出力

`main.bicep` は `primaryResourceGroupId`、`primaryVmId`、`primaryCpuAlertId`、`secondaryResourceGroupId`、`secondaryVmId` を返します。これらは配置先で生成される実際の ARM リソース ID であり、公開資料に実行結果を格納しないでください。

`System: Azure-Reference-System`、`Environment: Reference`、`ExpiresAt` をリソースのタグとして設定します。VM の停止や保持期限の到来で、その他のリソースが自動的に削除されることはありません。

## 公式資料

- [Trusted Launch](https://learn.microsoft.com/azure/virtual-machines/trusted-launch)
- [NSG の概要と既定ルール](https://learn.microsoft.com/azure/virtual-network/network-security-groups-overview)
- [メトリックアラート](https://learn.microsoft.com/azure/azure-monitor/alerts/alerts-metric-overview)
- [Bicep の出力](https://learn.microsoft.com/azure/azure-resource-manager/bicep/outputs)
