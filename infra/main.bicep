targetScope = 'subscription'

@description('Deployment region approved for the target environment.')
param location string

@description('Distinct dedicated resource group names.')
@minLength(1)
param primaryResourceGroupName string
@minLength(1)
param secondaryResourceGroupName string

@description('Resource name prefixes; review all generated names before deployment.')
@minLength(1)
@maxLength(30)
param primaryPrefix string
@minLength(1)
@maxLength(30)
param secondaryPrefix string

@description('Approved non-overlapping address spaces and subnets.')
param primaryVnetCidr string
param primaryVmSubnetCidr string
param bastionSubnetCidr string
param secondaryVnetCidr string
param secondaryVmSubnetCidr string

@description('Linux bootstrap administrator name supplied by the target environment.')
param adminUsername string

@description('SSH public key only. Never supply a private key.')
@minLength(1)
param adminSshPublicKey string

@minLength(1)
@maxLength(64)
param primaryComputerName string
@minLength(1)
@maxLength(64)
param secondaryComputerName string

@description('Pinned Ubuntu 24.04 image version verified in the target region.')
param imageVersion string

@description('Approved ISO 8601 retention deadline. This tag does not delete resources.')
param expiresAt string

var tags = {
  System: 'Azure-Reference-System'
  Environment: 'Reference'
  ExpiresAt: expiresAt
}

resource primaryRg 'Microsoft.Resources/resourceGroups@2024-03-01' = {
  name: primaryResourceGroupName
  location: location
  tags: tags
}

resource secondaryRg 'Microsoft.Resources/resourceGroups@2024-03-01' = {
  name: secondaryResourceGroupName
  location: location
  tags: tags
}

module primary './environment.bicep' = {
  name: '${primaryPrefix}-environment'
  scope: primaryRg
  params: {
    location: location
    prefix: primaryPrefix
    vnetCidr: primaryVnetCidr
    vmSubnetCidr: primaryVmSubnetCidr
    bastionSubnetCidr: bastionSubnetCidr
    isPrimary: true
    adminUsername: adminUsername
    adminSshPublicKey: adminSshPublicKey
    computerName: primaryComputerName
    imageVersion: imageVersion
    tags: tags
  }
}

module secondary './environment.bicep' = {
  name: '${secondaryPrefix}-environment'
  scope: secondaryRg
  params: {
    location: location
    prefix: secondaryPrefix
    vnetCidr: secondaryVnetCidr
    vmSubnetCidr: secondaryVmSubnetCidr
    bastionSubnetCidr: ''
    isPrimary: false
    adminUsername: adminUsername
    adminSshPublicKey: adminSshPublicKey
    computerName: secondaryComputerName
    imageVersion: imageVersion
    tags: tags
  }
}

output primaryResourceGroupId string = primaryRg.id
output primaryVmId string = primary.outputs.vmId
output primaryCpuAlertId string = primary.outputs.cpuAlertId
output secondaryResourceGroupId string = secondaryRg.id
output secondaryVmId string = secondary.outputs.vmId
