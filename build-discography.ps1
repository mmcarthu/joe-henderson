$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

function ConvertTo-HtmlText {
    param([AllowEmptyString()][string]$Value)

    return [System.Net.WebUtility]::HtmlEncode($Value).Replace('&#39;', '&#x27;')
}

function Assert-Text {
    param(
        [AllowNull()][string]$Value,
        [string]$Field
    )

    if ([string]::IsNullOrWhiteSpace($Value)) {
        throw "$Field must not be empty."
    }
}

function New-YearNavigation {
    param([object[]]$Years)

    $lines = New-Object 'System.Collections.Generic.List[string]'
    $lines.Add('  <nav class="years" aria-label="Jump to year">')
    $lines.Add('    <strong class="years-label">Jump to year:</strong>')
    $lines.Add('    <div class="year-decades">')
    $decades = @($Years | Group-Object { [math]::Floor([int]$_.year / 10) * 10 })

    foreach ($decade in $decades) {
        $decadeStart = [int]$decade.Name
        $lines.Add('      <details>')
        $lines.Add("        <summary>$($decadeStart)s</summary>")
        $lines.Add('        <div class="year-links">')
        $links = New-Object 'System.Collections.Generic.List[string]'
        foreach ($year in $decade.Group) {
            $links.Add(('<a href="#y{0}">{0}</a>' -f [int]$year.year))
        }
        $lines.Add('          ' + ($links.ToArray() -join ''))
        $lines.Add('        </div>')
        $lines.Add('      </details>')
    }

    $lines.Add('    </div>')
    $lines.Add('  </nav>')
    return $lines.ToArray() -join "`n"
}

function Get-PrincipalAuthorNames {
    param([object]$Source)

    $authors = @($Source.principalAuthors)
    if ($authors.Count -eq 0) {
        throw 'source.principalAuthors must include at least one author.'
    }
    return (($authors | ForEach-Object { ConvertTo-HtmlText ([string]$_) }) -join ', ')
}

function New-SourceCredit {
    param([object]$Source)

    return ('  <p class="disc-source-credit">Original discography compiled and maintained by the {0} team: {1}. Structured as JSON and adapted for this site by {2}.</p>' -f (ConvertTo-HtmlText $Source.publisher), (Get-PrincipalAuthorNames $Source), (ConvertTo-HtmlText $Source.adaptedBy))
}

function New-SourceNotice {
    param([object]$Source)

    $license = $Source.license
    $licenseVersion = 'Version ' + [string]$license.version
    if ($license.allowLaterVersions) {
        $licenseVersion += ' or any later version'
    }
    $conditions = @($license.conditions)
    if ($conditions.Count -eq 1) {
        $conditionText = $conditions[0]
    }
    elseif ($conditions.Count -eq 2) {
        $conditionText = $conditions[0] + ' and ' + $conditions[1]
    }
    else {
        $conditionText = ($conditions[0..($conditions.Count - 2)] -join ', ') + ', and ' + $conditions[-1]
    }

    $lines = New-Object 'System.Collections.Generic.List[string]'
    $sourceHost = ([uri]$Source.url).Host -replace '^www\.', ''
    $lines.Add('  <div class="notice">')
    $lines.Add('    <details>')
    $lines.Add(('      <summary><strong>Source and license.</strong> Adapted from the {0} under the {1}. <span class="notice-hint">Click to expand</span></summary>' -f (ConvertTo-HtmlText $Source.publisher), (ConvertTo-HtmlText $license.name)))
    $lines.Add(('      <p>This page adapts the first section of the original discography, covering {0} to {1}, from the' -f [int]$Source.coverageStart, [int]$Source.coverageEnd))
    $lines.Add(('      <a href="{0}" target="_blank" rel="noopener noreferrer">{1}</a>' -f (ConvertTo-HtmlText $Source.url), (ConvertTo-HtmlText $Source.title)))
    $lines.Add(('      at {0}, the {1}.</p>' -f (ConvertTo-HtmlText $sourceHost), (ConvertTo-HtmlText $Source.publisher)))
    $lines.Add('      <p>The adapted section lists recording sessions and, where provided by the source, recording dates and locations, personnel, tracks, and related releases.</p>')
    $lines.Add(('      <p>Compiled and maintained by the {0} team: {1}.</p>' -f (ConvertTo-HtmlText $Source.publisher), (Get-PrincipalAuthorNames $Source)))
    $lines.Add(('      <p>For this site, the entries are structured in JSON and used to generate this static HTML page. The adaptation includes formatting changes and additions not present in the original; individual additions are not marked in the data. <a href="/data/discography.json">View the JSON data</a>.</p>'))
    $lines.Add(('      <p>{0} {1}</p>' -f ((@($Source.originalCopyright) | ForEach-Object { ConvertTo-HtmlText $_ }) -join ' '), (ConvertTo-HtmlText $Source.adaptationCopyright)))
    $lines.Add(('      <p>Permission is granted to copy, distribute and/or modify this adapted version under the terms of the {0}, {1} published by the Free Software Foundation; with {2}. A full copy of the license is included with this site as <a href="{3}">{0}, Version {4} (plain text)</a>; it is also available from the original source at <a href="{5}" target="_blank" rel="noopener noreferrer">gnu.org</a>.</p>' -f (ConvertTo-HtmlText $license.name), (ConvertTo-HtmlText $licenseVersion), (ConvertTo-HtmlText $conditionText), (ConvertTo-HtmlText $license.localTextUrl), (ConvertTo-HtmlText $license.version), (ConvertTo-HtmlText $license.url)))
    $lines.Add('      <h3>History</h3>')
    $lines.Add(('      <ul><li>Original work: <em>{0}</em>, compiled and maintained by the {1} team. The source copyright notice gives copyright dates but no publication year. <a href="{2}" target="_blank" rel="noopener noreferrer">Source record</a>.</li>' -f (ConvertTo-HtmlText $Source.title), (ConvertTo-HtmlText $Source.publisher), (ConvertTo-HtmlText $Source.url)))
    $lines.Add(('      <li>{0}: <em>Session Discography</em>, adapted and structured as JSON by {1}, then generated as static HTML for this site. Published by {1}. <a href="https://joehenderson.michaelmcarthur.ca/discography.html">Adapted version</a>.</li></ul>' -f [int]$Source.adaptationYear, (ConvertTo-HtmlText $Source.adaptedBy)))
    $lines.Add('    </details>')
    $lines.Add('  </div>')
    return $lines.ToArray() -join "`n"
}

function New-DiscographyMarkup {
    param([object[]]$Years)

    $lines = New-Object 'System.Collections.Generic.List[string]'
    $lines.Add('<div class="disc">')

    foreach ($year in $Years) {
        $lines.Add(('<h2 id="y{0}">{1}</h2>' -f [int]$year.year, (ConvertTo-HtmlText $year.heading)))
        foreach ($session in $year.sessions) {
            $lines.Add(('<h3>{0}</h3>' -f (ConvertTo-HtmlText $session.title)))

            foreach ($block in $session.blocks) {
                if ($block.type -eq 'paragraph') {
                    $lines.Add(('<p class="{0}">{1}</p>' -f $block.class, (ConvertTo-HtmlText $block.text)))
                }
                elseif ($block.type -eq 'tracks') {
                    $lines.Add('<table class="trk"><tbody>')
                    foreach ($track in $block.items) {
                        $lines.Add(('<tr><td class="n">{0}</td><td>{1}</td><td class="r">{2}</td></tr>' -f (ConvertTo-HtmlText $track.number), (ConvertTo-HtmlText $track.title), (ConvertTo-HtmlText $track.release)))
                    }
                    $lines.Add('</tbody></table>')
                }
                elseif ($block.type -eq 'releases') {
                    $lines.Add('<ul class="rel">')
                    foreach ($release in $block.items) {
                        $entry = '<li><b>{0}</b> <span>{1}</span> <span>{2}</span>' -f (ConvertTo-HtmlText $release.marker), (ConvertTo-HtmlText $release.catalogNumber), (ConvertTo-HtmlText $release.description)
                        if (-not [string]::IsNullOrWhiteSpace([string]$release.dateOrStatus)) {
                            $entry += ' <span>{0}</span>' -f (ConvertTo-HtmlText $release.dateOrStatus)
                        }
                        $lines.Add($entry + '</li>')
                    }
                    $lines.Add('</ul>')
                }
            }
        }
    }

    $lines.Add('  </div>')
    return $lines.ToArray() -join "`n"
}

$root = $PSScriptRoot
$dataPath = Join-Path $root 'data\discography.json'
$templatePath = Join-Path $root 'discography.template.html'
$outputPath = Join-Path $root 'discography.html'

if (-not (Test-Path $dataPath)) {
    throw "Discography data not found: $dataPath"
}
if (-not (Test-Path $templatePath)) {
    throw "Discography template not found: $templatePath"
}

$data = [System.IO.File]::ReadAllText($dataPath, [System.Text.Encoding]::UTF8) | ConvertFrom-Json -ErrorAction Stop
if ($data.schemaVersion -ne 1) {
    throw "Unsupported discography schema version: $($data.schemaVersion)"
}
Assert-Text ([string]$data.lastUpdated) 'lastUpdated'
$lastUpdated = [DateTime]::ParseExact(
    [string]$data.lastUpdated,
    'yyyy-MM-dd',
    [System.Globalization.CultureInfo]::InvariantCulture
)
Assert-Text ([string]$data.source.title) 'source.title'
Assert-Text ([string]$data.source.publisher) 'source.publisher'
Assert-Text ([string]$data.source.url) 'source.url'
Assert-Text ([string]$data.source.license.name) 'source.license.name'
Assert-Text ([string]$data.source.license.url) 'source.license.url'
Assert-Text ([string]$data.source.adaptedBy) 'source.adaptedBy'
$null = Assert-Text ([string]$data.source.adaptationCopyright) 'source.adaptationCopyright'
$null = Get-PrincipalAuthorNames $data.source

$years = @($data.years)
if ($years.Count -eq 0) {
    throw 'The discography must include at least one year.'
}

$sessionIds = @{}
$previousYear = 0
$sessionCount = 0
$trackCount = 0
$relatedReleaseCount = 0
foreach ($year in $years) {
    $yearNumber = [int]$year.year
    if ($yearNumber -le $previousYear) {
        throw "Years must be unique and in ascending order: $yearNumber."
    }
    $previousYear = $yearNumber
    Assert-Text ([string]$year.heading) "year $yearNumber heading"

    foreach ($session in $year.sessions) {
        $sessionCount++
        Assert-Text ([string]$session.id) "year $yearNumber session id"
        Assert-Text ([string]$session.title) "session $($session.id) title"
        if ($sessionIds.ContainsKey([string]$session.id)) {
            throw "Duplicate session id: $($session.id)"
        }
        $sessionIds[[string]$session.id] = $true

        foreach ($block in $session.blocks) {
            if ($block.type -eq 'paragraph') {
                if (@('pers', 'loc') -notcontains [string]$block.class) {
                    throw "Unsupported paragraph class '$($block.class)' in session $($session.id)."
                }
                Assert-Text ([string]$block.text) "session $($session.id) paragraph"
            }
            elseif ($block.type -eq 'tracks') {
                if (@($block.items).Count -eq 0) {
                    throw "Empty track block in session $($session.id)."
                }
                foreach ($track in $block.items) {
                    $trackCount++
                    Assert-Text ([string]$track.title) "session $($session.id) track title"
                    if ($null -eq $track.release) {
                        throw "Track release text must be present in session $($session.id)."
                    }
                }
            }
            elseif ($block.type -eq 'releases') {
                if (@($block.items).Count -eq 0) {
                    throw "Empty related-release block in session $($session.id)."
                }
                foreach ($release in $block.items) {
                    $relatedReleaseCount++
                    if (@('*', '=') -notcontains [string]$release.marker) {
                        throw "Unsupported related-release marker in session $($session.id)."
                    }
                    Assert-Text ([string]$release.catalogNumber) "session $($session.id) release catalog number"
                    Assert-Text ([string]$release.description) "session $($session.id) release description"
                }
            }
            else {
                throw "Unsupported block type '$($block.type)' in session $($session.id)."
            }
        }
    }
}

$template = [System.IO.File]::ReadAllText($templatePath, [System.Text.Encoding]::UTF8).Replace("`r`n", "`n")
$requiredTokens = @{
    '{{SOURCE_NOTICE}}' = 1
    '{{SOURCE_CREDIT}}' = 1
    '{{YEAR_NAV}}' = 1
    '{{DISC_DATA}}' = 1
    '{{CITATION_DATE}}' = 1
    '{{DATE_ISO}}' = 3
    '{{DATE_DISPLAY}}' = 1
}
foreach ($token in $requiredTokens.Keys) {
    if (-not $template.Contains($token)) {
        throw "Missing template token: $token"
    }
    $count = [regex]::Matches($template, [regex]::Escape($token)).Count
    if ($count -ne $requiredTokens[$token]) {
        throw "Unexpected number of template tokens for $token (found $count, expected $($requiredTokens[$token]))."
    }
}

$citationDate = $lastUpdated.ToString('yyyy/MM/dd', [System.Globalization.CultureInfo]::InvariantCulture)
$dateIso = $lastUpdated.ToString('yyyy-MM-dd', [System.Globalization.CultureInfo]::InvariantCulture)
$dateDisplay = $lastUpdated.ToString('d MMMM yyyy', [System.Globalization.CultureInfo]::InvariantCulture)
$html = $template.Replace('{{SOURCE_NOTICE}}', (New-SourceNotice $data.source))
$html = $html.Replace('{{SOURCE_CREDIT}}', (New-SourceCredit $data.source))
$html = $html.Replace('{{YEAR_NAV}}', (New-YearNavigation $years))
$html = $html.Replace('{{DISC_DATA}}', (New-DiscographyMarkup $years))
$html = $html.Replace('{{CITATION_DATE}}', $citationDate)
$html = $html.Replace('{{DATE_ISO}}', $dateIso)
$html = $html.Replace('{{DATE_DISPLAY}}', $dateDisplay)

if ([regex]::IsMatch($html, '\{\{[A-Z_]+\}\}')) {
    throw 'Unresolved template token remains in generated HTML.'
}

$discMatch = [regex]::Match($html, '<div class="disc">(?<body>[\s\S]*?)</div>')
if (-not $discMatch.Success) {
    throw 'Generated discography container is missing.'
}
$discHtml = $discMatch.Groups['body'].Value
$generatedYears = [regex]::Matches($discHtml, '<h2 id="y\d{4}">').Count
$generatedSessions = [regex]::Matches($discHtml, '<h3>').Count
$generatedTracks = [regex]::Matches($discHtml, '<tr>').Count
$generatedRelated = [regex]::Matches($discHtml, '<li><b>[*=]</b>').Count
if ($generatedYears -ne $years.Count -or $generatedSessions -ne $sessionCount -or $generatedTracks -ne $trackCount -or $generatedRelated -ne $relatedReleaseCount) {
    throw 'Generated HTML counts do not match the validated JSON data.'
}

$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText($outputPath, $html, $utf8NoBom)
Write-Output "Generated discography.html: $generatedYears years, $generatedSessions sessions, $generatedTracks tracks, $generatedRelated related-release entries."
