# Generates two Rojo model files for the Defense map (location 1, Neon lighthouse):
#   src/world/WaveBell.model.json  - the wave bell players shoot to start a wave (Map.WaveBell.Bell)
#   src/world/NeonDecor.model.json - neon accents: rings on the tower, lantern posts, barricades
# Grey/dark placeholders with neon; replace them later with voxel MeshParts (keep the names).
# Usage (from the repo root):  powershell -ExecutionPolicy Bypass -File tools/generate_defense_extras.ps1

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$world = Join-Path $root "src/world"

$PINK = @(255, 70, 220)
$TURQUOISE = @(70, 235, 225)
$GOLD = @(214, 170, 82)
$DARK_METAL = @(45, 42, 55)

$MAT_NEON = 288
$MAT_METAL = 1088
$MAT_SMOOTH = 272

$SHAPE_BALL = 0
$SHAPE_CYLINDER = 2

# Rotation rows: identity, and "upright cylinder" (a Roblox cylinder's axis is X; this turns it to Y).
$IDENTITY = @(@(1, 0, 0), @(0, 1, 0), @(0, 0, 1))
$UPRIGHT = @(@(0, -1, 0), @(1, 0, 0), @(0, 0, 1))

function Color($rgb) { return @(($rgb[0] / 255), ($rgb[1] / 255), ($rgb[2] / 255)) }

function Part($name, $size, $position, $rgb, $material, [object]$shape = $null, $rotation = $IDENTITY, [bool]$collide = $true, $children = @()) {
    $props = [ordered]@{
        Anchored     = $true
        Size         = $size
        CFrame       = @{ CFrame = [ordered]@{ position = $position; orientation = $rotation } }
        Color        = (Color $rgb)
        Material     = @{ Enum = $material }
        CanCollide   = $collide
        TopSurface   = @{ Enum = 0 }
        BottomSurface = @{ Enum = 0 }
    }
    if ($null -ne $shape) { $props.Shape = @{ Enum = $shape } }
    $part = [ordered]@{ Name = $name; ClassName = "Part"; Properties = $props }
    if ($children.Count -gt 0) { $part.Children = $children }
    return $part
}

function PointLight($rgb, $range, $brightness) {
    return [ordered]@{
        Name       = "Light"
        ClassName  = "PointLight"
        Properties = [ordered]@{ Color = (Color $rgb); Range = $range; Brightness = $brightness }
    }
}

function Save($fileName, $model) {
    $json = $model | ConvertTo-Json -Depth 30
    [System.IO.File]::WriteAllText((Join-Path $world $fileName), $json + "`n", (New-Object System.Text.UTF8Encoding $false))
    Write-Output "wrote src/world/$fileName"
}

# --- Wave bell: post, arm and a golden bell hanging from it (left of the door) ---
$bellX = -14; $bellZ = -8; $ground = 0.2
$bell = [ordered]@{
    ClassName = "Model"
    Children  = @(
        (Part "Post" @(1, 11, 1) @($bellX, ($ground + 5.5), $bellZ) $DARK_METAL $MAT_METAL)
        (Part "Arm" @(4, 0.8, 0.8) @(($bellX + 1.5), ($ground + 10.6), $bellZ) $DARK_METAL $MAT_METAL)
        (Part "Bell" @(3, 3, 3) @(($bellX + 3), ($ground + 8.4), $bellZ) $GOLD $MAT_METAL $SHAPE_BALL $IDENTITY $true @((PointLight $GOLD 10 1.5)))
        (Part "Trim" @(0.3, 3.4, 3.4) @(($bellX + 3), ($ground + 7.2), $bellZ) $GOLD $MAT_NEON $SHAPE_CYLINDER $UPRIGHT $false)
    )
}
Save "WaveBell.model.json" $bell

# --- Neon decor ---
$decor = New-Object System.Collections.ArrayList

# Glowing rings around the tower (radius 10, centre x 0, z -30).
$ringHeights = @(8, 31, 54)
for ($i = 0; $i -lt $ringHeights.Count; $i++) {
    $rgb = if ($i % 2 -eq 0) { $PINK } else { $TURQUOISE }
    [void]$decor.Add((Part "TowerRing$($i + 1)" @(0.6, 20.6, 20.6) @(0, $ringHeights[$i], -30) $rgb $MAT_NEON $SHAPE_CYLINDER $UPRIGHT $false))
}

# Neon frame around the door (door: x 0, z -19.7, 7 wide, 11 high).
[void]$decor.Add((Part "DoorFrameLeft" @(0.5, 11, 0.5) @(-3.9, 5.7, -19.2) $TURQUOISE $MAT_NEON $null $IDENTITY $false))
[void]$decor.Add((Part "DoorFrameRight" @(0.5, 11, 0.5) @(3.9, 5.7, -19.2) $TURQUOISE $MAT_NEON $null $IDENTITY $false))
[void]$decor.Add((Part "DoorFrameTop" @(8.3, 0.5, 0.5) @(0, 11.4, -19.2) $TURQUOISE $MAT_NEON $null $IDENTITY $false))

# Lantern posts along both sides of the beach, alternating pink and turquoise.
$lanternZ = @(55, 30, 5)
$index = 0
foreach ($z in $lanternZ) {
    foreach ($x in @(-20, 20)) {
        $index++
        $rgb = if ($index % 2 -eq 0) { $PINK } else { $TURQUOISE }
        $lantern = [ordered]@{
            Name      = "Lantern$index"
            ClassName = "Model"
            Children  = @(
                (Part "Pole" @(0.6, 8, 0.6) @($x, 4.2, $z) $DARK_METAL $MAT_METAL)
                (Part "Lamp" @(1.4, 1.4, 1.4) @($x, 8.9, $z) $rgb $MAT_NEON $null $IDENTITY $true @((PointLight $rgb 20 2)))
            )
        }
        [void]$decor.Add($lantern)
    }
}

# Low barricades near the shore with a neon strip on top (players take cover; enemies pass through).
$barricades = @(@(-45, 62), @(-15, 68), @(15, 68), @(45, 62))
$index = 0
foreach ($spot in $barricades) {
    $index++
    $x = $spot[0]; $z = $spot[1]
    $rgb = if ($index % 2 -eq 0) { $PINK } else { $TURQUOISE }
    $barricade = [ordered]@{
        Name      = "Barricade$index"
        ClassName = "Model"
        Children  = @(
            (Part "Wall" @(10, 2.6, 1.2) @($x, 1.5, $z) $DARK_METAL $MAT_SMOOTH)
            (Part "Strip" @(10, 0.25, 1.25) @($x, 2.9, $z) $rgb $MAT_NEON $null $IDENTITY $false)
        )
    }
    [void]$decor.Add($barricade)
}

Save "NeonDecor.model.json" ([ordered]@{ ClassName = "Folder"; Children = $decor.ToArray() })
