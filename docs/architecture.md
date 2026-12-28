# システム構成図

本図は `infra/main.bicep` と `infra/environment.bicep` が定義する参照構成です。名前やアドレスは設定例であり、実際の環境情報ではありません。

```mermaid
flowchart TB
    Browser["管理ブラウザー"]
    Entra["Microsoft Entra ID"]
    ARM["Azure Resource Manager / 管理 API"]
    Internet["外部サービス"]
    Monitor["Azure Monitor"]

    subgraph PrimaryRG["Primary Resource Group"]
        BastionIP["Bastion Public IP"]
        subgraph PrimaryVnet["Primary VNet"]
            Bastion["AzureBastionSubnet / Basic Bastion"]
            PrimaryNSG["VM サブネット / NSG"]
            PrimaryNIC["Private NIC"]
            PrimaryVM["Ubuntu VM / System Assigned Identity"]
            PrimaryExtension["AADSSHLoginForLinux"]
            PrimaryNSG --> PrimaryNIC
            PrimaryNIC --> PrimaryVM
            PrimaryVM --- PrimaryExtension
        end
        PrimaryNAT["Standard NAT Gateway / Public IP"]
        Alert["CPU Metric Alert"]
    end

    subgraph SecondaryRG["Secondary Resource Group"]
        subgraph SecondaryVnet["Secondary VNet"]
            SecondaryNSG["VM サブネット / NSG"]
            SecondaryNIC["Private NIC"]
            SecondaryVM["Ubuntu VM"]
            SecondaryNSG --> SecondaryNIC
            SecondaryNIC --> SecondaryVM
        end
        SecondaryNAT["Standard NAT Gateway / Public IP"]
    end

    Browser -->|"HTTPS"| BastionIP
    BastionIP --> Bastion
    Browser -.->|"認証"| Entra
    Bastion -->|"TCP 22"| PrimaryNSG
    PrimaryVM -->|"アウトバウンド"| PrimaryNAT
    SecondaryVM -->|"アウトバウンド"| SecondaryNAT
    PrimaryNAT --> Internet
    SecondaryNAT --> Internet
    PrimaryVM -.->|"ホストメトリック"| Monitor
    Monitor -.-> Alert
    ARM -.->|"管理操作 / RBAC"| PrimaryVM
    ARM -.->|"管理操作 / RBAC"| SecondaryVM
```

## ネットワーク

| 項目 | Primary | Secondary |
|---|---|---|
| VNet | 専用 VNet | 別の専用 VNet |
| サブネット | VM 用、`AzureBastionSubnet` | VM 用のみ |
| VM の受信 | Bastion サブネットからの TCP 22 のみ許可 | 全受信を拒否 |
| VM のパブリック IP | なし | なし |
| VM の外向き通信 | 専用 NAT Gateway 経由 | 別の専用 NAT Gateway 経由 |
| VNet 間の接続 | ピアリング・VPN 等を定義しない | ピアリング・VPN 等を定義しない |

NSG は VM サブネットへ関連付けます。`AzureBastionSubnet` には NSG を関連付けません。NAT Gateway は VM サブネットへ関連付け、Bastion には関連付けません。

両 VM サブネットは `defaultOutboundAccess: false` です。明示的な outbound 拒否ルールは定義せず、NSG の既定の outbound 許可を使用します。NAT Gateway は出口の経路であり、宛先やポートを限定するファイアウォールではありません。

## 管理経路と認証

Primary のブラウザー SSH は Azure Bastion を経由します。Microsoft Entra サインイン拡張とシステム割り当てマネージド ID を定義していますが、必要なロール割り当て、条件付きアクセス、認証先への通信は別途必要です。

Azure Resource Manager の管理 API は SSH とは別の経路です。図中の管理 API の点線は論理的な管理関係を示し、VM への直接の TCP 接続を示すものではありません。ゲスト内で実行される管理操作には、VM Agent とその outbound 通信が必要です。ネットワークの受信拒否だけで、Azure の管理 API 操作まで拒否されるわけではありません。

Secondary には Bastion、Microsoft Entra サインイン拡張、マネージド ID、メトリックアラートを定義していません。

## 公式資料

- [Bastion の構成要件](https://learn.microsoft.com/azure/bastion/configuration-settings)
- [Bastion の Microsoft Entra 認証と必要な SKU](https://learn.microsoft.com/azure/bastion/bastion-entra-id-authentication)
- [NAT Gateway の概要](https://learn.microsoft.com/azure/nat-gateway/nat-overview)
- [Linux VM Agent](https://learn.microsoft.com/azure/virtual-machines/extensions/agent-linux)
