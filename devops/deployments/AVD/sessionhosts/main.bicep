targetScope = 'resourceGroup'

//Shared Parameters
param location string
param adminUsername string
@secure()
param adminPassword string
param domainJoinUsername string
@secure()
param domainJoinPassword string
param domainName string
param ouPath string


// New Session Host Parameters
param deploynewhostpool bool = false
param newsessionhost array = []
param newhostPoolName string
param newvmName string = ''
param newhostpoolresourcegroup string
param vnetName string
param subnetName string
param vnetResourceGroup string
param newvmSize string
param newimageId string
@secure()
param newregistrationToken string

//Create Specific Parameters for New Host Pool below


module newSessionHostModule '../../../modules/compute/AVD/sessionhosts/new-sessionhost.bicep' = {
  name: 'newSessionHostModule'
  params: {
    vmName: newvmName
    location: location
    hostPoolName: newhostPoolName
    hostPoolResourceGroup: newhostpoolresourcegroup
    adminUsername: adminUsername
    adminPassword: adminPassword
    domainJoinUsername: domainJoinUsername
    domainJoinPassword: domainJoinPassword
    domainName: domainName
    ouPath: ouPath
    registrationToken: newregistrationToken
    vnetName: vnetName
    subnetName: subnetName
    vmSize: newvmSize
    vnetResourceGroup: vnetResourceGroup
    imageId: newimageId
  }
}
