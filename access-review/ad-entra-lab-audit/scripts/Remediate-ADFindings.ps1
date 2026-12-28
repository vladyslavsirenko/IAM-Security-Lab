Import-Module ActiveDirectory

if (Get-ADGroup -Filter "Name -eq 'Temp-Migration-Access'") {
    Remove-ADGroupMember -Identity "Domain Admins" -Members "Temp-Migration-Access" -Confirm:$false -ErrorAction SilentlyContinue
    Remove-ADGroup -Identity "Temp-Migration-Access" -Confirm:$false
    Write-Host "[FIXED] Removed Temp-Migration-Access from Domain Admins and deleted stale group." -ForegroundColor Green
}

foreach ($u in @("j.doe", "a.smith")) {
    if (Get-ADUser -Filter "SamAccountName -eq '$u'") {
        foreach ($g in @("HR-Admins", "Sales-Managers")) {
            $members = (Get-ADGroupMember -Identity $g -ErrorAction SilentlyContinue).SamAccountName
            if ($members -contains $u) {
                Remove-ADGroupMember -Identity $g -Members $u -Confirm:$false
                Write-Host "[FIXED] Removed $u from $g (cross-department privilege creep)." -ForegroundColor Green
            }
        }
    }
}

if (Get-ADUser -Filter "SamAccountName -eq 'svc-legacy-backup'") {
    Remove-ADGroupMember -Identity "IT-Admins" -Members "svc-legacy-backup" -Confirm:$false -ErrorAction SilentlyContinue
    Set-ADUser -Identity "svc-legacy-backup" -Description "Owner: d.miller | Scope: Backup job | Removed IT-Admins on 2026-12-28; migrate to gMSA"
    Write-Host "[FIXED] Stripped IT-Admins from svc-legacy-backup and documented owner." -ForegroundColor Green
}

if (Get-ADUser -Filter "SamAccountName -eq 'p.kowalczyk'") {
    Disable-ADAccount -Identity "p.kowalczyk"
    Remove-ADGroupMember -Identity "Sales-Managers" -Members "p.kowalczyk" -Confirm:$false -ErrorAction SilentlyContinue
    Set-ADUser -Identity "p.kowalczyk" -Description "Offboarded 2026-12-28 (Access Review - contract ended 2026-09-30)"
    if (-not (Get-ADOrganizationalUnit -Filter "Name -eq 'Disabled_Users'")) {
        New-ADOrganizationalUnit -Name "Disabled_Users" -Path "DC=lab,DC=local"
    }
    Get-ADUser "p.kowalczyk" | Move-ADObject -TargetPath "OU=Disabled_Users,DC=lab,DC=local"
    Write-Host "[FIXED] Disabled p.kowalczyk, stripped Sales-Managers, moved to Disabled_Users." -ForegroundColor Green
}

$FixedPassCount = 0
Get-ADUser -Filter * -Properties PasswordNeverExpires |
    Where-Object { $_.PasswordNeverExpires -eq $true -and $_.SamAccountName -notin @("Administrator", "Guest", "krbtgt") -and $_.SamAccountName -notlike "svc-*" } |
    ForEach-Object {
        Set-ADUser -Identity $_.SamAccountName -PasswordNeverExpires $false
        $FixedPassCount++
    }
Write-Host "[FIXED] Cleared PasswordNeverExpires on $FixedPassCount human accounts." -ForegroundColor Green

$FixedGroups = 0
Get-ADGroup -Filter "GroupCategory -eq 'Security'" -Properties ManagedBy |
    Where-Object { $_.DistinguishedName -notlike "*CN=Builtin*" -and $_.DistinguishedName -notlike "*CN=Users*" -and -not $_.ManagedBy } |
    ForEach-Object {
        Set-ADGroup -Identity $_.DistinguishedName -ManagedBy "d.miller"
        $FixedGroups++
    }
Write-Host "[FIXED] Assigned ManagedBy owner (d.miller) to $FixedGroups security groups." -ForegroundColor Green