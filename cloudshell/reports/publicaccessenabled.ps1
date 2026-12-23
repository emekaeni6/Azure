# Storage account destination
$StorageSubscriptionId = "YOUR-STORAGE-SUBSCRIPTION-ID"
$StorageResourceGroup  = "YOUR-STORAGE-RESOURCE-GROUP"
$StorageAccountName    = "YOUR-STORAGE-ACCOUNT"
$ContainerName         = "reports"


$Results = @()

# Scan all enabled subscriptions
Get-AzSubscription | Where-Object State -eq "Enabled" | ForEach-Object {

    Set-AzContext -SubscriptionId $_.Id | Out-Null

    Get-AzStorageAccount | Where-Object {
        $_.PublicNetworkAccess -eq "Enabled"
    } | ForEach-Object {

        $Results += [PSCustomObject]@{
            Subscription   = (Get-AzContext).Subscription.Name
            ResourceGroup  = $_.ResourceGroupName
            StorageAccount = $_.StorageAccountName
            Location       = $_.Location
            PublicAccess   = $_.PublicNetworkAccess
            DefaultAction  = $_.NetworkRuleSet.DefaultAction
            BlobPublicAccess = $_.AllowBlobPublicAccess
            SKU            = $_.Sku.Name
        }
    }
}

# Export CSV
$CsvPath = "$HOME/PublicStorageAccounts.csv"
$Results | Export-Csv $CsvPath -NoTypeInformation

# Connect to destination storage account
Set-AzContext -SubscriptionId $StorageSubscriptionId | Out-Null

$Context = New-AzStorageContext `
    -StorageAccountName $StorageAccountName `
    -UseConnectedAccount

# Upload CSV
Set-AzStorageBlobContent `
    -File $CsvPath `
    -Container $ContainerName `
    -Blob "PublicStorageAccounts.csv" `
    -Context $Context `
    -Force

Write-Host "Public network enabled accounts found: $($Results.Count)"
Write-Host "Report uploaded to $StorageAccountName/$ContainerName"
