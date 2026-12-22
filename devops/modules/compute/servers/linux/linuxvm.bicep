param vmName string
param adminUsername string
param location string
param vnetName string
param subnetName string
param vnetResourceGroup string
param sshKeyName string
param sshKeyResourceGroup string
param imageOffer string
param imagePublisher string
param imageSku string
param imageVersion string

resource vnet 'Microsoft.Network/virtualNetworks@2023-04-01' existing = {
  name: vnetName
  scope: resourceGroup(vnetResourceGroup)
}
resource subnet 'Microsoft.Network/virtualNetworks/subnets@2023-04-01' existing = {
  name: subnetName
  parent: vnet
}
resource sshKey 'Microsoft.Compute/sshPublicKeys@2023-03-01' existing = {
  name: sshKeyName
  scope: resourceGroup(sshKeyResourceGroup)
}
resource nic 'Microsoft.Network/networkInterfaces@2023-04-01' = {
  name: '${vmName}-nic'
  location: location
  properties: {
    ipConfigurations: [
      {
        name: 'ipconfig1'
        properties: {
          subnet: {
            id: subnet.id
          }
          privateIPAllocationMethod: 'Dynamic'
        }
      }
    ]
  }
}
resource vm 'Microsoft.Compute/virtualMachines@2023-03-01' = {
  name: vmName
  location: location
  properties: {
    hardwareProfile: {
      vmSize: 'Standard_B2s'
    }
    osProfile: {
      computerName: vmName
      adminUsername: adminUsername
      linuxConfiguration: {
        disablePasswordAuthentication: true
        ssh: {
          publicKeys: [
            {path: '/home/${adminUsername}/.ssh/authorized_keys'
             keyData: sshKey.properties.publicKey
            }
          ]
        }
      }
    }
    storageProfile: {
      imageReference: {
        offer: imageOffer
        publisher: imagePublisher
        sku: imageSku
        version: imageVersion
      }
      osDisk: {
        createOption: 'FromImage'
        managedDisk: {
          storageAccountType: 'Standard_LRS'
        }
        deleteOption: 'Delete'
      }
    } 
    networkProfile: {
      networkInterfaces: [
        {
          id: nic.id
        }
      ]
    }
  }
}
output vmId string = vm.id
output nicId string = nic.id
output subnetId string = subnet.id
output vmName string = vm.name
