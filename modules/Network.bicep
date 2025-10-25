@description('VirtualNetwork Name')
param VirtualNetworName string

@description('Location')
param location string

@description('AddressPrefixes')
param AddressPrefixes string 

@description('Primera subred')
param subnet1 string

@description('AddressPrefix primera subred')
param addressprefixsubnet1 string

@description('Segunda subred')
param  subnet2 string

@description('AddressPrefix segunda subred')
param addressprefixsubnet2 string


resource VirtualNetwork 'Microsoft.Network/virtualNetworks@2024-10-01' = {
  name: VirtualNetworName 
  location: location
  properties: {
    addressSpace: {
      addressPrefixes: [
        AddressPrefixes
      ]
    }
    subnets: [
      { 
      name: subnet1
      properties: {
        addressPrefix: addressprefixsubnet1
      } 
      }
      { 
        name: subnet2
        properties: {
          addressPrefix: addressprefixsubnet2
          
        }
      }
      
    ]
  }
}

output subnet1id string = VirtualNetwork.properties.subnets[0].id
output subnet2id string = VirtualNetwork.properties.subnets[1].id

output vnet string = VirtualNetwork.id
output vnetname string = VirtualNetworName
