using 'main.bicep'

param newHostPool = {
  resourceGroupName: 'my-resource-group'
  hostPoolName: 'my-host-pool'
  location: 'eastus'
  loadBalancerType: 'BreadthFirst'
  maxSessionLimit: 10
  validationEnvironment: true
  friendlyName: 'My Host Pool' 
}
