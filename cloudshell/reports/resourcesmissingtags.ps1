# ==========================================
# Azure Resource Tagging Compliance Audit
# ==========================================

# Storage Account Destination
$StorageSubscriptionId = "YOUR-STORAGE-SUBSCRIPTION-ID"
$StorageAccountName    = "YOUR-STORAGE-ACCOUNT"
$ContainerName         = "reports"

# Required Tags
$RequiredTags = @(
    "Owner",
    "Environment",
    "CostCenter"
)

# Report Settings
$Timestamp = Get-Date -Format "yyyyMMdd_HHmmss"

$CsvPath = Join-Path $HOME "ResourceTaggingReport_$Timestamp.csv"
$BlobName = "ResourceTaggingReport_$Timestamp.csv"

# Initialize tracking
$Results = @()
$FailedSubscriptions = @()
$SuccessfulSubscriptions = 0

# Validate Configuration
if ($StorageSubscriptionId -eq "YOUR-STORAGE-SUBSCRIPTION-ID" -or
    $StorageAccountName -eq "YOUR-STORAGE-ACCOUNT") {

    throw "Please configure the destination storage account."
}

# ==========================================
# Connect to Azure
# ==========================================

try {
    Connect-AzAccount -ErrorAction Stop
}
catch {
    throw "Azure authentication failed: $_"
}

# Get Enabled Subscriptions
$Subscriptions = @(
    Get-AzSubscription -ErrorAction Stop |
        Where-Object State -eq "Enabled"
)

if ($Subscriptions.Count -eq 0) {
    throw "No enabled subscriptions found."
}

# ==========================================
# Scan Azure Resources
# ==========================================

foreach ($Subscription in $Subscriptions) {

    Write-Host "Scanning: $($Subscription.Name)" `
        -ForegroundColor Cyan

    try {

        Set-AzContext `
            -SubscriptionId $Subscription.Id `
            -ErrorAction Stop |
            Out-Null

        $Resources = Get-AzResource -ErrorAction Stop

        foreach ($Resource in $Resources) {

            $MissingTags = @(
                foreach ($Tag in $RequiredTags) {

                    $Value = $Resource.Tags[$Tag]

                    if ([string]::IsNullOrWhiteSpace([string]$Value)) {
                        $Tag
                    }
                }
            )

            if ($MissingTags.Count -gt 0) {

                $Results += [PSCustomObject]@{

                    ScanDate      = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
                    Subscription  = $Subscription.Name
                    SubscriptionId = $Subscription.Id
                    ResourceGroup = $Resource.ResourceGroupName
                    ResourceName  = $Resource.Name
                    ResourceId    = $Resource.ResourceId
                    ResourceType  = $Resource.ResourceType

                    Owner         = $Resource.Tags["Owner"]
                    Environment   = $Resource.Tags["Environment"]
                    CostCenter    = $Resource.Tags["CostCenter"]

                    MissingTags   = $MissingTags -join ", "
                }
            }
        }

        $SuccessfulSubscriptions++

        Write-Host "Completed: $($Subscription.Name)" `
            -ForegroundColor Green

    }
    catch {

        Write-Warning "Failed scanning $($Subscription.Name): $_"

        $FailedSubscriptions += $Subscription.Name

        continue
    }
}

# ==========================================
# Export CSV
# ==========================================

try {

    if ($Results.Count -gt 0) {

        $Results |
            Export-Csv `
                -Path $CsvPath `
                -NoTypeInformation `
                -Encoding UTF8 `
                -ErrorAction Stop

    }
    else {

        # Generate an empty report with headers
        $Headers = @(
            "ScanDate",
            "Subscription",
            "SubscriptionId",
            "ResourceGroup",
            "ResourceName",
            "ResourceId",
            "ResourceType",
            "Owner",
            "Environment",
            "CostCenter",
            "MissingTags"
        )

        $Headers -join "," |
            Set-Content -Path $CsvPath -Encoding UTF8
    }

}
catch {

    throw "CSV export failed: $_"
}

# ==========================================
# Upload Report to Azure Blob Storage
# ==========================================

try {

    Set-AzContext `
        -SubscriptionId $StorageSubscriptionId `
        -ErrorAction Stop |
        Out-Null

    $StorageContext = New-AzStorageContext `
        -StorageAccountName $StorageAccountName `
        -UseConnectedAccount `
        -ErrorAction Stop

    # Verify destination container
    $Container = Get-AzStorageContainer `
        -Name $ContainerName `
        -Context $StorageContext `
        -ErrorAction SilentlyContinue

    if (-not $Container) {
        throw "Storage container '$ContainerName' does not exist."
    }

    # Upload report
    Set-AzStorageBlobContent `
        -File $CsvPath `
        -Container $ContainerName `
        -Blob $BlobName `
        -Context $StorageContext `
        -Force `
        -ErrorAction Stop |
        Out-Null

    Write-Host "Report uploaded successfully." `
        -ForegroundColor Green

}
catch {

    Write-Error "Blob upload failed: $_"

}

# ==========================================
# Audit Summary
# ==========================================

Write-Host "`n========== AUDIT SUMMARY ==========" `
    -ForegroundColor Green

Write-Host "Total subscriptions: $($Subscriptions.Count)"

Write-Host "Successfully scanned: $SuccessfulSubscriptions"

Write-Host "Failed subscriptions: $($FailedSubscriptions.Count)"

Write-Host "Resources missing tags: $($Results.Count)"

Write-Host "Local report: $CsvPath"

Write-Host "Blob destination: $StorageAccountName/$ContainerName/$BlobName"

if ($FailedSubscriptions.Count -gt 0) {

    Write-Host "`nFailed subscriptions:" -ForegroundColor Yellow

    $FailedSubscriptions | ForEach-Object {
        Write-Host " - $_"
    }
}
