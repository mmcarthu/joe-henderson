$ErrorActionPreference = 'Stop'

$resourcePath = Join-Path $PSScriptRoot 'resources.html'
$startMarker = '<!-- GENERATED BIBLIOGRAPHY:START -->'
$endMarker = '<!-- GENERATED BIBLIOGRAPHY:END -->'
$resourceHtml = [System.IO.File]::ReadAllText($resourcePath)
$startIndex = $resourceHtml.IndexOf($startMarker, [System.StringComparison]::Ordinal)
$endIndex = $resourceHtml.IndexOf($endMarker, [System.StringComparison]::Ordinal)

function Add-SafeBibliographyText {
  param(
    [string]$Text,
    [System.Text.StringBuilder]$Output
  )

  $urlMatches = [System.Text.RegularExpressions.Regex]::Matches(
    $Text,
    'https?://[^\s<>"\x27]+',
    [System.Text.RegularExpressions.RegexOptions]::IgnoreCase
  )
  $position = 0
  foreach ($urlMatch in $urlMatches) {
    $urlText = $urlMatch.Value
    $linkLength = $urlText.Length
    while ($linkLength -gt 0) {
      $lastCharacter = $urlText[$linkLength - 1]
      if ($lastCharacter -in @('.', ',', ';', ':', '!')) {
        $linkLength--
        continue
      }
      if ($lastCharacter -eq ')' -and
          [System.Text.RegularExpressions.Regex]::Matches($urlText.Substring(0, $linkLength), '\(').Count -lt
          [System.Text.RegularExpressions.Regex]::Matches($urlText.Substring(0, $linkLength), '\)').Count) {
        $linkLength--
        continue
      }
      break
    }

    [void]$Output.Append([System.Net.WebUtility]::HtmlEncode($Text.Substring($position, $urlMatch.Index - $position)))
    if ($linkLength -gt 0) {
      $linkText = $urlText.Substring(0, $linkLength)
      $linkUri = $null
      if ([System.Uri]::TryCreate($linkText, [System.UriKind]::Absolute, [ref]$linkUri) -and
          $linkUri.Scheme -in @('http', 'https') -and
          -not [string]::IsNullOrEmpty($linkUri.Host)) {
        [void]$Output.Append('<a href="')
        [void]$Output.Append([System.Net.WebUtility]::HtmlEncode($linkUri.AbsoluteUri))
        [void]$Output.Append('" target="_blank" rel="noopener noreferrer">')
        [void]$Output.Append([System.Net.WebUtility]::HtmlEncode($linkText))
        [void]$Output.Append('</a>')
        $position = $urlMatch.Index + $linkLength
      } else {
        [void]$Output.Append([System.Net.WebUtility]::HtmlEncode($urlText))
        $position = $urlMatch.Index + $urlText.Length
      }
    } else {
      [void]$Output.Append([System.Net.WebUtility]::HtmlEncode($urlText))
      $position = $urlMatch.Index + $urlText.Length
    }
  }
  [void]$Output.Append([System.Net.WebUtility]::HtmlEncode($Text.Substring($position)))
}

function Add-SafeBibliographyNode {
  param(
    [System.Xml.XmlNode]$Node,
    [System.Text.StringBuilder]$Output,
    [bool]$InsideLink = $false
  )

  if ($Node.NodeType -eq [System.Xml.XmlNodeType]::Comment) {
    return
  }
  if ($Node.NodeType -eq [System.Xml.XmlNodeType]::Text -or
      $Node.NodeType -eq [System.Xml.XmlNodeType]::CDATA -or
      $Node.NodeType -eq [System.Xml.XmlNodeType]::Whitespace -or
      $Node.NodeType -eq [System.Xml.XmlNodeType]::SignificantWhitespace) {
    if ($InsideLink) {
      [void]$Output.Append([System.Net.WebUtility]::HtmlEncode($Node.Value))
    } else {
      Add-SafeBibliographyText -Text $Node.Value -Output $Output
    }
    return
  }
  if ($Node.NodeType -ne [System.Xml.XmlNodeType]::Element -or $Node.NamespaceURI -ne '') {
    throw "Unsupported node in Zotero bibliography: $($Node.Name)."
  }

  $tag = $Node.LocalName.ToLowerInvariant()
  $allowedTags = @('div', 'i', 'b', 'em', 'strong', 'sup', 'sub', 'span', 'a', 'br')
  if ($tag -notin $allowedTags) {
    throw "Unsupported element in Zotero bibliography: <$tag>."
  }

  if ($tag -eq 'div') {
    $class = $Node.GetAttribute('class')
    $allowedClasses = @('csl-bib-body', 'csl-entry', 'csl-left-margin', 'csl-right-inline')
    if ($class -notin $allowedClasses) {
      throw "Unsupported div class in Zotero bibliography: '$class'."
    }
    [void]$Output.Append('<div class="')
    [void]$Output.Append([System.Net.WebUtility]::HtmlEncode($class))
    [void]$Output.Append('"')
    if ($class -eq 'csl-bib-body' -and
        $Node.GetAttribute('style') -match '^\s*line-height\s*:\s*2\s*;\s*padding-left\s*:\s*1em\s*;\s*text-indent\s*:\s*-1em\s*;?\s*$') {
      [void]$Output.Append(' style="line-height: 2; padding-left: 1em; text-indent: -1em;"')
    }
    [void]$Output.Append('>')
  } elseif ($tag -eq 'a') {
    $href = $Node.GetAttribute('href')
    $linkUri = $null
    if ([System.Uri]::TryCreate($href, [System.UriKind]::Absolute, [ref]$linkUri) -and
        $linkUri.Scheme -in @('http', 'https')) {
      [void]$Output.Append('<a href="')
      [void]$Output.Append([System.Net.WebUtility]::HtmlEncode($linkUri.AbsoluteUri))
      [void]$Output.Append('" target="_blank" rel="noopener noreferrer">')
    } else {
      [void]$Output.Append('<a>')
    }
  } else {
    [void]$Output.Append("<$tag>")
  }

  $childInsideLink = $InsideLink -or ($tag -eq 'a')
  foreach ($child in $Node.ChildNodes) {
    Add-SafeBibliographyNode -Node $child -Output $Output -InsideLink $childInsideLink
  }

  if ($tag -ne 'br') {
    [void]$Output.Append("</$tag>")
  }
}

function ConvertTo-SafeBibliographyMarkup {
  param([string]$Html)

  $fragment = $Html -replace '^\s*<\?xml[^?]*\?>\s*', ''
  $settings = New-Object System.Xml.XmlReaderSettings
  $settings.DtdProcessing = [System.Xml.DtdProcessing]::Prohibit
  $settings.XmlResolver = $null
  $document = New-Object System.Xml.XmlDocument
  $document.XmlResolver = $null
  $document.PreserveWhitespace = $true
  $reader = [System.Xml.XmlReader]::Create(
    [System.IO.StringReader]::new("<root>$fragment</root>"),
    $settings
  )
  try {
    $document.Load($reader)
  } finally {
    $reader.Dispose()
  }

  $output = New-Object System.Text.StringBuilder
  foreach ($node in $document.DocumentElement.ChildNodes) {
    Add-SafeBibliographyNode -Node $node -Output $output
  }
  return $output.ToString()
}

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
$displayNames = @{
  'sheet music/transcription' = 'Sheet Music'
}
$rankedCollections = foreach ($collection in $collections) {
  $name = [string]$collection.data.name
  if ($name.Trim().ToLowerInvariant() -eq 'discography') {
    continue
  }

  $displayName = $displayNames[$name.Trim().ToLowerInvariant()]
  if ([string]::IsNullOrEmpty($displayName)) {
    $displayName = $name
  }

  $rank = $order[$name.Trim().ToLowerInvariant()]
  if ($null -eq $rank) {
    $rank = $order.Count
  }
  [pscustomobject]@{
    Name = $name
    DisplayName = $displayName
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

  $bibliography = [string]$response.Content
  if (-not $bibliography.Contains('csl-entry')) {
    continue
  }
  $bibliography = ConvertTo-SafeBibliographyMarkup -Html $bibliography
  if (-not $bibliography.Contains('class="csl-entry"')) {
    continue
  }

  $id = $collection.DisplayName.Trim().ToLowerInvariant() -replace '[^a-z0-9]+', '-'
  if (-not $usedIds.Add($id)) {
    throw "Collection names produce a duplicate section id: '$id'."
  }

  $escapedName = [System.Net.WebUtility]::HtmlEncode($collection.DisplayName)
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
$temporaryId = [guid]::NewGuid().ToString('N')
$tempPath = Join-Path $PSScriptRoot ('.resources.html.' + $temporaryId + '.tmp')
$backupPath = Join-Path $PSScriptRoot ('.resources.html.' + $temporaryId + '.bak')
$replaced = $false
try {
  [System.IO.File]::WriteAllText($tempPath, $updatedHtml, $encoding)
  [System.IO.File]::Replace($tempPath, $resourcePath, $backupPath)
  $replaced = $true
} finally {
  if (Test-Path -LiteralPath $tempPath) {
    Remove-Item -LiteralPath $tempPath
  }
  if ($replaced -and (Test-Path -LiteralPath $backupPath)) {
    Remove-Item -LiteralPath $backupPath
  }
}

Write-Output "Updated resources.html with $($sections.Count) bibliography collection(s)."
