targetScope = 'subscription'

type HostPoolConf = {
  resourceGroupName: string
  hostPoolName: string
  location: string
  friendlyName: string
  validationEnvironment: bool
  maxSessionLimit: int
  loadBalancerType: string
}

param newHostPool HostPoolConf

module newHostPoolModule '../../../modules/compute/AVD/hostpools/new-hostpool.bicep' = {
  name: 'newHostPoolModule'
  scope: resourceGroup(newHostPool.resourceGroupName)
  params: {
    hostPoolName: newHostPool.hostPoolName
    location: newHostPool.location
    loadBalancerType: newHostPool.loadBalancerType
    maxSessionLimit: newHostPool.maxSessionLimit
    validationEnvironment: newHostPool.validationEnvironment
    friendlyName: newHostPool.friendlyName
  }
}
