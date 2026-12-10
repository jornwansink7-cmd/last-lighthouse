# Generates the Story maps: src/world/StoryMaps/Stage<N>.model.json
# (Rojo puts them in ServerStorage.StoryMaps; StoryMatchService clones one into Workspace as "Map").
# Every map has the same layout idea, from south to north: a harbour with a pier and the boat
# (start and end), a lantern route past buildings to the last building. Grey placeholders; replace
# them later with voxel MeshParts but keep these names:
#   StartSpawn                  where players start (invisible)
#   Boat.Hull                   gets the "Wegvaren" prompt
#   Buildings.<name>.SearchSpot gets the "Doorzoeken" prompt (LastHouse holds the clue)
#   Zones.<ZoneN>.Trigger       invisible box: walking in sends that zone's enemies
#   Zones.<ZoneN>.Spawns        invisible parts the zone's enemies come from
#   Water.*                     (stage 3) parts with attribute SlowWater: walking in them is slower
# The building names must match searchTexts in Config/StoryStages.
# Usage (from the repo root):
#   powershell -ExecutionPolicy Bypass -File tools/generate_story_maps.ps1           (all stages)
#   powershell -ExecutionPolicy Bypass -File tools/generate_story_maps.ps1 -Stage 3  (one stage)

param([int]$Stage = 0)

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
$ROCK = @(95, 95, 100)
$ROOF = @(80, 60, 60)
$WARM = @(255, 200, 120)
$TURQ = @(90, 230, 220)
$CRATE = @(150, 115, 70)
$HIDDEN = @(255, 80, 80)
$MUD = @(70, 60, 40)
$SWAMP_WATER = @(70, 110, 60)
$LEAVES = @(50, 80, 45)
$WRECK_WOOD = @(80, 65, 50)
$GHOST_SAND = @(90, 95, 90)
$GHOST_GREEN = @(120, 255, 190)
$DEAD_WOOD = @(60, 55, 50)

$MAT_SAND = 1296
$MAT_GRASS = 1280
$MAT_GROUND = 1376
$MAT_GLASS = 1568
$MAT_NEON = 288
$MAT_WOOD = 512
$MAT_PLANKS = 528
$MAT_SLATE = 800
$MAT_SMOOTH = 272
$MAT_ROCK = 864
$MAT_MUD = 1536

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
    foreach ($key in $extra.Keys) { if ($key -ne "Attributes") { $props[$key] = $extra[$key] } }
    $part = [ordered]@{ Name = $name; ClassName = "Part"; Properties = $props }
    # Attributes sit next to Properties in a Rojo model file.
    if ($extra.ContainsKey("Attributes")) { $part.Attributes = $extra["Attributes"] }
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
# $style: "house" (stone, roof), "shack" (planks, roof) or "wreck" (a stranded ship: low plank
# walls, no roof, a broken mast).
function Building($name, $cx, $cz, $width, $depth, $door, $spotName, $style = "house") {
    $h = 10; $t = 1; $gap = 6
    $wallColor = $STONE; $wallMat = $MAT_SLATE
    if ($style -eq "shack") { $wallColor = $WOOD; $wallMat = $MAT_PLANKS }
    if ($style -eq "wreck") { $wallColor = $WRECK_WOOD; $wallMat = $MAT_PLANKS; $h = 6 }
    $parts = New-Object System.Collections.ArrayList
    [void]$parts.Add((Part "Floor" @($width, 0.4, $depth) @($cx, 0.3, $cz) $WOOD $MAT_PLANKS))
    if ($style -eq "wreck") {
        [void]$parts.Add((Part "Mast" @(1, 16, 1) @(($cx - $width / 4), 8, $cz) $WOOD_DARK $MAT_WOOD))
        [void]$parts.Add((Part "Yard" @(8, 0.6, 0.6) @(($cx - $width / 4), 13, $cz) $WOOD_DARK $MAT_WOOD))
    } else {
        [void]$parts.Add((Part "Roof" @(($width + 2), 1, ($depth + 2)) @($cx, ($h + 0.5), $cz) $ROOF $MAT_SLATE))
    }
    $halfW = $width / 2; $halfD = $depth / 2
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
            [void]$parts.Add((Part $wallName $wall.size $wall.pos $wallColor $wallMat))
            continue
        }
        if ($wall.along -eq "z") {
            $len = ($depth - $gap) / 2
            [void]$parts.Add((Part ($wallName + "A") @($t, $h, $len) @($wall.pos[0], ($h / 2), ($cz - $halfD + $len / 2)) $wallColor $wallMat))
            [void]$parts.Add((Part ($wallName + "B") @($t, $h, $len) @($wall.pos[0], ($h / 2), ($cz + $halfD - $len / 2)) $wallColor $wallMat))
            if ($style -ne "wreck") {
                [void]$parts.Add((Part ($wallName + "Top") @($t, 3, $gap) @($wall.pos[0], ($h - 1.5), $cz) $wallColor $wallMat))
            }
        } else {
            $len = ($width - $gap) / 2
            [void]$parts.Add((Part ($wallName + "A") @($len, $h, $t) @(($cx - $halfW + $len / 2), ($h / 2), $wall.pos[2]) $wallColor $wallMat))
            [void]$parts.Add((Part ($wallName + "B") @($len, $h, $t) @(($cx + $halfW - $len / 2), ($h / 2), $wall.pos[2]) $wallColor $wallMat))
            if ($style -ne "wreck") {
                [void]$parts.Add((Part ($wallName + "Top") @($gap, 3, $t) @($cx, ($h - 1.5), $wall.pos[2]) $wallColor $wallMat))
            }
        }
    }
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

function Sea() {
    return @(
        (Part "Sea" @(1400, 1, 1400) @(0, -3.5, 0) $SEA $MAT_GLASS @{ Transparency = 0.25 })
        (Part "SeaFloor" @(1400, 1, 1400) @(0, -7, 0) $SEA_DEEP $MAT_NEON)
    )
}

function Harbor() {
    return @(
        (Part "Pier" @(10, 1, 34) @(0, 0.5, -122) $WOOD $MAT_PLANKS)
        (Part "PostA" @(1, 6, 1) @(-5, -1, -137) $WOOD_DARK $MAT_WOOD)
        (Part "PostB" @(1, 6, 1) @(5, -1, -137) $WOOD_DARK $MAT_WOOD)
    )
}

function Boat($lantern) {
    return @(
        (Part "Hull" @(6, 2.4, 14) @(9, -1.6, -128) $WOOD_DARK $MAT_PLANKS)
        (Part "Seat" @(6, 0.4, 1.4) @(9, -0.3, -128) $WOOD $MAT_WOOD)
        (Part "Mast" @(0.6, 8, 0.6) @(9, 3, -124) $WOOD $MAT_WOOD)
        (Part "Lantern" @(1, 1, 1) @(9, 7.5, -124) $lantern $MAT_NEON @{ CanCollide = $false } @((PointLight $lantern 20 1.5)))
    )
}

# Lanterns zigzag along the route from $fromZ to $toZ, alternating two colours.
function Lanterns($fromZ, $toZ, $colorA, $colorB, $baseY = 0) {
    $list = New-Object System.Collections.ArrayList
    $i = 0
    for ($z = $fromZ; $z -le $toZ; $z += 25) {
        $x = if ($i % 2 -eq 0) { -6 } else { 6 }
        $rgb = if ($i % 2 -eq 0) { $colorA } else { $colorB }
        [void]$list.Add((Model "Lantern$($i + 1)" @(
            (Part "Post" @(0.6, 6, 0.6) @($x, ($baseY + 3), $z) $WOOD_DARK $MAT_WOOD)
            (Part "LanternGlow" @(1.4, 1.4, 1.4) @($x, ($baseY + 6.6), $z) $rgb $MAT_NEON @{ CanCollide = $false } @((PointLight $rgb 22 1.6)))
        )))
        $i++
    }
    return $list
}

function Write-Map($number, $children) {
    $map = [ordered]@{ ClassName = "Model"; Children = $children }
    $json = $map | ConvertTo-Json -Depth 40
    $file = Join-Path $outDir "Stage$number.model.json"
    [System.IO.File]::WriteAllText($file, $json + "`n", (New-Object System.Text.UTF8Encoding $false))
    Write-Output "wrote src/world/StoryMaps/Stage$number.model.json"
}

# ---------------------------------------------------------------------------------------------
# Stage 1: Krabbeneiland (tutorial). Sandy island, three huts, the last house in the north.
function Stage1() {
    $island = @(
        (Part "Sand" @(150, 4, 300) @(0, -2, 45) $SAND $MAT_SAND)
        (Part "Grass" @(110, 0.2, 210) @(0, 0.1, 75) $GRASS $MAT_GRASS)
        (Part "Path" @(8, 0.2, 270) @(0, 0.25, 50) $DIRT $MAT_GROUND)
        (Part "RockA" @(8, 5, 7) @(-45, 2.5, -40) $STONE $MAT_SLATE)
        (Part "RockB" @(10, 6, 8) @(48, 3, 20) $STONE $MAT_SLATE)
        (Part "RockC" @(6, 4, 6) @(-50, 2, 120) $STONE $MAT_SLATE)
        (Part "RockD" @(9, 5, 9) @(45, 2.5, 150) $STONE $MAT_SLATE)
    ) + (Sea)
    $buildings = @(
        (Building "Hut1" 28 (-20) 16 16 "west" "Note")
        (Building "Hut2" (-28) 40 16 16 "east" "Note")
        (Building "Hut3" 28 100 16 16 "west" "Note")
        (Building "LastHouse" 0 165 24 20 "south" "DiaryPage")
    )
    $zones = @(
        (Zone "Zone1" (-55) @(@(-25, -20), @(25, -15), @(0, -5)))
        (Zone "Zone2" 5 @(@(-30, 45), @(30, 40), @(0, 60)))
        (Zone "Zone3" 65 @(@(-30, 105), @(30, 110), @(0, 125)))
        (Zone "Zone4" 128 @(@(-22, 185), @(22, 185), @(0, 190)))
    )
    return @(
        (Model "Island" $island)
        (Model "Harbor" (Harbor))
        (Model "Boat" (Boat $WARM))
        (Model "Lanterns" (Lanterns (-95) 170 $WARM $TURQ))
        (Model "Buildings" $buildings)
        (Model "Zones" $zones)
        (Hidden "StartSpawn" @(6, 1, 6) @(0, 2, -112))
    )
}

# Stage 2: Meeuwenrots. A bare rock with tall cliffs and sea stacks (gulls come from above),
# fishermen's sheds and a radio hut at the top.
function Stage2() {
    $island = New-Object System.Collections.ArrayList
    foreach ($p in @(
        (Part "Rock" @(150, 4, 300) @(0, -2, 45) $ROCK $MAT_ROCK)
        (Part "Moss" @(90, 0.2, 180) @(0, 0.1, 80) $GRASS $MAT_GRASS)
        (Part "Path" @(8, 0.2, 270) @(0, 0.25, 50) $DIRT $MAT_GROUND)
    )) { [void]$island.Add($p) }
    # Cliffs along both sides and loose sea stacks (gull perches).
    $cliffs = @(
        @(-68, -60, 14, 26, 40), @(68, -30, 14, 30, 50), @(-70, 40, 12, 34, 45), @(70, 80, 12, 28, 40),
        @(-66, 130, 16, 32, 50), @(66, 170, 16, 36, 40), @(-40, -85, 8, 14, 8), @(42, 10, 9, 18, 9),
        @(-45, 95, 9, 22, 9), @(40, 140, 8, 16, 8)
    )
    $n = 1
    foreach ($c in $cliffs) {
        [void]$island.Add((Part "Cliff$n" @($c[2], $c[3], $c[4]) @($c[0], ($c[3] / 2), $c[1]) $ROCK $MAT_ROCK))
        [void]$island.Add((Part "Nest$n" @(3, 0.8, 3) @($c[0], ($c[3] + 0.4), $c[1]) $WOOD $MAT_WOOD))
        $n++
    }
    foreach ($p in (Sea)) { [void]$island.Add($p) }
    $buildings = @(
        (Building "Shed1" 26 (-25) 14 14 "west" "Note" "shack")
        (Building "Shed2" (-26) 45 14 14 "east" "Note" "shack")
        (Building "Watchpost" 26 105 14 14 "west" "Note")
        (Building "LastHouse" 0 165 20 18 "south" "RadioPart")
    )
    $zones = @(
        (Zone "Zone1" (-55) @(@(-30, -25), @(30, -20), @(-40, -10), @(40, -5)))
        (Zone "Zone2" 5 @(@(-35, 45), @(35, 40), @(0, 65)))
        (Zone "Zone3" 65 @(@(-35, 105), @(35, 110), @(0, 125)))
        (Zone "Zone4" 128 @(@(-25, 185), @(25, 185), @(0, 192)))
    )
    return @(
        (Model "Island" $island)
        (Model "Harbor" (Harbor))
        (Model "Boat" (Boat $WARM))
        (Model "Lanterns" (Lanterns (-95) 170 $WARM $TURQ))
        (Model "Buildings" $buildings)
        (Model "Zones" $zones)
        (Hidden "StartSpawn" @(6, 1, 6) @(0, 2, -112))
    )
}

# Stage 3: Mangrovemoeras. A mud flat under shallow water (slows everyone), a plank walkway up
# the middle with side walkways to huts on little islets, mangrove trees around.
function Stage3() {
    $island = New-Object System.Collections.ArrayList
    # Mud is the real ground, 1.2 studs under the water surface.
    [void]$island.Add((Part "Mud" @(150, 4, 300) @(0, -3.2, 45) $MUD $MAT_MUD))
    [void]$island.Add((Part "Walkway" @(6, 0.6, 280) @(0, 0.2, 45) $WOOD $MAT_PLANKS))
    $islets = @(@(26, -20), @(-26, 40), @(26, 100), @(0, 165))
    $n = 1
    foreach ($i in $islets) {
        $w = if ($n -eq 4) { 34 } else { 24 }
        [void]$island.Add((Part "Islet$n" @($w, 2, $w) @($i[0], -0.9, $i[1]) $GRASS $MAT_GRASS))
        if ($n -lt 4) {
            # A side walkway from the main walkway to the islet.
            $len = [math]::Abs($i[0]) - 3
            $mid = if ($i[0] -gt 0) { 3 + $len / 2 } else { -3 - $len / 2 }
            [void]$island.Add((Part "SideWalk$n" @($len, 0.6, 5) @($mid, 0.2, $i[1]) $WOOD $MAT_PLANKS))
        }
        $n++
    }
    # Mangrove trees: a trunk on roots and a flat canopy.
    $trees = @(@(-40, -70), @(40, -55), @(-50, 0), @(50, 30), @(-45, 75), @(48, 70), @(-38, 125), @(45, 135), @(-20, -40), @(18, 55), @(-15, 110))
    $n = 1
    foreach ($t in $trees) {
        [void]$island.Add((Part "Trunk$n" @(1.6, 12, 1.6) @($t[0], 5, $t[1]) $DEAD_WOOD $MAT_WOOD))
        [void]$island.Add((Part "Canopy$n" @(12, 3, 12) @($t[0], 12, $t[1]) $LEAVES $MAT_GRASS))
        $n++
    }
    foreach ($p in (Sea)) { [void]$island.Add($p) }
    # The water: no collision and no raycasts (enemies walk on the mud under it). WaterService checks
    # who stands inside its box; the walkways and islets stand above it.
    $water = @(
        (Part "SwampWater" @(150, 1.2, 290) @(0, -0.6, 45) $SWAMP_WATER $MAT_GLASS @{ Transparency = 0.35; CanCollide = $false; CanQuery = $false; CanTouch = $false; Attributes = @{ SlowWater = $true } })
    )
    $buildings = @(
        (Building "Hut1" 26 (-20) 14 14 "west" "Note" "shack")
        (Building "Hut2" (-26) 40 14 14 "east" "Note" "shack")
        (Building "Hut3" 26 100 14 14 "west" "Note" "shack")
        (Building "LastHouse" 0 165 22 18 "south" "Map")
    )
    $zones = @(
        (Zone "Zone1" (-55) @(@(-30, -25), @(30, -20), @(-20, -5)))
        (Zone "Zone2" 5 @(@(-35, 45), @(35, 40), @(10, 65)))
        (Zone "Zone3" 65 @(@(-35, 105), @(35, 110), @(-10, 125)))
        (Zone "Zone4" 128 @(@(-30, 185), @(30, 185), @(0, 192)))
    )
    return @(
        (Model "Island" $island)
        (Model "Water" $water)
        (Model "Harbor" (Harbor))
        (Model "Boat" (Boat $WARM))
        (Model "Lanterns" (Lanterns (-95) 170 (@(200, 255, 140)) $WARM (-1.2)))
        (Model "Buildings" $buildings)
        (Model "Zones" $zones)
        (Hidden "StartSpawn" @(6, 1, 6) @(0, 2, -112))
    )
}

# Stage 4: Scheepswrakbaai. A long beach full of stranded ships: you search the wrecks; the
# biggest wreck in the north holds the captain's log.
function Stage4() {
    $island = New-Object System.Collections.ArrayList
    foreach ($p in @(
        (Part "Sand" @(160, 4, 300) @(0, -2, 45) $SAND $MAT_SAND)
        (Part "Path" @(8, 0.2, 270) @(0, 0.25, 50) $DIRT $MAT_GROUND)
    )) { [void]$island.Add($p) }
    # Debris: barrels, crates, broken planks, a few rocks.
    $debris = @(@(-40, -70), @(35, -60), @(-15, -10), @(45, 20), @(-50, 70), @(15, 75), @(-35, 130), @(50, 140), @(-10, 120))
    $n = 1
    foreach ($d in $debris) {
        [void]$island.Add((Part "Barrel$n" @(2, 3, 2) @($d[0], 1.5, $d[1]) $WOOD $MAT_WOOD))
        [void]$island.Add((Part "Crate$n" @(3, 3, 3) @(($d[0] + 3), 1.5, ($d[1] + 2)) $CRATE $MAT_PLANKS))
        [void]$island.Add((Part "Plank$n" @(7, 0.4, 1.2) @(($d[0] - 3), 0.3, ($d[1] - 3)) $WRECK_WOOD $MAT_PLANKS))
        $n++
    }
    foreach ($p in (Sea)) { [void]$island.Add($p) }
    $buildings = @(
        (Building "Wreck1" 28 (-20) 12 22 "west" "Note" "wreck")
        (Building "Wreck2" (-28) 40 12 22 "east" "Note" "wreck")
        (Building "Wreck3" 28 100 12 22 "west" "Note" "wreck")
        (Building "LastHouse" 0 168 16 30 "south" "Logbook" "wreck")
    )
    $zones = @(
        (Zone "Zone1" (-55) @(@(-30, -25), @(30, -20), @(0, -5)))
        (Zone "Zone2" 5 @(@(-35, 45), @(35, 40), @(0, 60)))
        (Zone "Zone3" 65 @(@(-35, 105), @(35, 110), @(0, 125)))
        (Zone "Zone4" 128 @(@(-28, 190), @(28, 190), @(0, 195)))
    )
    return @(
        (Model "Island" $island)
        (Model "Harbor" (Harbor))
        (Model "Boat" (Boat $WARM))
        (Model "Lanterns" (Lanterns (-95) 145 $WARM $TURQ))
        (Model "Buildings" $buildings)
        (Model "Zones" $zones)
        (Hidden "StartSpawn" @(6, 1, 6) @(0, 2, -112))
    )
}

# Stage 5: Spookschipkust. A grey coast with dead trees and graves; the route ends at an open
# plaza (the boss fight with De Spookkapitein) in front of a ghost ship, the last building.
function Stage5() {
    $island = New-Object System.Collections.ArrayList
    foreach ($p in @(
        (Part "Sand" @(160, 4, 360) @(0, -2, 75) $GHOST_SAND $MAT_SAND)
        (Part "Path" @(8, 0.2, 250) @(0, 0.25, 15) $DIRT $MAT_GROUND)
        (Part "Plaza" @(70, 0.2, 60) @(0, 0.25, 165) $STONE $MAT_SLATE)
    )) { [void]$island.Add($p) }
    $trees = @(@(-40, -70), @(38, -40), @(-48, 10), @(45, 50), @(-42, 90), @(50, 110), @(-55, 150), @(55, 175))
    $n = 1
    foreach ($t in $trees) {
        [void]$island.Add((Part "DeadTree$n" @(1.4, 12, 1.4) @($t[0], 6, $t[1]) $DEAD_WOOD $MAT_WOOD))
        [void]$island.Add((Part "Branch$n" @(6, 0.8, 0.8) @(($t[0] + 2), 10, $t[1]) $DEAD_WOOD $MAT_WOOD))
        $n++
    }
    $graves = @(@(-20, -30), @(-24, -26), @(20, 20), @(24, 26), @(-22, 80), @(-26, 86), @(22, 120))
    $n = 1
    foreach ($g in $graves) {
        [void]$island.Add((Part "Grave$n" @(2, 3, 0.6) @($g[0], 1.5, $g[1]) $STONE $MAT_SLATE))
        $n++
    }
    foreach ($p in (Sea)) { [void]$island.Add($p) }
    $buildings = @(
        (Building "Shack1" 28 (-20) 14 14 "west" "Note" "shack")
        (Building "Shack2" (-28) 40 14 14 "east" "Note" "shack")
        (Building "Chapel" 28 100 16 18 "west" "Note")
        (Building "LastHouse" 0 215 16 32 "south" "Bottle" "wreck")
    )
    $zones = @(
        (Zone "Zone1" (-55) @(@(-30, -25), @(30, -20), @(0, -5)))
        (Zone "Zone2" 5 @(@(-35, 45), @(35, 40), @(0, 60)))
        (Zone "Zone3" 65 @(@(-35, 105), @(35, 110), @(0, 125)))
        # The boss fight: the boss comes from the far end of the plaza, its crew from the sides.
        (Zone "Zone4" 130 @(@(0, 185), @(-28, 175), @(28, 175), @(-20, 190), @(20, 190)))
    )
    return @(
        (Model "Island" $island)
        (Model "Harbor" (Harbor))
        (Model "Boat" (Boat $GHOST_GREEN))
        (Model "Lanterns" (Lanterns (-95) 195 $GHOST_GREEN $WARM))
        (Model "Buildings" $buildings)
        (Model "Zones" $zones)
        (Hidden "StartSpawn" @(6, 1, 6) @(0, 2, -112))
    )
}

$stages = @{ 1 = ${function:Stage1}; 2 = ${function:Stage2}; 3 = ${function:Stage3}; 4 = ${function:Stage4}; 5 = ${function:Stage5} }
foreach ($number in ($stages.Keys | Sort-Object)) {
    if ($Stage -eq 0 -or $Stage -eq $number) {
        Write-Map $number (& $stages[$number])
    }
}
