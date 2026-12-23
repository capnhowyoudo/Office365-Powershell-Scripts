<#
.SYNOPSIS
Saves a copy of messages sent from a shared mailbox in the shared mailbox's Sent Items folder.

.DESCRIPTION
Turns on MessageCopyForSentAsEnabled and MessageCopyForSendOnBehalfEnabled for the
specified shared mailbox in Exchange Online. When a delegate sends mail using
"Send As" or "Send on Behalf", a copy of the message is saved in the shared
mailbox's Sent Items folder. Without this, the copy is saved only in the
sender's own Sent Items folder.

.NOTES
- Requires a connection to Exchange Online PowerShell (Connect-ExchangeOnline)
  and an Exchange admin role that allows Set-Mailbox.
- The setting applies to the whole shared mailbox, not to a single delegate.
- It works with all Outlook clients, including Outlook for Mac, and replaces
  the Windows-only DelegateSentItemsStyle registry value.
- Changes can take up to about 60 minutes to take effect.
- Replace sharedmailbox@yourdomain.com with the real address.
- To undo it, run the same command with $false for both parameters.
#>

Set-Mailbox -Identity "sharedmailbox@yourdomain.com" `
    -MessageCopyForSentAsEnabled $true `
    -MessageCopyForSendOnBehalfEnabled $true
