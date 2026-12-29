targetScope = 'resourceGroup'

param location string
param prefix string
param vnetCidr string
param vmSubnetCidr string
param bastionSubnetCidr string
param adminUsername string
param participantUsername string
@secure()
@minLength(12)
@maxLength(72)
param adminPassword string
@secure()
@minLength(12)
@maxLength(72)
param participantPassword string
param imageVersion string
param tags object

// Creates the participant account and sets its password. Safe to run again on redeployment.
var participantSetupTemplate = '''
#!/bin/bash
set -Eeuo pipefail
cloud-init status --wait >/dev/null 2>&1 || true
if [ __PARTICIPANT__ = __ADMIN__ ]; then
  printf 'The participant user must differ from the administrator.\n' >&2
  exit 1
fi
if getent passwd __PARTICIPANT__ >/dev/null; then
  if [ "$(id -u __PARTICIPANT__)" -lt 1000 ] || id -nG __PARTICIPANT__ | grep -qwE 'sudo|admin'; then
    printf '__PARTICIPANT__ is a system or privileged account; refusing to change it.\n' >&2
    exit 1
  fi
else
  useradd --create-home --user-group --shell /bin/bash __PARTICIPANT__
fi
printf '%s:%s\n' __PARTICIPANT__ "$(printf '%s' __PASSWORD_BASE64__ | base64 -d)" | chpasswd
if ! grep -qx 'Match User root' /etc/ssh/sshd_config; then
  cat >> /etc/ssh/sshd_config <<'SSHD_MATCH'

Match User root
    PasswordAuthentication no
SSHD_MATCH
fi
# Ubuntu 24.04 starts sshd on demand, so its runtime directory may not exist yet.
install -d -m 0755 /run/sshd
/usr/sbin/sshd -t
test "$(/usr/sbin/sshd -T -C user=__PARTICIPANT__,host=localhost,addr=127.0.0.1 | awk '$1 == "passwordauthentication" { print $2 }')" = yes
test "$(/usr/sbin/sshd -T -C user=__ADMIN__,host=localhost,addr=127.0.0.1 | awk '$1 == "passwordauthentication" { print $2 }')" = yes
test "$(/usr/sbin/sshd -T -C user=root,host=localhost,addr=127.0.0.1 | awk '$1 == "passwordauthentication" { print $2 }')" = no
systemctl try-reload-or-restart ssh
'''
// A Windows checkout saves this file with CRLF, which bash cannot execute. The password is inserted base64-encoded.
var participantSetupScript = replace(replace(replace(replace(participantSetupTemplate, '\r', ''), '__PARTICIPANT__', participantUsername), '__ADMIN__', adminUsername), '__PASSWORD_BASE64__', base64(participantPassword))

resource nsg 'Microsoft.Network/networkSecurityGroups@2024-05-01' = {
  name: '${prefix}-nsg'
  location: location
  tags: tags
  properties: {
    securityRules: [
      {
        name: 'Allow-Ssh-From-Bastion'
        properties: {
          priority: 100
          direction: 'Inbound'
          access: 'Allow'
          protocol: 'Tcp'
          sourceAddressPrefix: bastionSubnetCidr
          sourcePortRange: '*'
          destinationAddressPrefix: '*'
          destinationPortRange: '22'
        }
      }
      {
        name: 'Deny-Other-Inbound'
        properties: {
          priority: 200
          direction: 'Inbound'
          access: 'Deny'
          protocol: '*'
          sourceAddressPrefix: '*'
          sourcePortRange: '*'
          destinationAddressPrefix: '*'
          destinationPortRange: '*'
        }
      }
    ]
  }
}

resource natPublicIp 'Microsoft.Network/publicIPAddresses@2024-05-01' = {
  name: '${prefix}-nat-pip'
  location: location
  tags: tags
  sku: {
    name: 'Standard'
  }
  properties: {
    publicIPAllocationMethod: 'Static'
  }
}

resource natGateway 'Microsoft.Network/natGateways@2024-05-01' = {
  name: '${prefix}-nat'
  location: location
  tags: tags
  sku: {
    name: 'Standard'
  }
  properties: {
    publicIpAddresses: [
      {
        id: natPublicIp.id
      }
    ]
  }
}

resource vnet 'Microsoft.Network/virtualNetworks@2024-05-01' = {
  name: '${prefix}-vnet'
  location: location
  tags: tags
  properties: {
    addressSpace: {
      addressPrefixes: [
        vnetCidr
      ]
    }
    subnets: [
      {
        name: 'snet-vm'
        properties: {
          addressPrefix: vmSubnetCidr
          defaultOutboundAccess: false
          networkSecurityGroup: {
            id: nsg.id
          }
          natGateway: {
            id: natGateway.id
          }
        }
      }
      {
        name: 'AzureBastionSubnet'
        properties: {
          addressPrefix: bastionSubnetCidr
        }
      }
    ]
  }
}

resource bastionPublicIp 'Microsoft.Network/publicIPAddresses@2024-05-01' = {
  name: '${prefix}-bastion-pip'
  location: location
  tags: tags
  sku: {
    name: 'Standard'
  }
  properties: {
    publicIPAllocationMethod: 'Static'
  }
}

resource bastion 'Microsoft.Network/bastionHosts@2024-05-01' = {
  name: '${prefix}-bastion'
  location: location
  tags: tags
  sku: {
    name: 'Basic'
  }
  properties: {
    ipConfigurations: [
      {
        name: 'configuration'
        properties: {
          subnet: {
            id: '${vnet.id}/subnets/AzureBastionSubnet'
          }
          publicIPAddress: {
            id: bastionPublicIp.id
          }
        }
      }
    ]
  }
}

resource nic 'Microsoft.Network/networkInterfaces@2024-05-01' = {
  name: '${prefix}-nic'
  location: location
  tags: tags
  properties: {
    ipConfigurations: [
      {
        name: 'ipconfig1'
        properties: {
          privateIPAllocationMethod: 'Dynamic'
          subnet: {
            id: '${vnet.id}/subnets/snet-vm'
          }
        }
      }
    ]
  }
}

resource vm 'Microsoft.Compute/virtualMachines@2024-07-01' = {
  name: '${prefix}-vm'
  location: location
  tags: tags
  identity: {
    type: 'SystemAssigned'
  }
  properties: {
    hardwareProfile: {
      vmSize: 'Standard_D2as_v5'
    }
    storageProfile: {
      imageReference: {
        publisher: 'Canonical'
        offer: 'ubuntu-24_04-lts'
        sku: 'server'
        version: imageVersion
      }
      osDisk: {
        name: '${prefix}-osdisk'
        createOption: 'FromImage'
        diskSizeGB: 64
        caching: 'ReadWrite'
        deleteOption: 'Delete'
        managedDisk: {
          storageAccountType: 'StandardSSD_LRS'
        }
      }
    }
    osProfile: {
      computerName: prefix
      adminUsername: adminUsername
      adminPassword: adminPassword
      linuxConfiguration: {
        disablePasswordAuthentication: false
        provisionVMAgent: true
      }
    }
    securityProfile: {
      securityType: 'TrustedLaunch'
      uefiSettings: {
        secureBootEnabled: true
        vTpmEnabled: true
      }
    }
    networkProfile: {
      networkInterfaces: [
        {
          id: nic.id
          properties: {
            primary: true
            deleteOption: 'Delete'
          }
        }
      ]
    }
    diagnosticsProfile: {
      bootDiagnostics: {
        enabled: true
      }
    }
  }
}

resource workspace 'Microsoft.OperationalInsights/workspaces@2023-09-01' = {
  name: '${prefix}-law'
  location: location
  tags: tags
  properties: {
    retentionInDays: 30
    sku: {
      name: 'PerGB2018'
    }
  }
}

resource dataCollectionRule 'Microsoft.Insights/dataCollectionRules@2022-06-01' = {
  name: '${prefix}-syslog-dcr'
  location: location
  tags: tags
  properties: {
    dataSources: {
      syslog: [
        {
          name: 'labSyslog'
          streams: [
            'Microsoft-Syslog'
          ]
          facilityNames: [
            'local0'
          ]
          logLevels: [
            'Notice'
          ]
        }
      ]
    }
    destinations: {
      logAnalytics: [
        {
          name: 'labWorkspace'
          workspaceResourceId: workspace.id
        }
      ]
    }
    dataFlows: [
      {
        streams: [
          'Microsoft-Syslog'
        ]
        destinations: [
          'labWorkspace'
        ]
      }
    ]
  }
}

resource azureMonitorLinuxAgent 'Microsoft.Compute/virtualMachines/extensions@2024-07-01' = {
  parent: vm
  name: 'AzureMonitorLinuxAgent'
  location: location
  tags: tags
  properties: {
    publisher: 'Microsoft.Azure.Monitor'
    type: 'AzureMonitorLinuxAgent'
    typeHandlerVersion: '1.34'
    autoUpgradeMinorVersion: true
    enableAutomaticUpgrade: true
    settings: {}
  }
}

resource dataCollectionRuleAssociation 'Microsoft.Insights/dataCollectionRuleAssociations@2022-06-01' = {
  name: '${prefix}-syslog-dcr-association'
  scope: vm
  properties: {
    dataCollectionRuleId: dataCollectionRule.id
  }
  dependsOn: [
    azureMonitorLinuxAgent
  ]
}

// Protected settings are encrypted and only decrypted on the VM.
resource participantUser 'Microsoft.Compute/virtualMachines/extensions@2024-07-01' = {
  parent: vm
  name: 'ParticipantUser'
  location: location
  tags: tags
  properties: {
    publisher: 'Microsoft.Azure.Extensions'
    type: 'CustomScript'
    typeHandlerVersion: '2.1'
    autoUpgradeMinorVersion: true
    protectedSettings: {
      commandToExecute: 'echo ${base64(participantSetupScript)} | base64 -d | bash'
    }
  }
  dependsOn: [
    azureMonitorLinuxAgent
  ]
}

resource cpuAlert 'Microsoft.Insights/metricAlerts@2018-03-01' = {
  name: '${prefix}-cpu-high'
  location: 'global'
  tags: tags
  properties: {
    description: 'Average host CPU greater than 70 percent over five minutes.'
    severity: 3
    enabled: true
    scopes: [
      vm.id
    ]
    evaluationFrequency: 'PT1M'
    windowSize: 'PT5M'
    autoMitigate: true
    criteria: {
      'odata.type': 'Microsoft.Azure.Monitor.SingleResourceMultipleMetricCriteria'
      allOf: [
        {
          name: 'HighCpu'
          metricNamespace: 'Microsoft.Compute/virtualMachines'
          metricName: 'Percentage CPU'
          operator: 'GreaterThan'
          threshold: 70
          timeAggregation: 'Average'
          criterionType: 'StaticThresholdCriterion'
          skipMetricValidation: false
        }
      ]
    }
    actions: []
  }
}

output vmId string = vm.id
output workspaceName string = workspace.name
output cpuAlertId string = cpuAlert.id
