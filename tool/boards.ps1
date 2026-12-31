Add-Type -AssemblyName System.Drawing
function Export-PreviewBoard([string]$name,[string[]]$files,[int]$w=390,[int]$h=820) {
 $canvas=[System.Drawing.Bitmap]::new(($w+32)*$files.Length+32,$h+64)
 $g=[System.Drawing.Graphics]::FromImage($canvas)
 $g.SmoothingMode='AntiAlias'
 $g.Clear([System.Drawing.ColorTranslator]::FromHtml('#e0e7e4'))
 $g.InterpolationMode='HighQualityBicubic'
 $x=32
 foreach ($file in $files){
  $im=[System.Drawing.Image]::FromFile((Resolve-Path $file))
  $r=if($file -match 'play-icon'){132}else{54}
  $mask=[System.Drawing.Drawing2D.GraphicsPath]::new()
  $mask.AddArc($x,32,$r,$r,180,90)
  $mask.AddArc(($x+$w-$r),32,$r,$r,270,90)
  $mask.AddArc(($x+$w-$r),(32+$h-$r),$r,$r,0,90)
  $mask.AddArc($x,(32+$h-$r),$r,$r,90,90)
  $mask.CloseFigure()
  $g.SetClip($mask)
  if($file -match 'haebom'){$g.Clear([System.Drawing.ColorTranslator]::FromHtml('#f7f9f8'));$g.DrawImage($im,($x+10),42,($w-20),($h-20))}else{$g.DrawImage($im,$x,32,$w,$h)}
  $g.ResetClip()
  $im.Dispose()
  $mask.Dispose()
  $x+=$w+32
 }
 $canvas.Save("$pwd/design/v3/$name.png",[System.Drawing.Imaging.ImageFormat]::Png)
 $g.Dispose();$canvas.Dispose()
}
Export-PreviewBoard 'identity' @('design/v3/play-icon.png','assets/haebom.png') 314 314
Export-PreviewBoard 'home' @('design/v3/01-intro.png','design/v3/02-home.png')
Export-PreviewBoard 'game' @('design/v3/03-mission.png','design/v3/04-forest.png') 
Export-PreviewBoard 'journal' @('design/v3/05-review.png','design/v3/06-history.png')
