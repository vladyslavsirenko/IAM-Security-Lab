param(
    [string]$OutputDir = "C:\IAM-Scripts\access-review-export\before"
)

Import-Module ActiveDirectory
New-Item -ItemType Directory -Path $OutputDir -Force | Out-Null

$Users = Get-ADUser -Filter * -Properties Department, Title, Enabled, LastLogonDate, PasswordNeverExpires, WhenCreated, Description, MemberOf |
    Where-Object { $_.SamAccountName -notin @("Guest", "krbtgt") } |
    Select-Object SamAccountName, Name, Enabled, Department, Title, LastLogonDate, PasswordNeverExpires, WhenCreated, Description,
        @{Name='OU'; Expression={($_.DistinguishedName -split ',', 2)[1]}},
        @{Name='Groups'; Expression={($_.MemberOf | ForEach-Object { (Get-ADGroup $_).Name }) -join '; '}},
        @{Name='GroupCount'; Expression={$_.MemberOf.Count}}

$Users | Export-Csv -Path "$OutputDir\ad-users-access.csv" -NoTypeInformation -Encoding UTF8

$PrivGroups = @("Domain Admins", "Enterprise Admins", "Administrators", "Account Operators", "IT-Admins")
$PrivReport = foreach ($g in $PrivGroups) {
    $grp = Get-ADGroup -Filter "Name -eq '$g'"
    if ($grp) {
        $DirectMembers = (Get-ADGroupMember -Identity $g).SamAccountName
        Get-ADGroupMember -Identity $g -Recursive | Select-Object `
            @{Name='PrivilegedGroup'; Expression={$g}},
            SamAccountName,
            Name,
            objectClass,
            @{Name='AssignmentType'; Expression={ if ($DirectMembers -contains $_.SamAccountName) { 'Direct' } else { 'Nested' } }}
    }
}
$PrivReport | Export-Csv -Path "$OutputDir\ad-privileged-members.csv" -NoTypeInformation -Encoding UTF8

$Groups = Get-ADGroup -Filter "GroupCategory -eq 'Security'" -Properties ManagedBy, Description, Members |
    Where-Object { $_.DistinguishedName -notlike "*CN=Builtin*" -and $_.DistinguishedName -notlike "*CN=Users*" } |
    Select-Object Name, GroupScope, Description,
        @{Name='ManagedBy'; Expression={ if ($_.ManagedBy) { (Get-ADObject $_.ManagedBy).Name } else { 'UNASSIGNED' } }},
        @{Name='MemberCount'; Expression={$_.Members.Count}}

$Groups | Export-Csv -Path "$OutputDir\ad-groups-inventory.csv" -NoTypeInformation -Encoding UTF8

Write-Host "`n[OK] Exported 3 audit CSVs to: $OutputDir" -ForegroundColor Green
Write-Host "`n--- Quick Risk Summary ---" -ForegroundColor Cyan
Write-Host ("Total scoped users:          " + $Users.Count)
Write-Host ("Privileged memberships:      " + $PrivReport.Count)
Write-Host ("Nested privileged hits:      " + ($PrivReport | Where-Object { $_.AssignmentType -eq 'Nested' }).Count)
Write-Host ("PasswordNeverExpires=True:   " + ($Users | Where-Object { $_.PasswordNeverExpires -eq $true }).Count)
Write-Host ("Groups without owner:        " + ($Groups | Where-Object { $_.ManagedBy -eq 'UNASSIGNED' }).Count)