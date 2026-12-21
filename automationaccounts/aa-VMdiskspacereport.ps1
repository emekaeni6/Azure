
# ============================================================
# AZURE VM DISK SPACE REPORT
# ALL SUBSCRIPTIONS | WINDOWS + LINUX
# LOG ANALYTICS / INSIGHTSMETRICS
# EXPORT CSV TO AZURE STORAGE ACCOUNT
# ============================================================

$ErrorActionPreference = "Continue"

# ============================================================
# STORAGE ACCOUNT CONFIGURATION - UPDATE THESE VALUES
# ============================================================

$StorageAccountName = "YOUR-STORAGE-ACCOUNT"
$StorageSubscriptionId = "YOUR-STORAGE-SUBSCRIPTION-ID"
$StorageResourceGroup = "YOUR-STORAGE-RESOURCE-GROUP"
$ContainerName = "reports"

# ============================================================
# OUTPUT CONFIGURATION
# ============================================================

$ReportName = "Azure-VM-Disk-Report-$(Get-Date -Format 'yyyyMMdd-HHmmss').csv"
$OutputFolder = $env:TEMP
$CsvPath = Join-Path $OutputFolder $ReportName

# ============================================================
# AUTHENTICATION
# ============================================================

Write-Output "Connecting to Azure using Managed Identity..."

Disable-AzContextAutosave -Scope Process | Out-Null
Connect-AzAccount -Identity -ErrorAction Stop

# ============================================================
# LOG ANALYTICS QUERY
# WINDOWS + LINUX
# ============================================================

$Query = @'
InsightsMetrics
| where TimeGenerated > ago(24h)
| where Origin == "vm.azm.ms"
| where Namespace == "LogicalDisk"
| where Name in ("FreeSpacePercentage", "FreeSpaceMB")
| extend ParsedTags = parse_json(Tags)
| extend Disk = tostring(ParsedTags["vm.azm.ms/mountId"])
| where isnotempty(Disk)
| where Disk !startswith "/snap/"
| where Disk !startswith "/var/lib/docker/"
| summarize arg_max(TimeGenerated, Val)
by Computer, _ResourceId, Disk, Name
| summarize
FreePercent = maxif(Val, Name == "FreeSpacePercentage"),
FreeMB = maxif(Val, Name == "FreeSpaceMB"),
PercentCount = countif(Name == "FreeSpacePercentage"),
MBCount = countif(Name == "FreeSpaceMB"),
LastUpdated = max(TimeGenerated)
by Computer, _ResourceId, Disk
| where PercentCount > 0
| where MBCount > 0
| extend FreeGB = round(FreeMB / 1024.0, 2)
| extend TotalGB = iff(
FreePercent > 0,
round(FreeGB * 100.0 / FreePercent, 2),
real(null)
)
| extend UsedGB = iff(
isnotnull(TotalGB),
round(TotalGB - FreeGB, 2),
real(null)
)
| project
Computer,
_ResourceId,
Disk,
TotalGB,
UsedGB,
FreeGB,
FreePercent,
LastUpdated
'@

# ============================================================
# GET ALL ENABLED SUBSCRIPTIONS
# ============================================================

Write-Output "Getting Azure subscriptions..."

$Subscriptions = @(
Get-AzSubscription |
Where-Object { $_.State -eq "Enabled" }
)

Write-Output "Enabled subscriptions found: $($Subscriptions.Count)"

# ============================================================
# RESULT COLLECTION
# ============================================================

$Results = [System.Collections.Generic.List[object]]::new()
$Failures = [System.Collections.Generic.List[object]]::new()

# ============================================================
# PROCESS EACH SUBSCRIPTION
# ============================================================

foreach ($Subscription in $Subscriptions) {

Write-Output ""
Write-Output "================================================"
Write-Output "SUBSCRIPTION: $($Subscription.Name)"
Write-Output "ID: $($Subscription.Id)"
Write-Output "================================================"

try {

# Set subscription context
Set-AzContext `
-SubscriptionId $Subscription.Id `
-ErrorAction Stop |
Out-Null

# ----------------------------------------------------
# FIND LOG ANALYTICS WORKSPACES
# ----------------------------------------------------

Write-Output "Finding Log Analytics workspaces..."

$Workspaces = @(
Get-AzOperationalInsightsWorkspace `
-ErrorAction Stop
)

if ($Workspaces.Count -eq 0) {

Write-Warning "No workspaces found in $($Subscription.Name)"
continue
}

Write-Output "Workspaces found: $($Workspaces.Count)"

# ----------------------------------------------------
# QUERY EACH WORKSPACE
# ----------------------------------------------------

foreach ($Workspace in $Workspaces) {

Write-Output "Querying workspace: $($Workspace.Name)"

try {

$Response = Invoke-AzOperationalInsightsQuery `
-WorkspaceId $Workspace.CustomerId `
-Query $Query `
-ErrorAction Stop

foreach ($Row in $Response.Results) {

$Results.Add(
[PSCustomObject]@{

SubscriptionName = $Subscription.Name
SubscriptionId = $Subscription.Id

WorkspaceName = $Workspace.Name
WorkspaceId = $Workspace.CustomerId

Computer = $Row.Computer
ResourceId = $Row._ResourceId
Disk = $Row.Disk

TotalGB = $Row.TotalGB
UsedGB = $Row.UsedGB
FreeGB = $Row.FreeGB
FreePercent = $Row.FreePercent

LastUpdated = $Row.LastUpdated
}
)
}

Write-Output "Records returned: $($Response.Results.Count)"

}
catch {

$Message = "Workspace $($Workspace.Name): $($_.Exception.Message)"

Write-Warning $Message

$Failures.Add(
[PSCustomObject]@{
Subscription = $Subscription.Name
Workspace = $Workspace.Name
Error = $Message
}
)
}
}
}
catch {

$Message = "Subscription $($Subscription.Name): $($_.Exception.Message)"

Write-Warning $Message

$Failures.Add(
[PSCustomObject]@{
Subscription = $Subscription.Name
Workspace = "N/A"
Error = $Message
}
)
}
}

# ============================================================
# EXPORT CSV
# ============================================================

Write-Output ""
Write-Output "Preparing CSV report..."

if ($Results.Count -gt 0) {

$Results |
Export-Csv `
-Path $CsvPath `
-NoTypeInformation `
-Encoding UTF8

}
else {

Write-Warning "No disk records were returned."

$Headers = @(
"SubscriptionName",
"SubscriptionId",
"WorkspaceName",
"WorkspaceId",
"Computer",
"ResourceId",
"Disk",
"TotalGB",
"UsedGB",
"FreeGB",
"FreePercent",
"LastUpdated"
)

($Headers -join ",") |
Set-Content -Path $CsvPath -Encoding UTF8
}

Write-Output "CSV created: $CsvPath"
Write-Output "Total disk records: $($Results.Count)"

# ============================================================
# CONNECT TO DESTINATION STORAGE ACCOUNT
# ============================================================

Write-Output ""
Write-Output "Connecting to destination Storage Account..."

try {

Set-AzContext `
-SubscriptionId $StorageSubscriptionId `
-ErrorAction Stop |
Out-Null

# Verify Storage Account
$StorageAccount = Get-AzStorageAccount `
-ResourceGroupName $StorageResourceGroup `
-Name $StorageAccountName `
-ErrorAction Stop

Write-Output "Storage Account found: $StorageAccountName"

# Managed Identity authentication to Blob Storage
$StorageContext = New-AzStorageContext `
-StorageAccountName $StorageAccountName `
-UseConnectedAccount

# --------------------------------------------------------
# CREATE CONTAINER IF IT DOES NOT EXIST
# --------------------------------------------------------

$Container = Get-AzStorageContainer `
-Name $ContainerName `
-Context $StorageContext `
-ErrorAction SilentlyContinue

if (-not $Container) {

Write-Output "Creating container: $ContainerName"

New-AzStorageContainer `
-Name $ContainerName `
-Context $StorageContext `
-Permission Off `
-ErrorAction Stop |
Out-Null
}

# --------------------------------------------------------
# UPLOAD CSV
# --------------------------------------------------------

Write-Output "Uploading CSV report..."

Set-AzStorageBlobContent `
-File $CsvPath `
-Container $ContainerName `
-Blob $ReportName `
-Context $StorageContext `
-Force `
-ErrorAction Stop |
Out-Null

Write-Output "============================================"
Write-Output "CSV UPLOAD SUCCESSFUL"
Write-Output "============================================"
Write-Output "Storage Account: $StorageAccountName"
Write-Output "Resource Group: $StorageResourceGroup"
Write-Output "Container: $ContainerName"
Write-Output "File: $ReportName"

}
catch {

Write-Error "Storage operation failed: $($_.Exception.Message)"
throw
}
finally {

if (Test-Path $CsvPath) {
Remove-Item $CsvPath -Force
}
}

# ============================================================
# FINAL SUMMARY
# ============================================================

Write-Output ""
Write-Output "============================================"
Write-Output "FINAL REPORT SUMMARY"
Write-Output "============================================"

Write-Output "Subscriptions processed: $($Subscriptions.Count)"
Write-Output "Disk records collected: $($Results.Count)"
Write-Output "Failures: $($Failures.Count)"

if ($Failures.Count -gt 0) {

Write-Output "Some subscriptions/workspaces encountered errors."

foreach ($Failure in $Failures) {
Write-Output "$($Failure.Subscription) | $($Failure.Workspace) | $($Failure.Error)"
}
}

Write-Output "Runbook completed."
Write-Output "============================================"