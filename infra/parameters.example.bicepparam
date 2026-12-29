using './main.bicep'

// Fictional names and addresses. Review and replace for an approved target.
param location = 'japaneast'
param namePrefix = 'reference-g01'
param vnetCidr = '10.80.0.0/16'
param vmSubnetCidr = '10.80.0.0/24'
param bastionSubnetCidr = '10.80.1.0/26'
param adminUsername = 'labadmin'
param participantUsername = 'labuser'

// No environment-specific account or secret values are stored here.
param adminPassword = readEnvironmentVariable('SYSTEM_ADMIN_PASSWORD')
param participantPassword = readEnvironmentVariable('SYSTEM_PARTICIPANT_PASSWORD')
