$ErrorActionPreference = 'Stop'

$resourcePath = Join-Path $PSScriptRoot 'resources.html'
$startMarker = '<!-- GENERATED BIBLIOGRAPHY:START -->'
$endMarker = '<!-- GENERATED BIBLIOGRAPHY:END -->'
$resourceHtml = [System.IO.File]::ReadAllText($resourcePath)
$startIndex = $resourceHtml.IndexOf($startMarker, [System.StringComparison]::Ordinal)
$endIndex = $resourceHtml.IndexOf($endMarker, [System.StringComparison]::Ordinal)

if ($startIndex -lt 0 -or $endIndex -lt ($startIndex + $startMarker.Length)) {
  throw 'Bibliography markers are missing or out of order in resources.html.'
}
if ($resourceHtml.IndexOf($startMarker, $startIndex + $startMarker.Length, [System.StringComparison]::Ordinal) -ge 0 -or
    $resourceHtml.IndexOf($endMarker, $endIndex + $endMarker.Length, [System.StringComparison]::Ordinal) -ge 0) {
  throw 'Expected exactly one pair of bibliography markers in resources.html.'
}

[System.Net.ServicePointManager]::SecurityProtocol = [System.Net.ServicePointManager]::SecurityProtocol -bor [System.Net.SecurityProtocolType]::Tls12

$baseUrl = 'https://api.zotero.org/groups/6789162'
$collections = Invoke-RestMethod -Uri "$baseUrl/collections/top"
if ($collections.Count -eq 0) {
  throw 'Zotero returned no collections.'
}

$order = @{
  biography = 0
  interviews = 1
  reviews = 2
  analysis = 3
}
$rankedCollections = foreach ($collection in $collections) {
  $name = [string]$collection.data.name
  if ($name.Trim().ToLowerInvariant() -eq 'discography') {
    continue
  }

  $rank = $order[$name.Trim().ToLowerInvariant()]
  if ($null -eq $rank) {
    $rank = $order.Count
  }
  [pscustomobject]@{
    Name = $name
    Key = [string]$collection.key
    Rank = $rank
  }
}
$rankedCollections = @($rankedCollections | Sort-Object Rank, Name)

$sideLinks = @()
$jumpLinks = @()
$sections = @()
$usedIds = New-Object 'System.Collections.Generic.HashSet[string]'

foreach ($collection in $rankedCollections) {
  $key = [System.Uri]::EscapeDataString($collection.Key)
  $uri = "$baseUrl/collections/$key/items/top?format=bib&style=apa"
  $response = Invoke-WebRequest -UseBasicParsing -Uri $uri
  if ($response.StatusCode -ne 200) {
    throw "Zotero bibliography request for '$($collection.Name)' failed with HTTP $($response.StatusCode)."
  }

  $bibliography = [string]$response.Content -replace '^\s*<\?xml[^?]*\?>\s*', ''
  if (-not $bibliography.Contains('class="csl-entry"')) {
    continue
  }

  $id = $collection.Name.Trim().ToLowerInvariant() -replace '[^a-z0-9]+', '-'
  if (-not $usedIds.Add($id)) {
    throw "Collection names produce a duplicate section id: '$id'."
  }

  $escapedName = [System.Net.WebUtility]::HtmlEncode($collection.Name)
  $sideLinks += "  <a href=`"#$id`">$escapedName</a>"
  $jumpLinks += "<a href=`"#$id`">$escapedName</a>"
  $sections += "<section id=`"$id`"><h2>$escapedName</h2>$bibliography</section>"
}

if ($sections.Count -gt 0) {
  $generated = @(
    '<nav class="sidenav" id="side" aria-label="Sections">'
    '  <strong>On this page</strong>'
    $sideLinks
    '</nav>'
    '<div id="bib">'
    "  <p class=`"jump`">$($jumpLinks -join ' &middot; ')</p>"
    $sections
    '</div>'
  ) -join [Environment]::NewLine
} else {
  $generated = @(
    '<nav class="sidenav" id="side" aria-label="Sections"></nav>'
    '<div id="bib"><p>No sources have been added to collections yet.</p></div>'
  ) -join [Environment]::NewLine
}

$replacement = $startMarker + [Environment]::NewLine + '    ' + ($generated -replace "`r?`n", "`r`n    ") + [Environment]::NewLine + '    ' + $endMarker
$updatedHtml = $resourceHtml.Substring(0, $startIndex) + $replacement + $resourceHtml.Substring($endIndex + $endMarker.Length)
$encoding = New-Object System.Text.UTF8Encoding -ArgumentList $false
[System.IO.File]::WriteAllText($resourcePath, $updatedHtml, $encoding)

Write-Output "Updated resources.html with $($sections.Count) bibliography collection(s)."
