[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repoRoot = Split-Path -Parent $PSScriptRoot
$agentsDir = Join-Path (Join-Path (Join-Path (Join-Path $repoRoot 'content') 'managed') '.github') 'agents'
$instructionsDir = Join-Path (Join-Path (Join-Path (Join-Path $repoRoot 'content') 'managed') '.github') 'instructions'
$trackersDir = Join-Path (Join-Path (Join-Path (Join-Path $repoRoot 'content') 'managed') '.github') 'trackers'
$csprojPath = Join-Path $repoRoot 'Sdlc.Planner.csproj'

function Assert-Condition {
    param(
        [bool]$Condition,
        [string]$Message
    )
    if (-not $Condition) {
        throw "VALIDATION FAILED: $Message"
    }
}

Write-Host '1. Validating agent frontmatter and handoff targets...'
$agentFiles = Get-ChildItem -Path $agentsDir -Filter '*.agent.md' | Sort-Object Name
Assert-Condition ($agentFiles.Count -gt 0) "No .agent.md files found under $agentsDir"

$agentNames = @()
foreach ($file in $agentFiles) {
    $name = $file.Name -replace '\.agent\.md$', ''
    $agentNames += $name
}

foreach ($file in $agentFiles) {
    $raw = [System.IO.File]::ReadAllText($file.FullName)
    $fmMatch = [regex]::Match($raw, '(?s)^---\r?\n(.*?)\r?\n---')
    Assert-Condition $fmMatch.Success "$($file.Name) is missing YAML frontmatter"

    $fm = $fmMatch.Groups[1].Value
    Assert-Condition ($fm -match '(?m)^description:\s*.+') "$($file.Name) frontmatter is missing 'description:'"
    Assert-Condition ($fm -match '(?m)^tools:\s*\[.+\]') "$($file.Name) frontmatter is missing 'tools:'"

    $handoffMatches = [regex]::Matches($fm, '(?m)^\s+agent:\s*([a-z0-9-]+)\s*$')
    foreach ($m in $handoffMatches) {
        $targetAgent = $m.Groups[1].Value
        Assert-Condition ($agentNames -contains $targetAgent) "$($file.Name) handoff references unknown agent '$targetAgent'"
    }
}
Write-Host "   OK: $($agentFiles.Count) agents validated ($($agentNames -join ', '))"

Write-Host '2. Validating tech-lead and docs/tickets/agents.md built-in exclusion lists...'
$techLeadRaw = [System.IO.File]::ReadAllText((Join-Path $agentsDir 'tech-lead.agent.md'))
$agentsSeedPath = Join-Path (Join-Path (Join-Path (Join-Path $repoRoot 'content') 'seed') 'docs') 'tickets'
$agentsSeedRaw = [System.IO.File]::ReadAllText((Join-Path $agentsSeedPath 'agents.md'))

$tlLineMatch = [regex]::Match($techLeadRaw, '(?m)^\d+\.\s+\*\*External workers only\*\*[^\r\n]+')
Assert-Condition $tlLineMatch.Success 'Could not find External workers only guardrail line in tech-lead.agent.md'
$seedLineMatch = [regex]::Match($agentsSeedRaw, '(?m)^-\s+Never map any row to Sdlc\.Planner''s own[^\r\n]+')
Assert-Condition $seedLineMatch.Success 'Could not find built-in exclusion line in docs/tickets/agents.md'

foreach ($name in $agentNames) {
    Assert-Condition ($tlLineMatch.Value -match "\b$([regex]::Escape($name))\b") "tech-lead.agent.md exclusion list is missing '$name'"
    Assert-Condition ($seedLineMatch.Value -match "\b$([regex]::Escape($name))\b") "docs/tickets/agents.md exclusion list is missing '$name'"
}
Write-Host '   OK: all built-in agents are excluded in both files'

Write-Host '3. Validating Jira and Kaneo tracker adapter operation parity...'
function Get-TrackerOperations {
    param([string]$Path)
    $content = [System.IO.File]::ReadAllText($Path)
    $ops = @()
    foreach ($m in [regex]::Matches($content, '(?m)^\|\s*\*\*([A-Za-z0-9_]+)\*\*\s*\|')) {
        $ops += $m.Groups[1].Value
    }
    return ($ops | Sort-Object -Unique)
}

$jiraOps = Get-TrackerOperations -Path (Join-Path $trackersDir 'jira.md')
$kaneoOps = Get-TrackerOperations -Path (Join-Path $trackersDir 'kaneo.md')
Assert-Condition ($jiraOps.Count -gt 0) 'No operations parsed from jira.md'
$diff = Compare-Object -ReferenceObject $jiraOps -DifferenceObject $kaneoOps
Assert-Condition ($null -eq $diff) ("Tracker adapter operation mismatch between jira.md and kaneo.md: " + ($diff | Out-String))
Write-Host "   OK: $($jiraOps.Count) operations match across jira.md and kaneo.md"

Write-Host '4. Validating zero overlap between content/managed and content/seed...'
$managedRoot = (Join-Path (Join-Path $repoRoot 'content') 'managed').TrimEnd('\', '/')
$seedRoot = (Join-Path (Join-Path $repoRoot 'content') 'seed').TrimEnd('\', '/')
$managedRel = @([System.IO.Directory]::EnumerateFiles($managedRoot, '*', [System.IO.SearchOption]::AllDirectories) | ForEach-Object { $_.Substring($managedRoot.Length + 1).Replace('\', '/') })
$seedRel = @([System.IO.Directory]::EnumerateFiles($seedRoot, '*', [System.IO.SearchOption]::AllDirectories) | ForEach-Object { $_.Substring($seedRoot.Length + 1).Replace('\', '/') })
Assert-Condition ($managedRel.Count -gt 0) "No files found under $managedRoot"
Assert-Condition ($seedRel.Count -gt 0) "No files found under $seedRoot"
$overlap = Compare-Object -ReferenceObject $managedRel -DifferenceObject $seedRel -IncludeEqual -ExcludeDifferent
Assert-Condition ($null -eq $overlap) ("Managed and seed content overlap on relative path(s): " + (($overlap | ForEach-Object { $_.InputObject }) -join ', '))
Write-Host '   OK: zero relative-path overlap between managed and seed'

Write-Host '5. Running dotnet pack and consumer MSBuild sync/prune smoke test...'
[xml]$csproj = [System.IO.File]::ReadAllText($csprojPath)
$version = $csproj.Project.PropertyGroup.Version | Where-Object { $_ } | Select-Object -First 1
Assert-Condition (-not [string]::IsNullOrWhiteSpace($version)) 'Could not read <Version> from Sdlc.Planner.csproj'

$tempRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("sdlc-planner-validate-" + [System.Guid]::NewGuid().ToString('N'))
try {
    $feedDir = Join-Path $tempRoot 'feed'
    $consumerDir = Join-Path $tempRoot 'consumer'
    $pkgsDir = Join-Path $tempRoot 'pkgs'
    New-Item -ItemType Directory -Path $feedDir | Out-Null
    New-Item -ItemType Directory -Path (Join-Path $consumerDir '.git') | Out-Null

    & dotnet pack $csprojPath -c Release -o $feedDir
    Assert-Condition ($LASTEXITCODE -eq 0) "dotnet pack failed with exit code $LASTEXITCODE"

    $nupkgPath = Join-Path $feedDir "Sdlc.Planner.$version.nupkg"
    Assert-Condition (Test-Path $nupkgPath) "Expected package $nupkgPath was not created"

    # Pre-seed consumer repo to test:
    # - preservation of existing seed files (docs/tickets/config.md)
    # - automatic pruning of retired managed files listed in .github/.sdlc-planner.manifest
    # - preservation of user/third-party agents not in the manifest
    $consumerAgentsDir = Join-Path (Join-Path $consumerDir '.github') 'agents'
    $consumerTicketsDir = Join-Path (Join-Path $consumerDir 'docs') 'tickets'
    New-Item -ItemType Directory -Path $consumerAgentsDir | Out-Null
    New-Item -ItemType Directory -Path $consumerTicketsDir | Out-Null

    [System.IO.File]::WriteAllText((Join-Path $consumerTicketsDir 'config.md'), 'EXISTING_CUSTOM_CONFIG')
    [System.IO.File]::WriteAllText((Join-Path $consumerAgentsDir 'retired-test.agent.md'), 'OLD_MANAGED_AGENT')
    [System.IO.File]::WriteAllText((Join-Path $consumerAgentsDir 'third-party.agent.md'), 'EXTERNAL_AGENT')
    [System.IO.File]::WriteAllText((Join-Path (Join-Path $consumerDir '.github') '.sdlc-planner.manifest'), ".github/agents/retired-test.agent.md`n")

    $nugetConfig = @"
<?xml version="1.0" encoding="utf-8"?>
<configuration>
  <config>
    <add key="globalPackagesFolder" value="$pkgsDir" />
  </config>
  <packageSources>
    <clear />
    <add key="local" value="$feedDir" />
  </packageSources>
</configuration>
"@
    [System.IO.File]::WriteAllText((Join-Path $consumerDir 'NuGet.config'), $nugetConfig)

    $consumerCsproj = @"
<Project Sdk="Microsoft.NET.Sdk">
  <PropertyGroup>
    <TargetFramework>net10.0</TargetFramework>
  </PropertyGroup>
  <ItemGroup>
    <PackageReference Include="Sdlc.Planner" Version="$version" PrivateAssets="all" />
  </ItemGroup>
</Project>
"@
    $consumerCsprojPath = Join-Path $consumerDir 'Consumer.csproj'
    [System.IO.File]::WriteAllText($consumerCsprojPath, $consumerCsproj)

    & dotnet restore $consumerCsprojPath --packages $pkgsDir
    Assert-Condition ($LASTEXITCODE -eq 0) "Consumer dotnet restore failed with exit code $LASTEXITCODE"

    & dotnet build $consumerCsprojPath --no-restore
    Assert-Condition ($LASTEXITCODE -eq 0) "Consumer dotnet build failed with exit code $LASTEXITCODE"

    foreach ($name in $agentNames) {
        $syncedAgent = Join-Path $consumerAgentsDir "$name.agent.md"
        Assert-Condition (Test-Path $syncedAgent) "Managed agent $name.agent.md was not synced"
    }

    $consumerInstrDir = Join-Path (Join-Path $consumerDir '.github') 'instructions'
    foreach ($instrFile in (Get-ChildItem -Path $instructionsDir -Filter '*.instructions.md')) {
        Assert-Condition (Test-Path (Join-Path $consumerInstrDir $instrFile.Name)) "Managed instruction $($instrFile.Name) was not synced"
    }
    $syncedProposalsInstr = [System.IO.File]::ReadAllText((Join-Path $consumerInstrDir 'proposals.instructions.md'))
    Assert-Condition ($syncedProposalsInstr -match 'applyTo:\s*"docs/proposals/\*\*"') 'proposals.instructions.md does not contain expected managed content'

    Assert-Condition (Test-Path (Join-Path $consumerTicketsDir 'agents.md')) 'Seed file docs/tickets/agents.md was not created'
    $preservedConfig = ([System.IO.File]::ReadAllText((Join-Path $consumerTicketsDir 'config.md'))).Trim()
    Assert-Condition ($preservedConfig -eq 'EXISTING_CUSTOM_CONFIG') 'Existing seed file docs/tickets/config.md was overwritten'

    Assert-Condition (-not (Test-Path (Join-Path $consumerAgentsDir 'retired-test.agent.md'))) 'Retired managed file in manifest was not pruned'
    Assert-Condition (Test-Path (Join-Path $consumerAgentsDir 'third-party.agent.md')) 'Third-party agent not in manifest was unexpectedly deleted'

    $manifestPath = Join-Path (Join-Path $consumerDir '.github') '.sdlc-planner.manifest'
    Assert-Condition (Test-Path $manifestPath) 'Manifest file .github/.sdlc-planner.manifest was not created'
    $manifestLines = @([System.IO.File]::ReadAllLines($manifestPath) | Where-Object { $_ -ne '' })
    Assert-Condition ($manifestLines.Count -ge $agentFiles.Count) 'Manifest appears incomplete'
    foreach ($line in $manifestLines) {
        Assert-Condition (-not ($line -match '\\')) "Manifest contains backslash in '$line'"
    }
    [string[]]$sortedLines = [string[]]@($manifestLines)
    [System.Array]::Sort($sortedLines, [System.StringComparer]::Ordinal)
    Assert-Condition ((($manifestLines -join "`n")) -eq (($sortedLines -join "`n"))) 'Manifest lines are not sorted alphabetically'

    Write-Host "   OK: Sdlc.Planner $version packed, synced, preserved seeds/3P agents, and pruned retired files"
}
finally {
    if (Test-Path $tempRoot) {
        Remove-Item -Recurse -Force $tempRoot
    }
}

Write-Host 'ALL VALIDATIONS PASSED.'
