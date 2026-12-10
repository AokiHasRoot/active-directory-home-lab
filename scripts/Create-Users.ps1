# Create-Users.ps1
# Creates 22 users across IT, HR and Sales in the EliTech Employees OU,
# then adds each department's users to its security group (GG_IT, GG_HR, GG_Sales).
# Run on the domain controller as Administrator.

$users = @"
First,Last,Dept
James,Carter,IT
Devon,Reed,IT
Nina,Patel,IT
Marcus,Hill,IT
Leah,Kim,IT
Omar,Haddad,IT
Tyler,Brooks,IT
Maria,Lopez,HR
Grace,Turner,HR
Andre,Willis,HR
Hannah,Cole,HR
Victor,Nguyen,HR
Paige,Foster,HR
Priya,Shah,Sales
Lucas,Bennett,Sales
Chloe,Ramirez,Sales
Ethan,Ward,Sales
Zoe,Mitchell,Sales
Caleb,Price,Sales
Ava,Morgan,Sales
Noah,Sullivan,Sales
Isabel,Cruz,Sales
"@ | ConvertFrom-Csv

$ou = (Get-ADOrganizationalUnit -Filter 'Name -eq "EliTech Employees"').DistinguishedName
$names = @{ IT = "Information Technology"; HR = "Human Resources"; Sales = "Sales" }
$pw = Read-Host "Temporary password" -AsSecureString   # prompted, never stored in the script

foreach ($u in $users) {
    $login = ($u.First.Substring(0,1) + $u.Last).ToLower()
    $full  = "$($u.First) $($u.Last)"
    New-ADUser -Name $full -DisplayName $full -GivenName $u.First -Surname $u.Last `
        -SamAccountName $login -UserPrincipalName "$login@elidsi.local" `
        -Department $names[$u.Dept] -Company "EliTech Solutions" `
        -Path "OU=$($u.Dept),$ou" `
        -AccountPassword $pw -ChangePasswordAtLogon $true -Enabled $true
}

# Create the department groups if needed and add everyone in each OU
foreach ($d in "IT","HR","Sales") {
    if (-not (Get-ADGroup -Filter "Name -eq 'GG_$d'")) {
        New-ADGroup -Name "GG_$d" -GroupScope Global -Path "OU=$d,$ou"
    }
    $members = Get-ADUser -Filter * -SearchBase "OU=$d,$ou"
    Add-ADGroupMember -Identity "GG_$d" -Members $members
    "$d : $(@($members).Count) users"
}