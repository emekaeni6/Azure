# Storage account destination
$StorageSubscriptionId = "YOUR-STORAGE-SUBSCRIPTION-ID"
$StorageResourceGroup  = "YOUR-STORAGE-RESOURCE-GROUP"
$StorageAccountName    = "YOUR-STORAGE-ACCOUNT"
$ContainerName         = "reports"

$Results = @()

# Scan all enabled subscriptions
Get-AzSubscription | Where-Object State -eq "Enabled" | ForEach-Object {

    Set-AzContext -SubscriptionId $_.Id | Out-Null

    Get-AzDisk | Where-Object DiskState -eq "Unattached" |
    ForEach-Object {

        $Results += [PSCustomObject]@{
            Subscription  = $_.Id
            ResourceGroup = $_.ResourceGroupName
            DiskName      = $_.Name
            Location      = $_.Location
            SizeGB        = $_.DiskSizeGB
            SKU           = $_.Sku.Name
            Created       = $_.TimeCreated
        }
    }
}

# Export CSV locally
$CsvPath = "$HOME/UnattachedDisks.csv"
$Results | Export-Csv $CsvPath -NoTypeInformation

# Switch to storage account subscription
Set-AzContext -SubscriptionId $StorageSubscriptionId | Out-Null

# Connect to storage using Azure credentials
$Context = New-AzStorageContext `
    -StorageAccountName $StorageAccountName `
    -UseConnectedAccount

# Upload CSV
Set-AzStorageBlobContent `
    -File $CsvPath `
    -Container $ContainerName `
    -Blob "UnattachedDisks.csv" `
    -Context $Context `
    -Force

Write-Host "Total unattached disks: $($Results.Count)"
Write-Host "CSV uploaded to $StorageAccountName/$ContainerName"
