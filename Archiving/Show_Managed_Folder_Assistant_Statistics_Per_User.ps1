<#
.SYNOPSIS
Shows the Managed Folder Assistant (ELC) diagnostic properties for a mailbox.

.DESCRIPTION
Connects to Exchange Online, then calls Export-MailboxDiagnosticLogs with
-ExtendedProperties to get the mailbox's diagnostic log. The log is returned as XML
in the MailboxLog property. The script casts it to [xml], reads the properties in
MailboxTable, and keeps only those whose names begin with "ELC". These hold
Messaging Records Management data, such as when the Managed Folder Assistant last
ran on the mailbox and how many items it processed. The result is shown as a
Name/Value table.

.NOTES
- Requires the ExchangeOnlineManagement module (Install-Module ExchangeOnlineManagement).
- The signed-in account needs permission to run Export-MailboxDiagnosticLogs.
- $mb must be set first, to a mailbox identity (alias, UPN or mailbox object).
- The exact ELC* properties returned vary by mailbox.
- The command is read-only. It makes no changes to the mailbox.
#>

# Connect to Exchange Online (prompts for sign-in, including MFA)
Import-Module ExchangeOnlineManagement
Connect-ExchangeOnline -ShowBanner:$false

$mb = Read-Host "Enter the mailbox (alias or UPN)"

$logProps = Export-MailboxDiagnosticLogs $mb -ExtendedProperties
$xml = [xml]($logProps.MailboxLog)
$xml.Properties.MailboxTable.Property | Where-Object { $_.Name -like 'ELC*' } | Format-Table Name, Value -AutoSize

# Close the session when finished
Disconnect-ExchangeOnline -Confirm:$false
