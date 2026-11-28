$port = 8080
$address = "127.0.0.1"
$root = $PSScriptRoot
$prefix = "http://${address}:${port}/"
$listener = [System.Net.HttpListener]::new()
$listener.Prefixes.Add($prefix)

try {
    $listener.Start()
    Write-Host "IRV website is running at http://${address}:${port}/"
    Write-Host "Press Ctrl+C to stop the server."

    while ($listener.IsListening) {
        $context = $listener.GetContext()
        $relativePath = [Uri]::UnescapeDataString($context.Request.Url.AbsolutePath.TrimStart("/"))
        if ([string]::IsNullOrWhiteSpace($relativePath)) {
            $relativePath = "index.html"
        }

        $filePath = [System.IO.Path]::GetFullPath((Join-Path $root $relativePath))
        if (-not $filePath.StartsWith($root, [StringComparison]::OrdinalIgnoreCase)) {
            $context.Response.StatusCode = 403
            $context.Response.Close()
            continue
        }

        if (Test-Path -LiteralPath $filePath -PathType Leaf) {
            $extension = [System.IO.Path]::GetExtension($filePath).ToLowerInvariant()
            $mimeTypes = @{
                ".html" = "text/html; charset=utf-8"
                ".css" = "text/css; charset=utf-8"
                ".js" = "application/javascript; charset=utf-8"
                ".jpg" = "image/jpeg"
                ".jpeg" = "image/jpeg"
                ".png" = "image/png"
                ".svg" = "image/svg+xml"
                ".mp4" = "video/mp4"
                ".mp3" = "audio/mpeg"
                ".wav" = "audio/wav"
                ".otf" = "font/otf"
            }
            $context.Response.ContentType = $mimeTypes[$extension]
            if (-not $context.Response.ContentType) {
                $context.Response.ContentType = "application/octet-stream"
            }

            $bytes = [System.IO.File]::ReadAllBytes($filePath)
            $context.Response.StatusCode = 200
            $context.Response.ContentLength64 = $bytes.Length
            $context.Response.OutputStream.Write($bytes, 0, $bytes.Length)
        }
        else {
            $context.Response.StatusCode = 404
        }

        $context.Response.Close()
    }
}
finally {
    if ($listener.IsListening) {
        $listener.Stop()
    }
    $listener.Close()
}
