# システム構成図

本図は `infra/main.bicep` と `infra/environment.bicep` が 1 グループ分として定義する参照構成です。名前やアドレスは設定例であり、実際の環境情報ではありません。

```mermaid
flowchart TB
    Browser["管理ブラウザー"]
    ARM["Azure Resource Manager / 管理 API"]
    Internet["外部サービス / Azure Monitor エンドポイント"]

    subgraph RG["Resource Group（グループごと）"]
        BastionIP["Bastion Public IP"]
        subgraph VNet["専用 VNet"]
            Bastion["AzureBastionSubnet / Basic Bastion"]
            NSG["VM サブネット / NSG"]
            NIC["Private NIC"]
            VM["Ubuntu VM / Azure Monitor Agent"]
            NSG --> NIC
            NIC --> VM
        end
        NAT["Standard NAT Gateway / Public IP"]
        Alert["CPU Metric Alert"]
        DCR["データ収集ルール（Syslog local0）"]
        LAW["Log Analytics ワークスペース"]
    end

    Browser -->|"HTTPS"| BastionIP
    BastionIP --> Bastion
    Bastion -->|"TCP 22"| NSG
    VM -->|"アウトバウンド"| NAT
    NAT --> Internet
    DCR -.->|"収集設定"| VM
    VM -.->|"Syslog"| LAW
    VM -.->|"ホストメトリック"| Alert
    ARM -.->|"管理操作 / RBAC"| VM
```

## ネットワーク

| 項目 | 設定 |
|---|---|
| VNet | グループごとの専用 VNet |
| サブネット | `snet-vm`、`AzureBastionSubnet` |
| VM の受信 | Bastion サブネットからの TCP 22 のみ許可 |
| VM のパブリック IP | なし |
| VM の外向き通信 | NAT Gateway 経由 |
| グループ間の接続 | ピアリング・VPN 等を定義しない |

NSG は VM サブネットへ関連付けます。`AzureBastionSubnet` には NSG を関連付けません。NAT Gateway は VM サブネットへ関連付け、Bastion には関連付けません。

VM サブネットは `defaultOutboundAccess: false` です。明示的な outbound 拒否ルールは定義せず、NSG の既定の outbound 許可を使用します。NAT Gateway は出口の経路であり、宛先やポートを限定するファイアウォールではありません。

## 管理経路と認証

ブラウザー SSH は Azure Bastion を経由し、Linux ローカルユーザーのパスワードで認証します。

Azure Resource Manager の管理 API は SSH とは別の経路です。図中の点線は論理的な管理関係を示し、VM への直接の TCP 接続を示すものではありません。ネットワークの受信拒否だけで、Azure の管理 API 操作まで拒否されるわけではありません。

## 監視の流れ

- ホストメトリック（`Percentage CPU`）はアラートで評価します。
- ゲストの Syslog `local0` / `Notice` は、Azure Monitor Agent がデータ収集ルールに従って Log Analytics へ送ります。
- アプリケーションのテレメトリは定義していません。

## 公式資料

- [Bastion の構成要件](https://learn.microsoft.com/azure/bastion/configuration-settings)
- [NAT Gateway の概要](https://learn.microsoft.com/azure/nat-gateway/nat-overview)
- [Azure Monitor Agent の概要](https://learn.microsoft.com/azure/azure-monitor/agents/azure-monitor-agent-overview)
- [Linux VM Agent](https://learn.microsoft.com/azure/virtual-machines/extensions/agent-linux)
