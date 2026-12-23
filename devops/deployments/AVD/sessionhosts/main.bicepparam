using './main.bicep'

//Shared Parameters
param location = 'westus3'
param adminUsername = 'YOUR-ADMIN-USERNAME'
param adminPassword = 'YOUR-ADMIN-PASSWORD'
param domainJoinUsername = 'YOUR-DOMAIN-JOIN-USERNAME'
param domainJoinPassword = 'YOUR-DOMAIN-JOIN-PASSWORD'
param domainName = 'YOUR-DOMAIN-NAME'
param ouPath = 'OU=FSLogix, OU=AVD, OU=Servers, DC=juicecrew, DC=com' //Example


// New Session Host Parameters
param deploynewhostpool = false
param newsessionhost = [
  'jc-genjs-1' //examples
  'jc-genjs-2'
]
param newhostPoolName = 'YOUR-HOST-POOL-NAME'
param newvmName  = 'YOUR-VM-NAME'
param newhostpoolresourcegroup = 'YOUR-HOST-POOL-RESOURCE-GROUP'
param vnetName = 'YOUR-VNET-NAME'
param subnetName = 'YOUR-SUBNET-NAME'
param vnetResourceGroup = 'YOUR-VNET-RESOURCE-GROUP'
param newvmSize = 'YOUR-VM-SIZE'
param newimageId = 'YOUR-IMAGE-ID' // Use Golden Image ID
param newregistrationToken = 'YOUR-REGISTRATION-TOKEN' // Use Registration Token from Host Pool
