using './main.bicep'

// Fictional names and addresses. Review and replace for an approved target.
param location = 'japaneast'
param primaryResourceGroupName = 'reference-primary-rg'
param secondaryResourceGroupName = 'reference-secondary-rg'
param primaryPrefix = 'reference-primary'
param secondaryPrefix = 'reference-secondary'
param primaryVnetCidr = '10.80.0.0/16'
param primaryVmSubnetCidr = '10.80.0.0/24'
param bastionSubnetCidr = '10.80.1.0/26'
param secondaryVnetCidr = '10.81.0.0/16'
param secondaryVmSubnetCidr = '10.81.0.0/24'
param primaryComputerName = 'reference-primary'
param secondaryComputerName = 'reference-secondary'

// No environment-specific account, key or image values are stored here.
param adminUsername = readEnvironmentVariable('SYSTEM_ADMIN_USERNAME')
param adminSshPublicKey = readEnvironmentVariable('SYSTEM_ADMIN_SSH_PUBLIC_KEY')
param imageVersion = readEnvironmentVariable('SYSTEM_IMAGE_VERSION')
param expiresAt = readEnvironmentVariable('SYSTEM_EXPIRES_AT')
