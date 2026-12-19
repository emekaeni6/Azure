param hostPoolName string
param location string
param loadBalancerType string
param maxSessionLimit int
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
