# Generates the Story map of stage 1, Krabbeneiland: src/world/StoryMaps/Stage1.model.json
# (Rojo puts it in ServerStorage.StoryMaps; StoryMatchService clones it into Workspace as "Map").
# Layout, from south to north: harbour with pier and boat (start and end), a lantern route past
# three huts to the last house. Grey placeholders; replace them later with voxel MeshParts but
# keep these names:
#   StartSpawn                 where players start (invisible)
#   Boat.Hull                  gets the "Wegvaren" prompt
#   Buildings.<name>.SearchSpot gets the "Doorzoeken" prompt (Hut1-3, LastHouse)
#   Zones.<ZoneN>.Trigger      invisible box: walking in sends that zone's enemies
#   Zones.<ZoneN>.Spawns       invisible parts the zone's enemies come from
# Usage (from the repo root):  powershell -ExecutionPolicy Bypass -File tools/generate_story_stage1.ps1

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$outDir = Join-Path $root "src/world/StoryMaps"
New-Item -ItemType Directory -Force $outDir | Out-Null

$SAND = @(196, 178, 130)
$GRASS = @(78, 98, 64)
$DIRT = @(120, 95, 70)
$SEA = @(30, 150, 150)
$SEA_DEEP = @(10, 80, 85)
$WOOD = @(105, 75, 50)
$WOOD_DARK = @(70, 50, 35)
$STONE = @(110, 108, 112)
$ROOF = @(80, 60, 60)
$WARM = @(255, 200, 120)
$TURQ = @(90, 230, 220)
$CRATE = @(150, 115, 70)
$HIDDEN = @(255, 80, 80)

$MAT_SAND = 1296
$MAT_GRASS = 1280
$MAT_GROUND = 1376
$MAT_GLASS = 1568
$MAT_NEON = 288
$MAT_WOOD = 512
$MAT_PLANKS = 528
$MAT_SLATE = 800
$MAT_SMOOTH = 272

$IDENTITY = @(@(1, 0, 0), @(0, 1, 0), @(0, 0, 1))

function Color($rgb) { return @(($rgb[0] / 255), ($rgb[1] / 255), ($rgb[2] / 255)) }

function Part($name, $size, $position, $rgb, $material, [hashtable]$extra = @{}, $children = @()) {
    $props = [ordered]@{
        Anchored      = $true
        Size          = $size
        CFrame        = @{ CFrame = [ordered]@{ position = $position; orientation = $IDENTITY } }
        Color         = (Color $rgb)
        Material      = @{ Enum = $material }
        TopSurface    = @{ Enum = 0 }
        BottomSurface = @{ Enum = 0 }
    }
    foreach ($key in $extra.Keys) { $props[$key] = $extra[$key] }
    $part = [ordered]@{ Name = $name; ClassName = "Part"; Properties = $props }
    if ($children.Count -gt 0) { $part.Children = $children }
    return $part
}

# Invisible helper parts: no collision, no raycasts (not ground for enemies), no touch events.
function Hidden($name, $size, $position) {
    return Part $name $size $position $HIDDEN $MAT_SMOOTH @{ Transparency = 1; CanCollide = $false; CanQuery = $false; CanTouch = $false }
}

function Model($name, $children) {
    return [ordered]@{ Name = $name; ClassName = "Model"; Children = $children }
}

function PointLight($rgb, $range, $brightness) {
    return [ordered]@{ Name = "Light"; ClassName = "PointLight"; Properties = [ordered]@{ Color = (Color $rgb); Range = $range; Brightness = $brightness } }
}

# A building: floor, walls with a door gap on one side, roof and a search spot inside.
# $door: "west", "east" or "south" (the side facing the route).
function Building($name, $cx, $cz, $width, $depth, $door, $spotName) {
    $h = 10; $t = 1; $gap = 6
    $parts = New-Object System.Collections.ArrayList
    [void]$parts.Add((Part "Floor" @($width, 0.4, $depth) @($cx, 0.3, $cz) $WOOD $MAT_PLANKS))
    [void]$parts.Add((Part "Roof" @(($width + 2), 1, ($depth + 2)) @($cx, ($h + 0.5), $cz) $ROOF $MAT_SLATE))
    $halfW = $width / 2; $halfD = $depth / 2
    # Walls without a door: full length.
    $sides = @{
        west  = @{ size = @($t, $h, $depth); pos = @(($cx - $halfW + $t / 2), ($h / 2), $cz); along = "z" }
        east  = @{ size = @($t, $h, $depth); pos = @(($cx + $halfW - $t / 2), ($h / 2), $cz); along = "z" }
        south = @{ size = @($width, $h, $t); pos = @($cx, ($h / 2), ($cz - $halfD + $t / 2)); along = "x" }
        north = @{ size = @($width, $h, $t); pos = @($cx, ($h / 2), ($cz + $halfD - $t / 2)); along = "x" }
    }
    foreach ($side in @("west", "east", "south", "north")) {
        $wall = $sides[$side]
        $wallName = "Wall" + (Get-Culture).TextInfo.ToTitleCase($side)
        if ($side -ne $door) {
            [void]$parts.Add((Part $wallName $wall.size $wall.pos $STONE $MAT_SLATE))
            continue
        }
        # Two halves left and right of the door gap, and a lintel above it.
        if ($wall.along -eq "z") {
            $len = ($depth - $gap) / 2
            [void]$parts.Add((Part ($wallName + "A") @($t, $h, $len) @($wall.pos[0], ($h / 2), ($cz - $halfD + $len / 2)) $STONE $MAT_SLATE))
            [void]$parts.Add((Part ($wallName + "B") @($t, $h, $len) @($wall.pos[0], ($h / 2), ($cz + $halfD - $len / 2)) $STONE $MAT_SLATE))
            [void]$parts.Add((Part ($wallName + "Top") @($t, 3, $gap) @($wall.pos[0], ($h - 1.5), $cz) $STONE $MAT_SLATE))
        } else {
            $len = ($width - $gap) / 2
            [void]$parts.Add((Part ($wallName + "A") @($len, $h, $t) @(($cx - $halfW + $len / 2), ($h / 2), $wall.pos[2]) $STONE $MAT_SLATE))
            [void]$parts.Add((Part ($wallName + "B") @($len, $h, $t) @(($cx + $halfW - $len / 2), ($h / 2), $wall.pos[2]) $STONE $MAT_SLATE))
            [void]$parts.Add((Part ($wallName + "Top") @($gap, 3, $t) @($cx, ($h - 1.5), $wall.pos[2]) $STONE $MAT_SLATE))
        }
    }
    # The search spot stands against the wall opposite the door, with a lamp so it is easy to find.
    $spotPos = switch ($door) {
        "west" { @(($cx + $halfW - 3), 2, $cz) }
        "east" { @(($cx - $halfW + 3), 2, $cz) }
        default { @($cx, 2, ($cz + $halfD - 3)) }
    }
    [void]$parts.Add((Part "SearchSpot" @(3, 3, 3) $spotPos $CRATE $MAT_PLANKS @{} @((PointLight $WARM 14 1))))
    [void]$parts.Add((Part $spotName @(1, 0.2, 1.4) @($spotPos[0], 3.6, $spotPos[2]) @(235, 225, 200) $MAT_SMOOTH @{ CanCollide = $false }))
    return Model $name $parts
}

# A trigger zone across the island at $z, with enemy spawn points.
function Zone($name, $z, $spawns) {
    $children = New-Object System.Collections.ArrayList
    [void]$children.Add((Hidden "Trigger" @(140, 14, 18) @(0, 6, $z)))
    $spawnParts = New-Object System.Collections.ArrayList
    for ($i = 0; $i -lt $spawns.Count; $i++) {
        [void]$spawnParts.Add((Hidden "Spawn$($i + 1)" @(2, 1, 2) @($spawns[$i][0], 1, $spawns[$i][1])))
    }
    [void]$children.Add((Model "Spawns" $spawnParts))
    return Model $name $children
}

# --- Island ---
$island = @(
    (Part "Sand" @(150, 4, 300) @(0, -2, 45) $SAND $MAT_SAND)
    (Part "Grass" @(110, 0.2, 210) @(0, 0.1, 75) $GRASS $MAT_GRASS)
    (Part "Path" @(8, 0.2, 270) @(0, 0.25, 50) $DIRT $MAT_GROUND)
    (Part "Sea" @(1400, 1, 1400) @(0, -3.5, 0) $SEA $MAT_GLASS @{ Transparency = 0.25 })
    (Part "SeaFloor" @(1400, 1, 1400) @(0, -7, 0) $SEA_DEEP $MAT_NEON)
    (Part "RockA" @(8, 5, 7) @(-45, 2.5, -40) $STONE $MAT_SLATE)
    (Part "RockB" @(10, 6, 8) @(48, 3, 20) $STONE $MAT_SLATE)
    (Part "RockC" @(6, 4, 6) @(-50, 2, 120) $STONE $MAT_SLATE)
    (Part "RockD" @(9, 5, 9) @(45, 2.5, 150) $STONE $MAT_SLATE)
)

# --- Harbour: pier and boat (south) ---
$harbor = @(
    (Part "Pier" @(10, 1, 34) @(0, 0.5, -122) $WOOD $MAT_PLANKS)
    (Part "PostA" @(1, 6, 1) @(-5, -1, -137) $WOOD_DARK $MAT_WOOD)
    (Part "PostB" @(1, 6, 1) @(5, -1, -137) $WOOD_DARK $MAT_WOOD)
)
$boat = @(
    (Part "Hull" @(6, 2.4, 14) @(9, -1.6, -128) $WOOD_DARK $MAT_PLANKS)
    (Part "Seat" @(6, 0.4, 1.4) @(9, -0.3, -128) $WOOD $MAT_WOOD)
    (Part "Mast" @(0.6, 8, 0.6) @(9, 3, -124) $WOOD $MAT_WOOD)
    (Part "Lantern" @(1, 1, 1) @(9, 7.5, -124) $WARM $MAT_NEON @{ CanCollide = $false } @((PointLight $WARM 20 1.5)))
)

# --- Lanterns along the route (they show the way) ---
$lanterns = New-Object System.Collections.ArrayList
$i = 0
for ($z = -95; $z -le 170; $z += 25) {
    $x = if ($i % 2 -eq 0) { -6 } else { 6 }
    $rgb = if ($i % 2 -eq 0) { $WARM } else { $TURQ }
    [void]$lanterns.Add((Model "Lantern$($i + 1)" @(
        (Part "Post" @(0.6, 6, 0.6) @($x, 3, $z) $WOOD_DARK $MAT_WOOD)
        (Part "LanternGlow" @(1.4, 1.4, 1.4) @($x, 6.6, $z) $rgb $MAT_NEON @{ CanCollide = $false } @((PointLight $rgb 22 1.6)))
    )))
    $i++
}

# --- Buildings ---
$buildings = @(
    (Building "Hut1" 28 (-20) 16 16 "west" "Note")
    (Building "Hut2" (-28) 40 16 16 "east" "Note")
    (Building "Hut3" 28 100 16 16 "west" "Note")
    (Building "LastHouse" 0 165 24 20 "south" "DiaryPage")
)

# --- Zones (walk in -> the group comes) ---
$zones = @(
    (Zone "Zone1" (-55) @(@(-25, -20), @(25, -15), @(0, -5)))
    (Zone "Zone2" 5 @(@(-30, 45), @(30, 40), @(0, 60)))
    (Zone "Zone3" 65 @(@(-30, 105), @(30, 110), @(0, 125)))
    (Zone "Zone4" 128 @(@(-22, 185), @(22, 185), @(0, 190)))
)

$map = [ordered]@{
    ClassName = "Model"
    Children  = @(
        (Model "Island" $island)
        (Model "Harbor" $harbor)
        (Model "Boat" $boat)
        (Model "Lanterns" $lanterns)
        (Model "Buildings" $buildings)
        (Model "Zones" $zones)
        (Hidden "StartSpawn" @(6, 1, 6) @(0, 2, -112))
    )
}

$json = $map | ConvertTo-Json -Depth 40
[System.IO.File]::WriteAllText((Join-Path $outDir "Stage1.model.json"), $json + "`n", (New-Object System.Text.UTF8Encoding $false))
Write-Output "wrote src/world/StoryMaps/Stage1.model.json"
