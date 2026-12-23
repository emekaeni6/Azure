
param storageAccountName string
param location string
param fileShareName string = 'profiles'
param shareQuotaGB int = 1024
param storageReplication string = 'Standard_LRS'

@description('Resource tags')
param tags object = {}

resource storageAccount 'Microsoft.Storage/storageAccounts@2023-05-01' = {
  name: storageAccountName
  location: location
  kind: 'StorageV2'
  sku: {
    name: storageReplication
  }
  tags: tags
  properties: {
    accessTier: 'Hot'
    supportsHttpsTrafficOnly: true
    minimumTlsVersion: 'TLS1_2'
    allowBlobPublicAccess: false

    // Required to remain enabled for the documented AD DS setup.
    allowSharedKeyAccess: true

    publicNetworkAccess: 'Enabled'
  }
}

resource fileService 'Microsoft.Storage/storageAccounts/fileServices@2023-05-01' = {
  parent: storageAccount
  name: 'default'
  properties: {
    shareDeleteRetentionPolicy: {
      enabled: true
      days: 14
    }
  }
}

resource fileShare 'Microsoft.Storage/storageAccounts/fileServices/shares@2023-05-01' = {
  parent: fileService
  name: fileShareName
  properties: {
    shareQuota: shareQuotaGB
    accessTier: 'TransactionOptimized'
    enabledProtocols: 'SMB'
  }
}

output storageAccountId string = storageAccount.id
output storageAccountName string = storageAccount.name
output fileShareName string = fileShare.name
output fileShareUrl string = 'https://${storageAccount.name}.file.core.windows.net/${fileShare.name}'
output fslogixUNCPath string = '\\\\${storageAccount.name}.file.core.windows.net\\${fileShare.name}'
