#Authrentication and context setup for Azure Automation Runbook
$resourceID = ""
Connect-AzAccount -Identity -AccountId $resourceID
Set-AzContext -Subscription ""

$vmList = @(
    @(Name = 'YOUR-VM-NAME'; ResourceGroup = 'YOUR-RESOURCE-GROUP')
    @(Name = 'YOUR-VM-NAME-2'; ResourceGroup = 'YOUR-RESOURCE-GROUP-2')
    #Add more VMs as needed
)

foreach ($vm in $vmList) {
    try {
    #Gets the virtual machine object based on the specified name and resource group.
    $vmName = $vm.Name
    $resourceGroupName = $vm.ResourceGroup
    #Restarts the specified virtual machine. The VM must be in a running state for this operation to succeed.
    Write-Host "Rebooting VM: $vmName in Resource Group: $resourceGroupName"
    Restart-AzVM -ResourceGroupName $resourceGroupName -Name $vmName -Force
    } catch {
    Write-Host "Error rebooting VM: $vmName in Resource Group: $resourceGroupName. Error: $($_.Exception.Message)"
    }
}