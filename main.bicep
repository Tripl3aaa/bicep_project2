@description('Vnet1')
param vnet1location string
param vnet1AddressPrefixes string
param vnet1VirtualNetworkName string
param addressprefixsubnet1 string
param addressprefixsubnet2 string
param vnet1subnet1name string
param vnet1subnet2name string

@description('Vnet2')
param vnet2location string
param vnet2AddressPrefixes string
param vnet2VirtualNetworkName string
param vnet2addressprefixsubnet1 string
param vnet2addressprefixsubnet2 string
param vnet2subnet1name string
param vnet2subnet2name string

@description('VnetHub')
param vnethubaddresssprefix string
param bastionprefix string
param vnethubname string
param defaultsubnetprefix string

@description('PrivateDNSzone')
param PrivateDNSname string

@description('Ipforwarding')
param enableIPForwarding bool


module Vnet1 'modules/Network.bicep' = {
  name: 'deployment-${vnet1VirtualNetworkName}'
  params: {
    location:vnet1location 
    AddressPrefixes: vnet1AddressPrefixes
    VirtualNetworName: vnet1VirtualNetworkName
    addressprefixsubnet1: addressprefixsubnet1
    addressprefixsubnet2: addressprefixsubnet2
    subnet1: vnet1subnet1name
    subnet2: vnet1subnet2name
  }
}

module Vnet2 'modules/Network.bicep' = {
  name: 'deployment-${vnet2VirtualNetworkName}'
  params: {
    location: vnet2location
    AddressPrefixes: vnet2AddressPrefixes
    VirtualNetworName: vnet2VirtualNetworkName
    addressprefixsubnet1: vnet2addressprefixsubnet1
    addressprefixsubnet2: vnet2addressprefixsubnet2
    subnet1: vnet2subnet1name
    subnet2: vnet2subnet2name
  }
}

module Vnethub 'modules/Network.bicep' = {
  name: 'deployment-${vnethubname}'
  params: {
    location: vnet1location
    AddressPrefixes: vnethubaddresssprefix
    VirtualNetworName: 'vnethub'
    addressprefixsubnet1: defaultsubnetprefix
    addressprefixsubnet2: bastionprefix
    subnet1: 'vlan1'
    subnet2: 'AzureBastionSubnet'
  }
}

resource vnethubtovnet1 'Microsoft.Network/virtualNetworks/virtualNetworkPeerings@2024-10-01' = {
  name: 'vnethub/hub-to-spokevnet1'
  properties: {
    allowForwardedTraffic: true
    allowGatewayTransit: true
    useRemoteGateways: false
    allowVirtualNetworkAccess: true
    remoteVirtualNetwork: {
      id: Vnet1.outputs.vnet
    }
  }
}

resource vnethubtovnet2 'Microsoft.Network/virtualNetworks/virtualNetworkPeerings@2024-10-01' = {
  name: 'vnethub/hub-to-spokevnet2'
  properties: {
    allowForwardedTraffic: true
    allowGatewayTransit: true
    useRemoteGateways: false
    allowVirtualNetworkAccess: true
    remoteVirtualNetwork: {
      id: Vnet2.outputs.vnet
    }
  }
}

resource vnet1tovnethub 'Microsoft.Network/virtualNetworks/virtualNetworkPeerings@2024-10-01' = {
  name: '${vnet1VirtualNetworkName}/spokevnet1-to-hub'
  properties: {
    allowForwardedTraffic: true
    allowGatewayTransit: false
    useRemoteGateways: false
    allowVirtualNetworkAccess: true
    remoteVirtualNetwork: {
      id: Vnethub.outputs.vnet
    }
  }
}

resource vnet2tovnethub 'Microsoft.Network/virtualNetworks/virtualNetworkPeerings@2024-10-01' = {
  name: '${vnet2VirtualNetworkName}/spokevnet2-to-hub'
  properties: {
    allowForwardedTraffic: true
    allowGatewayTransit: false
    useRemoteGateways: false
    allowVirtualNetworkAccess: true
    remoteVirtualNetwork: {
      id: Vnethub.outputs.vnet
    }
  }
}

resource routetable 'Microsoft.Network/routeTables@2024-10-01' = {
  name: 'routetable'
  location: vnet1location
  properties: {
  }
}

resource routetablevnet2 'Microsoft.Network/routeTables@2024-10-01' = {
  name: 'routable'
  location: vnet2location
  properties: {
  }
}

resource PublicIPBastion 'Microsoft.Network/publicIPAddresses@2024-10-01' = {
  name: 'AzureBastionPublicIP'
  location: 'eastus2'
  sku: {
    name: 'Standard'
  }
  properties: {
    publicIPAddressVersion: 'IPv4'
    publicIPAllocationMethod: 'Static'
    deleteOption: 'Delete'
  }
}

resource AzureBastion 'Microsoft.Network/bastionHosts@2024-10-01' = {
  name: 'AzureBastionSubnet'
  location: vnet1location
  properties: {
    ipConfigurations: [
      { 
        name: 'BastionIpConf'
        properties: {
          subnet: { 
            id: Vnethub.outputs.subnet2id
          }
          publicIPAddress: {
            id: PublicIPBastion.id
          } 
        }
      }
    ]
  }
  sku: {
    name: 'Standard'
  }
}


resource PrivateDNSzone 'Microsoft.Network/privateDnsZones@2024-06-01' = {
  name: PrivateDNSname
  location: 'global'
  properties: {
  }
}

resource privatednszonelinkvnet1 'Microsoft.Network/privateDnsZones/virtualNetworkLinks@2024-06-01' = {
  name: 'privatelink-${uniqueString(vnet1VirtualNetworkName)}'
  parent: PrivateDNSzone
  location: 'global'
  properties: {
    registrationEnabled: true
    virtualNetwork: {
      id: Vnet1.outputs.vnet
    }
  }
}


resource privatednszonelinkvnet2 'Microsoft.Network/privateDnsZones/virtualNetworkLinks@2024-06-01' = {
  name: 'privatelink-${uniqueString(vnet2VirtualNetworkName)}'
  parent: PrivateDNSzone
  location: 'global'
  properties: {
    registrationEnabled: true
    virtualNetwork: {
      id: Vnet2.outputs.vnet
    }
  }
}


resource privatednszonelinkvnethub 'Microsoft.Network/privateDnsZones/virtualNetworkLinks@2024-06-01' = {
  name: 'privatelink-${uniqueString(vnethubname)}'
  parent: PrivateDNSzone
  location: 'global'
  properties: {
    registrationEnabled: true
    virtualNetwork: {
      id: Vnethub.outputs.vnet
    }
  }
}


module StorageAccount1 'modules/storageaccount.bicep' = {
  name: 'deployment-storageaccount'
  params: {
    location: resourceGroup().location
    storageAccountname: 'jocmatest${uniqueString(resourceGroup().id)}'
  }
}


module vm1 'modules/VM.bicep' = {
  name: 'deploy-vm1'
  params: {
    location: vnet1location
    adminpassword: 'Prueb@123`'
    adminusername: 'jocma'
    computername: 'vm1${uniqueString(vnet1location)}'
    nic_ipconf: 'nic1${uniqueString(vnet1location)}'
    subnet: {
      id: Vnet1.outputs.subnet1id
    }
    vmname: 'vm1${uniqueString(vnet1location)}'
    enableIPForwarding: false
  }
}

module vm2 'modules/VM.bicep' = {
  name: 'deploy-vm2'
  params: {
    location: vnet2location
    adminpassword: 'Prueb@123`'
    adminusername: 'jocma'
    computername: 'vm2${uniqueString(vnet1location)}'
    nic_ipconf: 'nic2${uniqueString(vnet1location)}'
    subnet: {
      id: Vnet2.outputs.subnet1id
    }
    vmname: 'vm2${uniqueString(vnet1location)}'
    enableIPForwarding: false
  }
}

module vm3 'modules/VM.bicep' = {
  name: 'deploy-vm3'
  params: {
    location: vnet1location
    adminpassword: 'Prueb@123`'
    adminusername: 'jocma'
    computername: 'vm3${uniqueString(vnet1location)}'
    nic_ipconf: 'nic3${uniqueString(vnet1location)}'
    subnet: {
      id: Vnethub.outputs.subnet1id
    }
    vmname: 'vm3${uniqueString(vnet1location)}'
    enableIPForwarding: enableIPForwarding
  }
}

