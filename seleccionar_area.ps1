Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

# --- Configuración de DPI para que las coordenadas sean exactas ---
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class DpiHelper {
    [DllImport("user32.dll")]
    public static extern bool SetProcessDpiAwarenessContext(IntPtr dpiContext);
}
"@
[DpiHelper]::SetProcessDpiAwarenessContext(-4) # Per-monitor DPI aware v2

# --- Cargar la imagen ---
$imagePath = Join-Path $PSScriptRoot "bochi.jpg" # Asegúrate de que bochi.jpg esté en la misma carpeta
if (-not (Test-Path $imagePath))
{
  Write-Host "No se encontró bochi.jpg en la carpeta actual." -ForegroundColor Red
  return
}
$img = [System.Drawing.Image]::FromFile($imagePath)

# --- Crear el formulario y el PictureBox ---
$form = New-Object System.Windows.Forms.Form
$form.Text = "Selecciona el área del personaje"
$form.ClientSize = New-Object System.Drawing.Size($img.Width, $img.Height)
$form.StartPosition = "CenterScreen"

$pictureBox = New-Object System.Windows.Forms.PictureBox
$pictureBox.Dock = "Fill"
$pictureBox.SizeMode = [System.Windows.Forms.PictureBoxSizeMode]::StretchImage
$pictureBox.Image = $img
$form.Controls.Add($pictureBox)

# --- Variables de estado para el dibujo ---
$script:isDrawing = $false
$script:startPoint = New-Object System.Drawing.Point
$script:currentRect = New-Object System.Drawing.Rectangle

# --- Evento: MouseDown (inicio de la selección) ---
$pictureBox.Add_MouseDown({
    param($sender, $e)
    if ($e.Button -eq [System.Windows.Forms.MouseButtons]::Left)
    {
      $script:isDrawing = $true
      $script:startPoint = $e.Location
    }
  })

# --- Evento: MouseMove (mientras se arrastra) ---
$pictureBox.Add_MouseMove({
    param($sender, $e)
    if ($script:isDrawing)
    {
      # Calcular el rectángulo normalizado (siempre con ancho y alto positivos)
      $x = [Math]::Min($script:startPoint.X, $e.X)
      $y = [Math]::Min($script:startPoint.Y, $e.Y)
      $w = [Math]::Abs($script:startPoint.X - $e.X)
      $h = [Math]::Abs($script:startPoint.Y - $e.Y)
      $script:currentRect = New-Object System.Drawing.Rectangle($x, $y, $w, $h)
        
      # Forzar redibujado para mostrar el rectángulo
      $pictureBox.Invalidate()
    }
  })

# --- Evento: Paint (dibuja el rectángulo de selección) ---
$pictureBox.Add_Paint({
    param($sender, $e)
    if ($script:isDrawing -and $script:currentRect.Width -gt 0 -and $script:currentRect.Height -gt 0)
    {
      $pen = New-Object System.Drawing.Pen([System.Drawing.Color]::Red, 3)
      $e.Graphics.DrawRectangle($pen, $script:currentRect)
      $pen.Dispose()
    }
  })

# --- Evento: MouseUp (fin de la selección) ---
$pictureBox.Add_MouseUp({
    param($sender, $e)
    if ($e.Button -eq [System.Windows.Forms.MouseButtons]::Left)
    {
      $script:isDrawing = $false
        
      # Calcular el rectángulo final
      $x = [Math]::Min($script:startPoint.X, $e.X)
      $y = [Math]::Min($script:startPoint.Y, $e.Y)
      $w = [Math]::Abs($script:startPoint.X - $e.X)
      $h = [Math]::Abs($script:startPoint.Y - $e.Y)
        
      if ($w -gt 0 -and $h -gt 0)
      {
        # Mostrar las coordenadas en la consola
        Write-Host "`n--- Coordenadas de la selección ---" -ForegroundColor Cyan
        Write-Host "X: $x" -ForegroundColor Green
        Write-Host "Y: $y" -ForegroundColor Green
        Write-Host "Ancho: $w" -ForegroundColor Green
        Write-Host "Alto: $h" -ForegroundColor Green
            
        # Generar el comando de ImageMagick listo para usar
        $cropCommand = "magick bochi.jpg -crop ${w}x${h}+${x}+${y} +repage seleccion.webp"
        Write-Host "`n--- Comando para recortar ---" -ForegroundColor Cyan
        Write-Host $cropCommand -ForegroundColor Yellow
        Write-Host "`nCopia el comando de arriba y pégalo en la terminal para generar 'seleccion.webp' con solo el personaje." -ForegroundColor Gray
      }
    }
  })

# --- Mostrar el formulario ---
[void]$form.ShowDialog()
$img.Dispose()
