# Create-Shares.ps1
# Creates a shared folder for each department and limits access to that
# department's security group (least privilege).
# Run on the domain controller as Administrator, after GG_IT, GG_HR and GG_Sales exist.

foreach ($d in "IT","HR","Sales") {
    New-Item -ItemType Directory -Path "C:\Shares\$d" -Force

    # Remove inherited permissions, then grant only what is needed:
    # SYSTEM and Administrators get Full control, the department group gets Modify
    icacls "C:\Shares\$d" /inheritance:r /grant "SYSTEM:(OI)(CI)F" "Administrators:(OI)(CI)F" "GG_${d}:(OI)(CI)M"

    # Share the folder on the network; NTFS permissions above do the restricting
    New-SmbShare -Name $d -Path "C:\Shares\$d" -FullAccess "Authenticated Users"
}

Get-SmbShare