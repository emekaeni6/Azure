# Entra ID - Remove All Users from Security Group

# Security Group Object ID
$GroupId = "YOUR-SECURITY-GROUP-OBJECT-ID"

# Connect using Automation Managed Identity
Connect-MgGraph -Identity -NoWelcome

# Get all users in the group
$Users = Get-MgGroupMemberAsUser -GroupId $GroupId -All

Write-Host "Users found: $($Users.Count)"

# Remove users from group
foreach ($User in $Users) {

    Write-Host "Removing: $($User.DisplayName)"

    Remove-MgGroupMemberByRef `
        -GroupId $GroupId `
        -DirectoryObjectId $User.Id
}

Write-Host "Completed. All users removed from the group."

Disconnect-MgGraph
