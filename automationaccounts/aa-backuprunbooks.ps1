
$ErrorActionPreference = "Stop"

# ==========================================
# CONFIGURATION
# ==========================================

$StorageAccountName = "YOUR_STORAGE_ACCOUNT_NAME"
$StorageResourceGroup = "YOUR_STORAGE_RESOURCE_GROUP"
$ContainerName = "YOUR_CONTAINER_NAME"
$BackupDate = Get-Date -Format "yyyyMMdd"

# Backup counters
$TotalRunbooks = 0
$TotalSucceeded = 0
$TotalFailed = 0
$TotalSkipped = 0
$TotalSubscriptions = 0
$TotalAutomationAccounts = 0


# ==========================================
# CONNECT USING MANAGED IDENTITY
# ==========================================

Write-Output "Connecting to Azure using managed identity..."

Disable-AzContextAutosave -Scope Process | Out-Null
Connect-AzAccount -Identity -ErrorAction Stop | Out-Null

$CurrentContext = Get-AzContext

if (-not $CurrentContext.Tenant.Id) {
    throw "Unable to determine the Azure tenant."
}

$TenantId = $CurrentContext.Tenant.Id

Write-Output "Connected to tenant: $TenantId"


# ==========================================
# CONNECT TO DESTINATION STORAGE
# ==========================================

Write-Output "Connecting to destination storage account..."

$StorageContext = New-AzStorageContext `
    -StorageAccountName $StorageAccountName `
    -UseConnectedAccount


# ==========================================
# DISCOVER ALL ACCESSIBLE SUBSCRIPTIONS
# ==========================================

Write-Output "Discovering accessible subscriptions..."

$Subscriptions = @(
    Get-AzSubscription -TenantId $TenantId |
        Where-Object { $_.State -eq "Enabled" }
)

if ($Subscriptions.Count -eq 0) {
    throw "No enabled subscriptions were found for this managed identity."
}

Write-Output "Found $($Subscriptions.Count) enabled subscriptions."


# ==========================================
# PROCESS EACH SUBSCRIPTION
# ==========================================

foreach ($Sub in $Subscriptions) {

    Write-Output ""
    Write-Output "=========================================="
    Write-Output "Subscription: $($Sub.Name)"
    Write-Output "Subscription ID: $($Sub.Id)"
    Write-Output "=========================================="

    try {

        # Explicitly select the subscription.
        Set-AzContext `
            -SubscriptionId $Sub.Id `
            -TenantId $TenantId `
            -ErrorAction Stop | Out-Null

        $TotalSubscriptions++

        # Find Automation Accounts in this subscription.
        $AutomationAccounts = @(
            Get-AzAutomationAccount -ErrorAction Stop
        )

        Write-Output "Automation accounts found: $($AutomationAccounts.Count)"

        foreach ($Account in $AutomationAccounts) {

            $TotalAutomationAccounts++

            $AccountName = $Account.AutomationAccountName
            $AccountRG = $Account.ResourceGroupName

            Write-Output ""
            Write-Output "Automation Account: $AccountName"
            Write-Output "Resource Group: $AccountRG"

            try {

                # Get all runbooks in this account.
                $Runbooks = @(
                    Get-AzAutomationRunbook `
                        -ResourceGroupName $AccountRG `
                        -AutomationAccountName $AccountName `
                        -ErrorAction Stop
                )

                Write-Output "Runbooks found: $($Runbooks.Count)"

                foreach ($Runbook in $Runbooks) {

                    $TotalRunbooks++

                    $RunbookName = $Runbook.Name

                    Write-Output "Processing runbook: $RunbookName"

                    # Only back up published runbooks.
                    if ($Runbook.State -ne "Published") {

                        Write-Output "SKIPPED: Runbook is not published."

                        $TotalSkipped++

                        continue
                    }

                    # Create a unique temporary folder.
                    $TempFolder = Join-Path `
                        ([System.IO.Path]::GetTempPath()) `
                        ([guid]::NewGuid().ToString())

                    New-Item `
                        -Path $TempFolder `
                        -ItemType Directory `
                        -Force | Out-Null

                    try {

                        # Export the runbook to a local file.
                        Export-AzAutomationRunbook `
                            -ResourceGroupName $AccountRG `
                            -AutomationAccountName $AccountName `
                            -Name $RunbookName `
                            -OutputFolder $TempFolder `
                            -Force `
                            -ErrorAction Stop | Out-Null

                        # Locate the exported file.
                        $ExportedFiles = @(
                            Get-ChildItem `
                                -Path $TempFolder `
                                -File `
                                -Recurse
                        )

                        if ($ExportedFiles.Count -eq 0) {
                            throw "Export did not produce a file."
                        }

                        foreach ($File in $ExportedFiles) {

                            # Keep the subscription, account, and runbook
                            # separated in Blob Storage.
                            $BlobPath = "$BackupDate/$($Sub.Name)/$AccountName/$($File.Name)"

                            Write-Output "Uploading: $BlobPath"

                            Set-AzStorageBlobContent `
                                -File $File.FullName `
                                -Container $ContainerName `
                                -Blob $BlobPath `
                                -Context $StorageContext `
                                -Force `
                                -ErrorAction Stop | Out-Null
                        }

                        Write-Output "SUCCESS: $RunbookName"

                        $TotalSucceeded++

                    }
                    catch {

                        Write-Output "FAILED: $RunbookName"
                        Write-Output "Reason: $($_.Exception.Message)"

                        $TotalFailed++

                    }
                    finally {

                        # Clean up temporary files.
                        Remove-Item `
                            -Path $TempFolder `
                            -Recurse `
                            -Force `
                            -ErrorAction SilentlyContinue
                    }
                }
            }
            catch {

                Write-Output "ERROR processing account: $AccountName"
                Write-Output $_.Exception.Message

            }
        }
    }
    catch {

        Write-Output "ERROR processing subscription: $($Sub.Name)"
        Write-Output $_.Exception.Message

    }
}


# ==========================================
# FINAL SUMMARY
# ==========================================

Write-Output ""

Write-Output "=========================================="
Write-Output "AZURE AUTOMATION RUNBOOK BACKUP SUMMARY"
Write-Output "=========================================="

Write-Output "Subscriptions processed: $TotalSubscriptions"
Write-Output "Automation Accounts found: $TotalAutomationAccounts"
Write-Output "Runbooks scanned: $TotalRunbooks"
Write-Output "Successfully backed up: $TotalSucceeded"
Write-Output "Failed: $TotalFailed"
Write-Output "Skipped: $TotalSkipped"

Write-Output "=========================================="
Write-Output "Backup process completed."
