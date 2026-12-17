# Active Directory Home Lab
 
A hands-on Windows Server 2022 Active Directory lab built in VirtualBox. It covers user provisioning with PowerShell, least-privilege file shares, Group Policy, password and lockout policy, and common help desk tasks, each backed by screenshots.

I wanted a better understanding of Active Directory and the everyday tasks help desk technicians handle. I'd never used AD before this lab, so it was my introduction to the basics. My goal is to land a job in IT or help desk, and I didn't have experience with the tool nearly every help desk job touches, so instead of applying for jobs with no experience and wondering why I wasn't getting hired, I took it on myself to learn.

| | |
|---|---|
| **Domain** | `Elidsi.local` |
| **Directory size** | 25 users in 3 departments (IT, HR, Sales) |
| **Tools** | Windows Server 2022, Windows 11 Pro, VirtualBox, PowerShell, Group Policy Management |
 
## Contents
 
1. [Environment](#1-environment)
2. [Users and groups](#2-users-and-groups)
3. [Shared folders and least privilege](#3-shared-folders-and-least-privilege)
4. [Group Policy](#4-group-policy)
5. [Password and lockout policy](#5-password-and-lockout-policy)
6. [Help desk tasks](#6-help-desk-tasks)
7. [Problems and fixes](#problems-and-fixes)
8. [What I learned](#what-i-learned)
9. [Scripts](#scripts)
 
---
 
## 1. Environment
 
| Machine | OS | Role |
|---|---|---|
| `WIN-EELKN0OBE6G` (`192.168.10.80`) | Windows Server 2022 | Domain controller, DNS and file server |
| `SALES-PC01` | Windows 11 Pro | Domain-joined client |
 
Both VMs sit on the same VirtualBox network. The client uses the domain controller as its preferred DNS server, which is what lets it find and join the domain.
 
![Network diagram](screenshots/01-environment/network-diagram.png)
 
**DNS resolving the domain from the client**
 
![nslookup resolving elidsi.local](screenshots/01-environment/nslookup-success.png)
 
**Client joined to the domain**
 
![Client domain membership](screenshots/01-environment/client-domain-joined.png)
 
---
 
## 2. Users and groups
 
Accounts live in an `EliTech Employees` parent OU with one OU per department. Each department has a global security group (`GG_IT`, `GG_HR`, `GG_Sales`), so permissions can be given to groups instead of individual users.
 
```text
Elidsi.local
└── EliTech Employees
    ├── HR     (GG_HR)
    ├── IT     (GG_IT)
    └── Sales  (GG_Sales)
```
 
![OU structure](screenshots/02-users-and-groups/ou-structure.png)
 
### Manual account creation
 
I created three accounts by hand first, one per department, to learn the process before scripting it. Sarah Mitchell in HR is the fully documented example.
 
I made these before the script existed, so they originally used a different logon format (`sarah.mitchell`, where the script uses first initial plus last name, like `pshah`). I renamed Mike Johnson (IT) and Tod Milsap (Sales) to match, so Sarah is the only one that still differs.
 
![New user wizard](screenshots/02-users-and-groups/sarah-new-user.png)
![General tab](screenshots/02-users-and-groups/sarah-account-general.png)
![Account tab](screenshots/02-users-and-groups/sarah-account-settings.png)
![Organization tab](screenshots/02-users-and-groups/sarah-account-organization.png)
![Group membership](screenshots/02-users-and-groups/sarah-account-group-membership.png)
 
### Bulk creation with PowerShell
 
I created the other 22 accounts with [`Create-Users.ps1`](scripts/Create-Users.ps1). It creates each user in the correct OU with department and company set, forces a password change at first logon, then creates the security groups and adds each department's users. The temporary password is prompted for and never stored in the script.
 
![Bulk user creation output: 8 IT, 7 HR, 10 Sales](screenshots/02-users-and-groups/bulk-user-creation-output.png)
 
All 25 accounts share the same company name:
 
![Company name check](screenshots/02-users-and-groups/company-name-verify.png)
 
### Final directory
 
I took these screenshots after the help desk tasks in section 6. Lucas Bennett moved from Sales to IT (so Sales has 9 users and IT has 9), and Noah Sullivan's account in Sales is disabled.
 
| HR (7) | IT (9) | Sales (9) |
|---|---|---|
| ![HR users](screenshots/02-users-and-groups/hr-ou-users.png) | ![IT users](screenshots/02-users-and-groups/it-ou-users.png) | ![Sales users](screenshots/02-users-and-groups/sales-ou-users.png) |
 
---
 
## 3. Shared folders and least privilege
 
Each department has a share on the server. Access is controlled by NTFS permissions: inheritance is removed, `SYSTEM` and `Administrators` get Full control, and only that department's group gets Modify. The share itself is open to authenticated users, and NTFS does the restricting. Created with [`Create-Shares.ps1`](scripts/Create-Shares.ps1).
 
![Share creation command](screenshots/03-shared-folders/create-shares-command.png)
![Get-SmbShare output](screenshots/03-shared-folders/get-smbshare.png)
![Sharing tabs](screenshots/03-shared-folders/shared-folder-sharing-tabs.png)
 
**NTFS permissions: each folder grants Modify to its own group only**
 
![Department folder permissions](screenshots/03-shared-folders/department-folder-permissions.png)
 
### Testing as a Sales user
 
I signed in to the client as a Sales user (`pshah`), who is a member of `GG_Sales`:
 
![whoami and group membership](screenshots/03-shared-folders/sales-user-groups.png)
 
| Sales share | HR share |
|---|---|
| ![Access allowed](screenshots/03-shared-folders/sales-access-allowed.png) | ![Access denied](screenshots/03-shared-folders/hr-access-denied.png) |
 
---
 
## 4. Group Policy
 
Two GPOs are linked to the Sales OU.
 
### Sales - Mapped Drive
 
Maps the Sales share to `S:` automatically at logon, using a Drive Maps preference.
 
| GPO setting | Result on the client |
|---|---|
| ![Drive map GPO](screenshots/04-group-policy/sales-drive-gpo.png) | ![S: drive mapped](screenshots/04-group-policy/sales-drive-mapped.png) |
 
### Sales - Block Control Panel
 
Enables *Prohibit access to Control Panel and PC settings* for the Sales OU.
 
| GPO setting | Result on the client |
|---|---|
| ![Control Panel GPO](screenshots/04-group-policy/sales-block-control-panel-gpo.png) | ![Control Panel blocked](screenshots/04-group-policy/sales-control-panel-blocked.png) |
 
---
 
## 5. Password and lockout policy
 
Configured in the Default Domain Policy under Computer Configuration → Policies → Windows Settings → Security Settings → Account Policies.
 
| Setting | Value |
|---|---|
| Minimum password length | 12 characters |
| Complexity requirements | Enabled |
| Password history | 24 passwords |
| Maximum / minimum password age | 42 days / 1 day |
| Account lockout threshold | 5 invalid attempts |
| Lockout duration / reset counter | 15 minutes / 15 minutes |
 
The built-in Administrator account is left at the default (*Allow Administrator account lockout: Not Defined*), so a password-guessing attack can't lock the domain's admin out. Standard users are locked out after 5 failed attempts.
 
![Password policy in Group Policy](screenshots/05-password-lockout/password-policy-gpo.png)
![Lockout policy in Group Policy](screenshots/05-password-lockout/lockout-policy-gpo.png)
![Policy in effect on the domain](screenshots/05-password-lockout/password-lockout-policy.png)
 
### Lockout test and unlock
 
I locked out a Sales user by entering the wrong password repeatedly, then unlocked the account from Active Directory Users and Computers.
 
| Locked out | Unlocked by admin | Signed in again |
|---|---|---|
| ![Locked out](screenshots/05-password-lockout/account-locked.png) | ![Unlock account](screenshots/05-password-lockout/account-unlock.png) | ![Signed in](screenshots/05-password-lockout/account-unlocked-signin.png) |
 
---
 
## 6. Help desk tasks
 
I wrote each task up like a short ticket, with proof that it worked.
 
### Ticket 1: Password reset
 
**Issue:** A Sales user (`amorgan`) needs her password reset.
**Action:** Reset the password in Active Directory Users and Computers and required a change at next logon.
**Result:** The user was forced to change the password at sign-in, and the domain policy rejected a non-compliant password before accepting a valid one.
 
For this test I relaxed the password policy to 5 characters with complexity off, then put it back to 12 characters with complexity on (see [Problems and fixes](#problems-and-fixes)).
 
![Reset dialog](screenshots/06-help-desk/password-reset-dialog.png)
![Forced change prompt](screenshots/06-help-desk/password-change-prompt.png)
![Policy rejection](screenshots/06-help-desk/password-policy-enforced.png)
![Password changed](screenshots/06-help-desk/password-change-success.png)
![Signed in as the user](screenshots/06-help-desk/password-reset-signin.png)
 
### Ticket 2: Department transfer (Sales to IT)
 
**Issue:** Employee Lucas Bennett transferred from Sales to IT.
**Action:** Moved the account to the IT OU, swapped `GG_Sales` for `GG_IT`, and updated the department field.
**Result:** He lost the Sales drive and Sales share access and gained IT share access. Control Panel works for him because the block applies only to the Sales OU.
 
```powershell
Move-ADObject -Identity (Get-ADUser lbennett).DistinguishedName -TargetPath "OU=IT,OU=EliTech Employees,DC=Elidsi,DC=local"
Remove-ADGroupMember -Identity GG_Sales -Members lbennett -Confirm:$false
Add-ADGroupMember -Identity GG_IT -Members lbennett
Set-ADUser lbennett -Department "Information Technology"
```
 
**Before**
 
| In the Sales OU | Member of `GG_Sales` |
|---|---|
| ![Before: Sales OU](screenshots/06-help-desk/department-move-before.png) | ![Before: group membership](screenshots/06-help-desk/department-move-before-groups.png) |
 
**The move**
 
![Move commands](screenshots/06-help-desk/department-move-commands.png)
 
**After**
 
| In the IT OU | Added to `GG_IT` | Removed from `GG_Sales` |
|---|---|---|
| ![After: IT OU](screenshots/06-help-desk/department-move-after.png) | ![GG_IT members](screenshots/06-help-desk/department-move-after-gg-it-members.png) | ![GG_Sales members](screenshots/06-help-desk/department-move-after-gg-sales-members.png) |
 
**Verified from the client as `lbennett`**
 
![whoami](screenshots/06-help-desk/department-move-lbennett-whoami.png)
 
| No `S:` drive | IT share opens |
|---|---|
| ![No Sales drive](screenshots/06-help-desk/department-move-no-sales-drive.png) | ![IT access](screenshots/06-help-desk/department-move-it-access.png) |
 
| Sales share denied | Control Panel allowed |
|---|---|
| ![Sales denied](screenshots/06-help-desk/department-move-sales-denied.png) | ![Control Panel allowed](screenshots/06-help-desk/department-move-control-panel-allowed.png) |
 
### Ticket 3: Disable a departing employee
 
**Issue:** Employee Noah Sullivan has left the company.
**Action:** Disabled the account in Active Directory Users and Computers.
**Result:** The account shows as disabled, and sign-in is blocked with a clear message.
 
![Disable confirmation](screenshots/06-help-desk/disable-account-dialog.png)
![Disabled account icon](screenshots/06-help-desk/disable-account-icon.png)
![Sign-in blocked](screenshots/06-help-desk/disabled-account-signin.png)
 
---
 
## Problems and fixes
 
| Problem | Diagnosis | Fix |
|---|---|---|
| New users didn't appear in Active Directory Users and Computers after the script ran without errors | The console hadn't refreshed its view | Pressed **F5**, and all users appeared |
| Client couldn't resolve the domain, and `nslookup` timed out | The two VMs weren't on a shared network, and the client wasn't using the domain controller for DNS | Configured the VirtualBox network settings so both VMs share a network, and set the client's preferred DNS server to the domain controller. `nslookup elidsi.local` then returned the server's IP |
| Control Panel was still accessible to a Sales user | `gpresult /r /scope:user` showed only the mapped drive GPO applied. `(Get-GPO -Name "Sales - Block Control Panel").User.DSVersion` returned `0`, meaning the setting had never saved | Re-enabled the setting, confirmed the version was `1`, then ran `gpupdate /force` and signed in again |
| A new password was rejected during the password reset test | Windows reported that the password didn't meet length, complexity or history requirements | Chose a compliant new password. For testing, the policy was relaxed to 5 characters with complexity off, then restored to 12 characters with complexity on and verified with `Get-ADDefaultDomainPasswordPolicy` |
| Group Policy Management reported "Link information ... is out of date" | The console's view was stale | Refreshed the console, then confirmed the GPO link was present |
 
---
 
## What I learned

Most of this lab turned out to be permissions design rather than clicking through wizards. Giving `GG_Sales` Modify on one folder and nothing on the others takes two minutes. Deciding what each group should be able to reach in the first place is the actual work.

Group Policy taught me to verify instead of assume. The Control Panel block looked configured and wasn't, and the only reason I found out was `(Get-GPO -Name "Sales - Block Control Panel").User.DSVersion` coming back as `0`. Now I check that a setting actually saved before I go hunting for other reasons it isn't applying.

Writing [`Create-Users.ps1`](scripts/Create-Users.ps1) is where provisioning stopped being data entry. Twenty-two accounts by hand would have taken an afternoon and I'd have mistyped an OU path somewhere along the way. That's what led into the [JML automation project](https://github.com/AokiHasRoot/ad-jml-automation).

Concretely, I can now build an OU and group structure, provision users in bulk with PowerShell, apply NTFS permissions for least privilege, link GPOs and confirm they applied with `gpresult`, configure password and lockout policy, and take a help desk ticket from report through to proof.
 
## Scripts
 
| Script | Purpose |
|---|---|
| [`Create-Users.ps1`](scripts/Create-Users.ps1) | Creates 22 users across IT, HR and Sales, then creates the department groups and adds members |
| [`Create-Shares.ps1`](scripts/Create-Shares.ps1) | Creates the department folders, applies least-privilege NTFS permissions and shares them |
 
All names in this lab are fictional, and the scripts prompt for passwords instead of storing them.
 
## Next steps
 
- Automate joiner, mover and leaver (JML) account changes with PowerShell
- Add stricter access controls and auditing for privileged accounts
## See also

- [Splunk Detection Lab: RDP Brute Force](https://github.com/AokiHasRoot/Brute-Force-Detection-Lab-Kali-Windows-10-and-Splunk): simulated an RDP brute force attack against a domain-joined Windows 10 host and detected it in Splunk using Windows Security Event IDs 4624/4625.
- [ad-jml-automation](https://github.com/AokiHasRoot/ad-jml-automation) — PowerShell automation of the Joiner/Mover/Leaver lifecycle in this domain
