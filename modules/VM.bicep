
param vmname string
param location string
param computername string

param adminusername string

@secure()
param adminpassword string

param nic_ipconf string
param subnet object

param enableIPForwarding bool

var imageReference = {
  'Ubuntu-2004': {
    publisher: 'Canonical'
    offer: '0001-com-ubuntu-server-focal'
    sku: '20_04-lts-gen2'
    version: 'latest'
  }
}

resource vm 'Microsoft.Compute/virtualMachines@2025-04-01' = {
  name: vmname
  location: location
  properties: {
    hardwareProfile: {
      vmSize: 'Standard_D2s_v3'
    }
    osProfile: {
      computerName:computername
      adminPassword:adminpassword
      adminUsername: adminusername
    }
    networkProfile: {
      networkInterfaces: [
        { id: nic.id 
        } 
      ]
    }
    storageProfile: {
          osDisk: {
      createOption: 'FromImage'
      managedDisk: {
        storageAccountType: 'Premium_LRS'
      }
    }
    imageReference: imageReference['Ubuntu-2004']
    }
  
  }

}

resource nic 'Microsoft.Network/networkInterfaces@2024-10-01' = {
  name: nic_ipconf
  location: location
  properties: {
    ipConfigurations: [
      { 
        name: 'ipconf${uniqueString(resourceGroup().id)}'
        properties: {
          subnet: {
            id: subnet.id 
          }
        }
      }
    ]
    enableIPForwarding: enableIPForwarding
  }
}
