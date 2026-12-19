using './main.bicep'

//Shared Parameters
param location = 'westus3'
param adminUsername = ''
param adminPassword = ''
param domainJoinUsername = ''
param domainJoinPassword = ''
param domainName = ''
param ouPath = 'OU=FSLogix, OU=AVD, OU=Servers, DC=juicecrew, DC=com' //Example


// New Session Host Parameters
param deploynewhostpool = false
param newsessionhost = [
  'jc-genjs-1' //examples
  'jc-genjs-2'
]
param newhostPoolName = ''
param newvmName  = ''
param newhostpoolresourcegroup = ''
param vnetName = ''
param subnetName = ''
param vnetResourceGroup = ''
param newvmSize = 'Standard_D4s_v3'
param newimageId = '' // Use Golden Image ID
param newregistrationToken = ''
