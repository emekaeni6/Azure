using '../../../../modules/compute/AVD/fslogix/fslogixstore.bicep'

param storageAccountName = 'YOUR-FSLOGIX-STORAGE-NAME'
param location = 'YOUR-LOCATION'

param fileShareName = 'profiles'
param shareQuotaGB = 1024
param storageReplication = 'Standard_LRS'

param tags = {
  Environment: 'Production'
  Workload: 'AVD-FSLogix'
  ManagedBy: 'Azure-Bicep'
}
