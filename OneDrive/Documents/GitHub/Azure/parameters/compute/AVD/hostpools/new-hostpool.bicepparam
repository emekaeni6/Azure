using '../../../../modules/compute/AVD/hostpools/new-hostpool.bicep'
param hostPoolName = ''
param location = 'eastus'
param loadBalancerType = 'BreadthFirst'
param maxSessionLimit = 10
param validationEnvironment = false
param friendlyName = ''

