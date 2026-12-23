using '../../../../modules/compute/AVD/hostpools/new-hostpool.bicep'
param hostPoolName = 'YOUR-HOST-POOL-NAME'
param location = 'YOUR-LOCATION'
param loadBalancerType = 'YOUR-LOAD-BALANCER-TYPE' // Options: 'BreadthFirst', 'DepthFirst', 'Persistent'
param maxSessionLimit = 10
param validationEnvironment = false
param friendlyName = 'YOUR-FRIENDLY-NAME'

