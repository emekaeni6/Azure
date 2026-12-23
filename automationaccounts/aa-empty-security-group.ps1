$groupname = "YOUR-GROUP-NAME"
$ groupid = "YOUR-GROUP-ID"
$clientid = "YOUR-CLIENT-ID"
$tenantid = "YOUR-TENANT-ID"

$cred = Get-AutomationPSCredential -Name "AzureRunAsConnection"

$psCredential = New-Object System.Management.Automation.PSCredential ($clientid, $cred.Password)
Connect-AzAccount -ServicePrincipal -Tenant $tenantid -ApplicationId -Credential $psCredential

$member = Get-AzADGroupMember -GroupDisplayName $groupname

foreach ($user in $member) {
    Remove-AzADGroupMember -GroupDisplayName $groupname -MemberObjectId $user.Id -Confirm:$false
}
