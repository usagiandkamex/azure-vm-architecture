targetScope = 'subscription'

@description('Deployment region approved for the target environment.')
param location string

@description('Unique per group, for example lab-g01. Used for the resource group, resource names and custom role names.')
@minLength(3)
@maxLength(16)
param namePrefix string

@description('Linux administrator user name.')
param adminUsername string = 'labadmin'

@description('Non-admin Linux user for participants. Created during deployment with participantPassword.')
param participantUsername string = 'labuser'

@description('Linux administrator password. Enter at the Azure CLI secure prompt; never save it.')
@secure()
@minLength(12)
@maxLength(72)
param adminPassword string

@description('Participant user password. Enter at the Azure CLI secure prompt; never save it.')
@secure()
@minLength(12)
@maxLength(72)
param participantPassword string

@description('Ubuntu 24.04 image version. "latest" uses the newest image available at deployment.')
param imageVersion string = 'latest'

@description('Approved address spaces. Groups are not peered, so every group can use the same ones.')
param vnetCidr string = '10.80.0.0/16'
param vmSubnetCidr string = '10.80.0.0/24'
param bastionSubnetCidr string = '10.80.1.0/26'

var tags = {
  System: 'Azure-Reference-System'
  Environment: 'HandsOn'
  Group: namePrefix
}

// Role names include the group prefix so that another group's deployment never rewrites this group's assignable scope.
var alertReaderRoleName = 'HandsOn-AlertReader-${namePrefix}'
var vmInvestigatorRoleName = 'HandsOn-VM-Investigator-${namePrefix}'

resource rg 'Microsoft.Resources/resourceGroups@2024-03-01' = {
  name: '${namePrefix}-rg'
  location: location
  tags: tags
}

module environment './environment.bicep' = {
  name: '${namePrefix}-environment'
  scope: rg
  params: {
    location: location
    prefix: namePrefix
    vnetCidr: vnetCidr
    vmSubnetCidr: vmSubnetCidr
    bastionSubnetCidr: bastionSubnetCidr
    adminUsername: adminUsername
    participantUsername: participantUsername
    adminPassword: adminPassword
    participantPassword: participantPassword
    imageVersion: imageVersion
    tags: tags
  }
}

resource alertReaderRole 'Microsoft.Authorization/roleDefinitions@2022-04-01' = {
  name: guid(subscription().id, alertReaderRoleName)
  properties: {
    roleName: alertReaderRoleName
    description: 'Read alert instances and metric alert rules in one hands-on resource group.'
    type: 'CustomRole'
    permissions: [
      {
        actions: [
          'Microsoft.AlertsManagement/alerts/read'
          'Microsoft.Insights/metricAlerts/read'
        ]
        notActions: []
        dataActions: []
        notDataActions: []
      }
    ]
    assignableScopes: [
      rg.id
    ]
  }
}

resource vmInvestigatorRole 'Microsoft.Authorization/roleDefinitions@2022-04-01' = {
  name: guid(subscription().id, vmInvestigatorRoleName)
  properties: {
    roleName: vmInvestigatorRoleName
    description: 'Read the hands-on VM, its metrics, and the data in its Log Analytics workspace.'
    type: 'CustomRole'
    permissions: [
      {
        actions: [
          'Microsoft.Compute/virtualMachines/read'
          'Microsoft.Compute/virtualMachines/instanceView/read'
          'Microsoft.Insights/Metrics/Read'
          'Microsoft.OperationalInsights/workspaces/read'
          'Microsoft.OperationalInsights/workspaces/query/read'
        ]
        notActions: []
        dataActions: [
          'Microsoft.OperationalInsights/workspaces/tables/data/read'
        ]
        notDataActions: []
      }
    ]
    assignableScopes: [
      rg.id
    ]
  }
}

output resourceGroupName string = rg.name
output vmId string = environment.outputs.vmId
output workspaceName string = environment.outputs.workspaceName
output cpuAlertId string = environment.outputs.cpuAlertId
output alertReaderRoleName string = alertReaderRole.properties.roleName
output vmInvestigatorRoleName string = vmInvestigatorRole.properties.roleName
