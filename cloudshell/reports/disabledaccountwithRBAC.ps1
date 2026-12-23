
# Storage account settings
$StorageSubscriptionId = "YOUR-STORAGE-SUBSCRIPTION-ID"
$StorageResourceGroup  = "YOUR-STORAGE-RESOURCE-GROUP"
$StorageAccountName    = "YOUR-STORAGE-ACCOUNT"
$ContainerName         = "reports"

# Connect to Azure and Graph
Connect-AzAccount
Connect-MgGraph -Scopes "User.Read.All"

# Get disabled users
$DisabledUsers = Get-MgUser -All -Filter "accountEnabled eq false" `
    -Property Id, DisplayName, UserPrincipalName

# Create user lookup
$UserLookup = @{}
$DisabledUsers | ForEach-Object { $UserLookup[$_.Id] = $_ }

$Results = foreach ($Subscription in (Get-AzSubscription | Where-Object State -eq "Enabled")) {

    Write-Host "Scanning $($Subscription.Name)..."

    Set-AzContext -SubscriptionId $Subscription.Id | Out-Null

    Get-AzRoleAssignment -Scope "/subscriptions/$($Subscription.Id)" -AtScopeAndBelow |
        Where-Object {
            $_.ObjectType -eq "User" -and $UserLookup.ContainsKey($_.ObjectId)
        } |
        ForEach-Object {
            $User = $UserLookup[$_.ObjectId]

            [PSCustomObject]@{
                UserName      = $User.DisplayName
                UserPrincipal = $User.UserPrincipalName
                UserObjectId  = $User.Id
                Subscription  = $Subscription.Name
                Role          = $_.RoleDefinitionName
                Scope         = $_.Scope
            }
        }
}

# Export report
$CsvPath = "$HOME/DisabledUsersWithRBAC.csv"
$Results | Export-Csv $CsvPath -NoTypeInformation

# Upload to Azure Storage
Set-AzContext -SubscriptionId $StorageSubscriptionId | Out-Null

$Context = New-AzStorageContext -StorageAccountName $StorageAccountName -UseConnectedAccount

Set-AzStorageBlobContent -File $CsvPath -Container $ContainerName `
    -Blob "DisabledUsersWithRBAC.csv" -Context $Context -Force

# Summary
Write-Host "Disabled users: $($DisabledUsers.Count)"
Write-Host "RBAC assignments found: $($Results.Count)"
Write-Host "Report uploaded successfully."
