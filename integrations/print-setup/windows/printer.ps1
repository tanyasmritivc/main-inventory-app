$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName ReachFramework
function Notice($message) {
    [void][System.Windows.Forms.MessageBox]::Show($message, 'FindEZ Print Setup')
}
function Mm($units) { [Math]::Round([double]$units * 25.4 / 96, 2) }
function MediaKey($size) { "$($size.PageMediaSizeName)/$(Mm $size.Width)/$(Mm $size.Height)" }

try {
    $server = New-Object System.Printing.LocalPrintServer
    $types = [System.Printing.EnumeratedPrintQueueTypes[]]@('Local','Connections')
    $queues = @($server.GetPrintQueues($types) | Sort-Object FullName)
    if (!$queues.Count) { Notice 'Add a printer in Windows Settings, then try again.'; return }
    $form = New-Object System.Windows.Forms.Form
    $form.Text = 'Choose a printer for FindEZ'
    $form.ClientSize = New-Object Drawing.Size(440,132)
    $form.StartPosition = 'CenterScreen'
    $form.FormBorderStyle = 'FixedDialog'
    $form.MaximizeBox = $false
    $label = New-Object System.Windows.Forms.Label
    $label.Text = 'Share paper sizes and printable margins with the label editor.'
    $label.SetBounds(12,12,415,22)
    $picker = New-Object System.Windows.Forms.ComboBox
    $picker.DropDownStyle = 'DropDownList'
    $picker.SetBounds(12,40,415,28)
    foreach ($q in $queues) { [void]$picker.Items.Add($q.FullName) }
    $picker.SelectedIndex = 0
    $button = New-Object System.Windows.Forms.Button
    $button.Text = 'Use printer'
    $button.SetBounds(300,85,125,32)
    $button.DialogResult = 'OK'
    $form.Controls.AddRange(@($label,$picker,$button))
    $form.AcceptButton = $button
    if ($form.ShowDialog() -ne 'OK') {return}

    $q = $queues[$picker.SelectedIndex]
    $defaults = $q.UserPrintTicket
    if (!$defaults) { $defaults = $q.DefaultPrintTicket }
    $preferred = MediaKey $defaults.PageMediaSize
    # PrintCapabilities describes supported stock. A queue default does not establish what is loaded.
    $sizes = @()
    foreach ($s in $q.GetPrintCapabilities().PageMediaSizeCapability) {
        if ($s.Width -le 0 -or $s.Height -le 0) {continue}
        $id = MediaKey $s
        $name = [string]$s.PageMediaSizeName
        if (!$name -or $name -eq 'Unknown') {$name = "$(Mm $s.Width) × $(Mm $s.Height) mm"}
        $size = @{id=$id; name=$name; width=(Mm $s.Width); height=(Mm $s.Height); preferred=($id -eq $preferred); ready=$false}
        try {
            $ticket = $defaults.Clone()
            $ticket.PageMediaSize = $s
            $c = $q.GetPrintCapabilities($ticket)
            $a = $c.PageImageableArea
            if ($a -and [Math]::Abs($c.OrientedPageMediaWidth-$s.Width) -lt 1 -and [Math]::Abs($c.OrientedPageMediaHeight-$s.Height) -lt 1) {
                $size.margins = @((Mm $a.OriginHeight),(Mm ($s.Width-$a.OriginWidth-$a.ExtentWidth)),(Mm ($s.Height-$a.OriginHeight-$a.ExtentHeight)),(Mm $a.OriginWidth))
            }
        } catch { }
        $sizes += $size
    }
    if (!$sizes.Count) {Notice 'The driver did not report paper sizes. Check the printer in Windows Settings.'; return}
    $profile = @{version=1;id="win/$($q.FullName)";name=$q.FullName;sizes=$sizes} | ConvertTo-Json -Compress -Depth 5
    $payload = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($profile))
    [Windows.Forms.Clipboard]::SetText("FindEZPrinter1.$payload")
    Notice 'Printer settings copied. In FindEZ, choose Paste printer settings.'
} catch {Notice 'Could not read the printer settings. Check the print driver and try again.'}
