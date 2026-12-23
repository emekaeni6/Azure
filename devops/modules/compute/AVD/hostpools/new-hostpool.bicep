
param hostPoolName string
param location string

@allowed([
  'BreadthFirst'
  'DepthFirst'
])
param loadBalancerType string = 'BreadthFirst'

param maxSessionLimit int = 10
param validationEnvironment bool = false
param friendlyName string

resource hostPool 'Microsoft.DesktopVirtualization/hostPools@2024-04-03' = {
  name: hostPoolName
  location: location
  properties: {
    hostPoolType: 'Pooled'
    loadBalancerType: loadBalancerType
    maxSessionLimit: maxSessionLimit
    validationEnvironment: validationEnvironment
    preferredAppGroupType: 'Desktop'
    startVMOnConnect: true
    friendlyName: friendlyName
  }
}

output hostPoolId string = hostPool.id
output hostPoolName string = hostPool.name
