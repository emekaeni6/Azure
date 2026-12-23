using '../../../../modules/compute/AVD/sessionhosts/new-sessionhost.bicep'
param vmName = 'YOUR-VM-NAME'
param location = 'YOUR-LOCATION'
param hostPoolName = 'YOUR-HOST-POOL-NAME'
param hostPoolResourceGroup = 'YOUR-HOST-POOL-RESOURCE-GROUP'
param adminUsername = 'YOUR-ADMIN-USERNAME'
param adminPassword = 'YOUR-ADMIN-PASSWORD'
param domainJoinUsername = 'YOUR-DOMAIN-JOIN-USERNAME'
param domainJoinPassword = 'YOUR-DOMAIN-JOIN-PASSWORD'
param domainName = 'YOUR-DOMAIN-NAME'
param ouPath = 'OU=FSLogix, OU=AVD, OU=Servers, DC=juicecrew, DC=com' //Example
param vnetName = 'YOUR-VNET-NAME'
param subnetName = 'YOUR-SUBNET-NAME'
param vnetResourceGroup = 'YOUR-VNET-RESOURCE-GROUP'
param vmSize = 'YOUR-VM-SIZE'
param imageId = 'YOUR-IMAGE-ID' // Use Golden Image ID
param registrationToken = 'YOUR-REGISTRATION-TOKEN' // Use Registration Token from Host Pool
