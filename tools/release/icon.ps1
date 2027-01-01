# Draws the program's icon, our own: a dark tile with BON and a blue bar.
param([string]$to)
Add-Type -AssemblyName System.Drawing
$shots = foreach ($n in 256, 48, 32, 16) {
	$map = New-Object Drawing.Bitmap $n, $n
	$g = [Drawing.Graphics]::FromImage($map); $g.SmoothingMode = 'AntiAlias'; $g.TextRenderingHint = 'AntiAlias'
	$g.Clear([Drawing.Color]::FromArgb(17, 26, 44))
	$g.FillRectangle((New-Object Drawing.SolidBrush ([Drawing.Color]::FromArgb(52, 132, 219))), 0, [int]($n * 0.78), $n, $n)
	$form = New-Object Drawing.StringFormat; $form.Alignment = 'Center'; $form.LineAlignment = 'Center'; $form.FormatFlags = 'NoWrap'
	$words = 'BON'; $high = 0.38
	if ($n -lt 40) { $words = 'B'; $high = 0.66 }
	$font = New-Object Drawing.Font 'Arial Black', ($n * $high), ([Drawing.FontStyle]::Regular), ([Drawing.GraphicsUnit]::Pixel)
	$box = New-Object Drawing.RectangleF ($n * -0.2), 0, ($n * 1.4), ($n * 0.8)
	$g.DrawString($words, $font, [Drawing.Brushes]::White, $box, $form)
	$s = New-Object IO.MemoryStream; $map.Save($s, [Drawing.Imaging.ImageFormat]::Png)
	[pscustomobject]@{ n = $n; bytes = $s.ToArray() }
}
$w = New-Object IO.BinaryWriter ([IO.File]::Create($to))
$w.Write([uint16]0); $w.Write([uint16]1); $w.Write([uint16]$shots.Count); $at = 6 + 16 * $shots.Count
foreach ($one in $shots) {
	$w.Write([byte]($one.n % 256)); $w.Write([byte]($one.n % 256)); $w.Write([uint16]0); $w.Write([uint16]1); $w.Write([uint16]32)
	$w.Write([uint32]$one.bytes.Length); $w.Write([uint32]$at); $at += $one.bytes.Length
}
foreach ($one in $shots) { $w.Write([byte[]]$one.bytes) }
$w.Close()
