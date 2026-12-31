# A separate STA message loop keeps the marquee moving through synchronous imports.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms
[Windows.Forms.Application]::EnableVisualStyles()
$owner = Get-Process -Id $env:PEEKPAL_OWNER
$form = New-Object Windows.Forms.Form
$form.FormBorderStyle = 'None'
$form.StartPosition = 'CenterScreen'
$form.ShowInTaskbar = $false
$form.TopMost = $true
$form.BackColor = [Drawing.Color]::FromArgb(15,33,54)
$form.ForeColor = [Drawing.Color]::White
$form.ClientSize = [Drawing.Size]::new(420,132)
$icon = New-Object Windows.Forms.PictureBox
$icon.Bounds = [Drawing.Rectangle]::new(18,25,76,76)
$icon.SizeMode = 'Zoom'
$icon.Image = [Drawing.Image]::FromFile($env:PEEKPAL_ICON)
$title = New-Object Windows.Forms.Label
$title.Bounds = [Drawing.Rectangle]::new(110,19,280,36)
$title.Font = [Drawing.Font]::new('Segoe UI',23,[Drawing.FontStyle]::Bold,[Drawing.GraphicsUnit]::Pixel)
$title.Text = 'PeekPal'
$status = New-Object Windows.Forms.Label
$status.Bounds = [Drawing.Rectangle]::new(110,57,304,26)
$status.Font = [Drawing.Font]::new('Segoe UI',15,[Drawing.GraphicsUnit]::Pixel)
$bar = New-Object Windows.Forms.ProgressBar
$bar.Bounds = [Drawing.Rectangle]::new(110,91,280,5)
$bar.Style = 'Marquee'
$form.Controls.AddRange(@($icon,$title,$status,$bar))
$timer = New-Object Windows.Forms.Timer
$timer.Interval = 80
$timer.Add_Tick({
  if ($owner.HasExited -or ![IO.File]::Exists($env:PEEKPAL_PROGRESS)) { $form.Close(); return }
  # Let the launcher update or remove the file even during a timer tick.
  try {
    $share = [IO.FileShare]::ReadWrite -bor [IO.FileShare]::Delete
    $stream = [IO.File]::Open($env:PEEKPAL_PROGRESS, 'Open', 'Read', $share)
    try {
      $reader = [IO.StreamReader]::new($stream)
      try { $line = $reader.ReadToEnd() } finally { $reader.Dispose() }
    } finally { $stream.Dispose() }
  } catch { return }
  if ($line -and $line -ne $status.Text) {
    $status.Text = $line
    $form.Refresh()
    [Console]::Error.WriteLine($line)
  }
})
if ([IO.File]::Exists($env:PEEKPAL_PROGRESS)) {
  $timer.Start()
  [Windows.Forms.Application]::Run($form)
}
$timer.Dispose()
$form.Dispose()
