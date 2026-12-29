using './main.bicep'

// Fictional names and addresses. Review and replace for an approved target.
param location = 'japaneast'
param namePrefix = 'reference-g01'
param vnetCidr = '10.80.0.0/16'
param vmSubnetCidr = '10.80.0.0/24'
param bastionSubnetCidr = '10.80.1.0/26'
param adminUsername = 'labadmin'
param participantUsername = 'labuser'

// No environment-specific account, secret or image values are stored here.
param adminPassword = readEnvironmentVariable('SYSTEM_ADMIN_PASSWORD')
param imageVersion = readEnvironmentVariable('SYSTEM_IMAGE_VERSION')
param owner = readEnvironmentVariable('SYSTEM_OWNER')
param expiresAt = readEnvironmentVariable('SYSTEM_EXPIRES_AT')
