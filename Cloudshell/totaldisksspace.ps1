$totalUsage = 0
$totalDisks = 0

# Get all subscriptions in the tenant
$subscriptions = Get-AzSubscription

foreach ($sub in $subscriptions) {
    Write-Host "Processing subscription: $($sub.Name)" -ForegroundColor Cyan

    # Set context to current subscription
    Set-AzContext -Subscription $sub.Id

    # Get all managed disks in the current subscription
    $disks = Get-AzDisk
    $totalDisks += $disks.Count

    foreach ($disk in $disks) {
        Write-Host "  Checking disk: $($disk.Name)" -ForegroundColor Yellow

        # SizeInBytes is not directly available; use DiskSizeGB if present
        $diskSizeGB = $disk.DiskSizeGB

        if ($diskSizeGB -gt 0) {
            $totalUsage += ($diskSizeGB * 1GB)
        }
    }
}

Write-Host "============================================"
Write-Host "Total Managed Disks: $totalDisks"
Write-Host ("Total Allocated Size (Bytes): " + "{0:N0}" -f $totalUsage)
Write-Host ("Total Allocated Size (GB): " + "{0:N2}" -f ($totalUsage / 1GB))
Write-Host ("Total Allocated Size (TB): " + "{0:N2}" -f ($totalUsage / 1TB))
Write-Host "============================================"