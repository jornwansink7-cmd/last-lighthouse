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
$IRON = @(75, 75, 80)
$ORE = @(255, 190, 90)
$SNOW_WHITE = @(225, 232, 240)
$ICE_BLUE = @(160, 210, 235)
$JUNGLE_GREEN = @(60, 110, 55)
$CRACKED = @(125, 115, 100)
$GOLD = @(255, 200, 60)
$CORAL = @(255, 110, 150)
$LAGOON = @(60, 200, 230)
$ASPHALT_GREY = @(55, 55, 60)
$BRICK_RED = @(120, 70, 60)
$FOREST_FLOOR = @(55, 45, 70)
$STEM = @(220, 210, 190)
$CAP = @(170, 60, 200)
$POISON = @(120, 255, 90)
$HEATH = @(90, 85, 70)
$BASALT = @(40, 35, 38)
$ASH = @(80, 75, 75)
$LAVA = @(255, 110, 30)
$MIST_GRASS = @(70, 85, 80)
$CONCRETE = @(110, 112, 118)
$CONTAINER_RED = @(140, 50, 40)
$CONTAINER_BLUE = @(40, 70, 120)
$CONTAINER_GREEN = @(50, 100, 70)
$CRANE = @(200, 150, 40)

$MAT_SAND = 1296
$MAT_GRASS = 1280
$MAT_GROUND = 1360
$MAT_GLASS = 1568
$MAT_NEON = 288
$MAT_WOOD = 512
$MAT_PLANKS = 528
$MAT_SLATE = 800
$MAT_SMOOTH = 272
$MAT_ROCK = 896
$MAT_MUD = 1344
$MAT_ICE = 1536
$MAT_GLACIER = 1552
$MAT_SNOW = 1328
$MAT_BRICK = 848
$MAT_COBBLE = 880
$MAT_METAL = 1088
$MAT_ASPHALT = 1376
$MAT_CONCRETE = 816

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

# Lanterns zigzag along the route from $fromZ to $toZ, alternating two colours. $skip: list of
# @(fromZ, toZ) stretches without lanterns (dark tunnels).
function Lanterns($fromZ, $toZ, $colorA, $colorB, $baseY = 0, $skip = @()) {
    $list = New-Object System.Collections.ArrayList
    $i = 0
    for ($z = $fromZ; $z -le $toZ; $z += 25) {
        $skipped = $false
        foreach ($s in $skip) { if ($z -ge $s[0] -and $z -le $s[1]) { $skipped = $true } }
        if ($skipped) { continue }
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

# Stage 6: Mijneneiland. A rocky island; the route runs through two dark mine tunnels without
# lanterns (the flashlight on your weapon lights them, Config/StoryStages dark = true).
function Tunnel($name, $fromZ, $toZ) {
    $len = $toZ - $fromZ; $mid = ($fromZ + $toZ) / 2
    $parts = New-Object System.Collections.ArrayList
    [void]$parts.Add((Part "WallWest" @(2, 10, $len) @(-8, 5, $mid) $ROCK $MAT_ROCK))
    [void]$parts.Add((Part "WallEast" @(2, 10, $len) @(8, 5, $mid) $ROCK $MAT_ROCK))
    [void]$parts.Add((Part "Roof" @(18, 2, $len) @(0, 11, $mid) $ROCK $MAT_ROCK))
    [void]$parts.Add((Part "RailWest" @(0.4, 0.3, $len) @(-1.2, 0.4, $mid) $IRON $MAT_METAL))
    [void]$parts.Add((Part "RailEast" @(0.4, 0.3, $len) @(1.2, 0.4, $mid) $IRON $MAT_METAL))
    $n = 1
    for ($z = $fromZ + 5; $z -lt $toZ; $z += 10) {
        [void]$parts.Add((Part "BeamWest$n" @(1, 10, 1) @(-6.5, 5, $z) $WOOD_DARK $MAT_WOOD))
        [void]$parts.Add((Part "BeamEast$n" @(1, 10, 1) @(6.5, 5, $z) $WOOD_DARK $MAT_WOOD))
        [void]$parts.Add((Part "BeamTop$n" @(14, 1, 1) @(0, 9.5, $z) $WOOD_DARK $MAT_WOOD))
        $n++
    }
    [void]$parts.Add((Part "Minecart" @(3, 2.5, 4) @(0, 1.5, ($mid + 6)) $IRON $MAT_METAL))
    return Model $name $parts
}

function Stage6() {
    $island = New-Object System.Collections.ArrayList
    foreach ($p in @(
        (Part "Rock" @(150, 4, 300) @(0, -2, 45) $ROCK $MAT_ROCK)
        (Part "Gravel" @(100, 0.2, 200) @(0, 0.1, 70) $DIRT $MAT_GROUND)
    )) { [void]$island.Add($p) }
    $piles = @(@(-45, -60), @(40, -30), @(-50, 20), @(48, 60), @(-40, 100), @(45, 140))
    $n = 1
    foreach ($p in $piles) {
        [void]$island.Add((Part "OrePile$n" @(8, 4, 8) @($p[0], 2, $p[1]) $STONE $MAT_ROCK))
        [void]$island.Add((Part "Ore$n" @(2, 2, 2) @(($p[0] + 2), 4.5, $p[1]) $ORE $MAT_NEON))
        $n++
    }
    foreach ($p in (Sea)) { [void]$island.Add($p) }
    $buildings = @(
        (Building "Hut1" 28 20 14 14 "west" "Note" "shack")
        (Building "Hut2" (-28) 60 14 14 "east" "Note" "shack")
        (Building "Hut3" 28 90 14 14 "west" "Note" "shack")
        (Building "LastHouse" 0 170 22 18 "south" "MineMap")
    )
    $zones = @(
        (Zone "Zone1" (-55) @(@(0, -30), @(-2, -15), @(2, -5)))
        (Zone "Zone2" 5 @(@(-30, 45), @(30, 40), @(0, 60)))
        (Zone "Zone3" 65 @(@(-30, 100), @(0, 120), @(0, 135)))
        (Zone "Zone4" 128 @(@(-22, 188), @(22, 188), @(0, 195)))
    )
    return @(
        (Model "Island" $island)
        (Model "Tunnels" @((Tunnel "TunnelA" (-45) (-5)), (Tunnel "TunnelB" 105 150)))
        (Model "Harbor" (Harbor))
        (Model "Boat" (Boat $WARM))
        (Model "Lanterns" (Lanterns (-95) 170 $WARM $WARM 0 @(@(-45, -5), @(105, 150))))
        (Model "Buildings" $buildings)
        (Model "Zones" $zones)
        (Hidden "StartSpawn" @(6, 1, 6) @(0, 2, -112))
    )
}

# Stage 7: IJsschots. A snowy floe; two stretches of the route are bare ice (material Ice: players
# slide on it, story/client/IceController). Icebergs around, igloo-like huts.
function Stage7() {
    $island = New-Object System.Collections.ArrayList
    foreach ($p in @(
        (Part "Snow" @(150, 4, 300) @(0, -2, 45) $SNOW_WHITE $MAT_SNOW)
        (Part "IceSheet1" @(70, 0.4, 55) @(0, 0.2, (-35)) $ICE_BLUE $MAT_ICE)
        (Part "IceSheet2" @(70, 0.4, 55) @(0, 0.2, 75) $ICE_BLUE $MAT_ICE)
        (Part "IceSheet3" @(50, 0.4, 30) @(0, 0.2, 140) $ICE_BLUE $MAT_ICE)
    )) { [void]$island.Add($p) }
    $bergs = @(@(-90, -60, 20, 30), @(95, 0, 24, 36), @(-95, 90, 18, 26), @(92, 150, 22, 30), @(-50, -90, 8, 8), @(52, 40, 9, 10), @(-48, 125, 8, 9))
    $n = 1
    foreach ($b in $bergs) {
        [void]$island.Add((Part "Iceberg$n" @($b[2], $b[3], $b[2]) @($b[0], ($b[3] / 2 - 2), $b[1]) $ICE_BLUE $MAT_GLACIER))
        $n++
    }
    foreach ($p in (Sea)) { [void]$island.Add($p) }
    $buildings = @(
        (Building "Hut1" 28 (-20) 14 14 "west" "Note" "shack")
        (Building "Hut2" (-28) 40 14 14 "east" "Note" "shack")
        (Building "Hut3" 28 100 14 14 "west" "Note" "shack")
        (Building "LastHouse" 0 170 22 18 "south" "FrozenDiary")
    )
    $zones = @(
        (Zone "Zone1" (-55) @(@(-30, -25), @(30, -20), @(0, -5)))
        (Zone "Zone2" 5 @(@(-35, 45), @(35, 40), @(0, 70)))
        (Zone "Zone3" 65 @(@(-35, 105), @(35, 110), @(0, 125)))
        (Zone "Zone4" 128 @(@(-25, 188), @(25, 188), @(0, 195)))
    )
    return @(
        (Model "Island" $island)
        (Model "Harbor" (Harbor))
        (Model "Boat" (Boat $WARM))
        (Model "Lanterns" (Lanterns (-95) 170 (@(170, 230, 255)) $WARM))
        (Model "Buildings" $buildings)
        (Model "Zones" $zones)
        (Hidden "StartSpawn" @(6, 1, 6) @(0, 2, -112))
    )
}

# Stage 8: Pirateneiland. A jungle island with palms and pirate huts; the last building is a fort.
# Off the route, against a rock, is a treasure room behind a cracked wall (Treasure.CrackedWall:
# shooting it opens the room, StoryMatchService gives everyone treasure coins).
function Stage8() {
    $island = New-Object System.Collections.ArrayList
    foreach ($p in @(
        (Part "Sand" @(160, 4, 300) @(0, -2, 45) $SAND $MAT_SAND)
        (Part "Jungle" @(120, 0.2, 200) @(0, 0.1, 75) $JUNGLE_GREEN $MAT_GRASS)
        (Part "Path" @(8, 0.2, 270) @(0, 0.25, 50) $DIRT $MAT_GROUND)
    )) { [void]$island.Add($p) }
    $palms = @(@(-40, -70), @(42, -50), @(-20, -10), @(48, 15), @(-45, 35), @(18, 60), @(45, 80), @(-25, 115), @(40, 135), @(-50, 150))
    $n = 1
    foreach ($t in $palms) {
        [void]$island.Add((Part "PalmTrunk$n" @(1.4, 14, 1.4) @($t[0], 7, $t[1]) $WOOD $MAT_WOOD))
        [void]$island.Add((Part "PalmLeaves$n" @(10, 1, 10) @($t[0], 14.5, $t[1]) $LEAVES $MAT_GRASS))
        $n++
    }
    foreach ($p in (Sea)) { [void]$island.Add($p) }
    # The treasure rock (west, between zone 3 and 4) with a room inside, open to the east.
    $treasure = @(
        (Part "RockBack" @(2, 12, 18) @(-71, 6, 100) $ROCK $MAT_ROCK)
        (Part "RockSouth" @(16, 12, 2) @(-62, 6, 92) $ROCK $MAT_ROCK)
        (Part "RockNorth" @(16, 12, 2) @(-62, 6, 108) $ROCK $MAT_ROCK)
        (Part "RockRoof" @(18, 2, 18) @(-62, 13, 100) $ROCK $MAT_ROCK)
        (Part "CrackedWall" @(2, 12, 14) @(-53, 6, 100) $CRACKED $MAT_COBBLE @{ Attributes = @{ ShootTarget = $true } })
        (Part "Chest" @(4, 3, 3) @(-66, 1.5, 100) $GOLD $MAT_WOOD @{} @((PointLight $GOLD 18 2)))
        (Part "GoldPile" @(6, 1, 5) @(-64, 0.5, 96) $GOLD $MAT_NEON)
    )
    $buildings = @(
        (Building "Hut1" 28 (-20) 14 14 "west" "Note" "shack")
        (Building "Hut2" (-28) 40 14 14 "east" "Note" "shack")
        (Building "Tavern" 28 100 16 16 "west" "Note")
        (Building "LastHouse" 0 170 26 20 "south" "TreasureMap")
    )
    $zones = @(
        (Zone "Zone1" (-55) @(@(-30, -25), @(30, -20), @(0, -5)))
        (Zone "Zone2" 5 @(@(-35, 45), @(35, 40), @(0, 60)))
        (Zone "Zone3" 65 @(@(-35, 105), @(35, 110), @(0, 125)))
        (Zone "Zone4" 128 @(@(-25, 190), @(25, 190), @(0, 195)))
    )
    return @(
        (Model "Island" $island)
        (Model "Treasure" $treasure)
        (Model "Harbor" (Harbor))
        (Model "Boat" (Boat $WARM))
        (Model "Lanterns" (Lanterns (-95) 170 $WARM (@(150, 255, 120))))
        (Model "Buildings" $buildings)
        (Model "Zones" $zones)
        (Hidden "StartSpawn" @(6, 1, 6) @(0, 2, -112))
    )
}

# Stage 9: Kwallenlagune. Sandbanks with three shallow lagoon crossings; the water in them is
# electric (ElectricWater: every few seconds it flickers, then shocks players standing in it).
function Stage9() {
    $island = New-Object System.Collections.ArrayList
    foreach ($p in @(
        (Part "Sand" @(160, 4, 300) @(0, -2, 45) $SAND $MAT_SAND)
        (Part "Path" @(8, 0.2, 270) @(0, 0.25, 50) $DIRT $MAT_GROUND)
    )) { [void]$island.Add($p) }
    $corals = @(@(-45, -70), @(40, -45), @(-50, 20), @(45, 55), @(-40, 95), @(50, 125), @(-55, 150))
    $n = 1
    foreach ($c in $corals) {
        [void]$island.Add((Part "Coral$n" @(3, 5, 3) @($c[0], 2.5, $c[1]) $CORAL $MAT_NEON))
        $n++
    }
    foreach ($p in (Sea)) { [void]$island.Add($p) }
    # The water lies on the sand (no collision, no raycasts): walking through it is the only way on.
    $electric = @(
        (Part "Crossing1" @(160, 1.2, 22) @(0, 0.3, (-25)) $LAGOON $MAT_GLASS @{ Transparency = 0.3; CanCollide = $false; CanQuery = $false; CanTouch = $false; Attributes = @{ ElectricWater = $true } })
        (Part "Crossing2" @(160, 1.2, 22) @(0, 0.3, 45) $LAGOON $MAT_GLASS @{ Transparency = 0.3; CanCollide = $false; CanQuery = $false; CanTouch = $false; Attributes = @{ ElectricWater = $true } })
        (Part "Crossing3" @(160, 1.2, 22) @(0, 0.3, 112) $LAGOON $MAT_GLASS @{ Transparency = 0.3; CanCollide = $false; CanQuery = $false; CanTouch = $false; Attributes = @{ ElectricWater = $true } })
    )
    $buildings = @(
        (Building "Hut1" 28 (-55) 14 14 "west" "Note" "shack")
        (Building "Hut2" (-28) 15 14 14 "east" "Note" "shack")
        (Building "Hut3" 28 80 14 14 "west" "Note" "shack")
        (Building "LastHouse" 0 165 22 18 "south" "RadioMessage")
    )
    $zones = @(
        (Zone "Zone1" (-55) @(@(-30, -15), @(30, -10), @(0, -5)))
        (Zone "Zone2" 5 @(@(-35, 55), @(35, 60), @(0, 65)))
        (Zone "Zone3" 65 @(@(-35, 100), @(35, 105), @(0, 125)))
        (Zone "Zone4" 128 @(@(-25, 185), @(25, 185), @(0, 192)))
    )
    return @(
        (Model "Island" $island)
        (Model "ElectricWater" $electric)
        (Model "Harbor" (Harbor))
        (Model "Boat" (Boat $WARM))
        (Model "Lanterns" (Lanterns (-95) 170 $TURQ $WARM))
        (Model "Buildings" $buildings)
        (Model "Zones" $zones)
        (Hidden "StartSpawn" @(6, 1, 6) @(0, 2, -112))
    )
}

# Stage 10: Vervallen havenstad. Streets between rows of ruined houses; the route ends at a square
# (the boss fight with De Rioolreus) in front of the town hall, the last building.
function Stage10() {
    $island = New-Object System.Collections.ArrayList
    foreach ($p in @(
        (Part "Ground" @(160, 4, 360) @(0, -2, 75) $STONE $MAT_COBBLE)
        (Part "Street" @(14, 0.2, 250) @(0, 0.1, 15) $ASPHALT_GREY $MAT_ASPHALT)
        (Part "Square" @(70, 0.2, 60) @(0, 0.1, 165) $STONE $MAT_SLATE)
    )) { [void]$island.Add($p) }
    # Rows of closed, ruined houses along the street (not enterable), with gaps to the side buildings.
    $rows = @(@(-60, -20), @(-5, 20), @(55, 75), @(85, 120))
    $n = 1
    foreach ($r in $rows) {
        foreach ($side in @(-1, 1)) {
            $h = 10 + ($n % 3) * 4
            [void]$island.Add((Part "Ruin$n" @(12, $h, ($r[1] - $r[0])) @(($side * 50), ($h / 2), (($r[0] + $r[1]) / 2)) $BRICK_RED $MAT_BRICK))
            $n++
        }
    }
    $wrecks = @(@(-12, -40), @(14, 10), @(-14, 60), @(12, 110))
    $n = 1
    foreach ($w in $wrecks) {
        [void]$island.Add((Part "CarWreck$n" @(4, 3, 8) @($w[0], 1.5, $w[1]) $IRON $MAT_METAL))
        $n++
    }
    foreach ($p in (Sea)) { [void]$island.Add($p) }
    $buildings = @(
        (Building "Shop" 28 (-30) 14 14 "west" "Note")
        (Building "Pharmacy" (-28) 40 14 14 "east" "Note")
        (Building "PostOffice" 28 95 14 14 "west" "Note")
        (Building "LastHouse" 0 215 26 22 "south" "Signal")
    )
    $zones = @(
        (Zone "Zone1" (-55) @(@(-20, -25), @(20, -20), @(0, -5)))
        (Zone "Zone2" 5 @(@(-25, 45), @(25, 40), @(0, 60)))
        (Zone "Zone3" 65 @(@(-25, 105), @(25, 110), @(0, 125)))
        (Zone "Zone4" 130 @(@(0, 185), @(-28, 175), @(28, 175), @(-20, 190), @(20, 190)))
    )
    return @(
        (Model "Island" $island)
        (Model "Harbor" (Harbor))
        (Model "Boat" (Boat $WARM))
        (Model "Lanterns" (Lanterns (-95) 195 $WARM (@(255, 120, 80))))
        (Model "Buildings" $buildings)
        (Model "Zones" $zones)
        (Hidden "StartSpawn" @(6, 1, 6) @(0, 2, -112))
    )
}

# Stage 11: Paddenstoelenwoud. A dark forest of giant mushrooms; green poison clouds hang over the
# route (PoisonClouds.*: standing in one hurts players a little every second, story/server/HazardService).
function Stage11() {
    $island = New-Object System.Collections.ArrayList
    foreach ($p in @(
        (Part "Ground" @(150, 4, 300) @(0, -2, 45) $FOREST_FLOOR $MAT_GRASS)
        (Part "Path" @(8, 0.2, 270) @(0, 0.25, 50) $DIRT $MAT_GROUND)
    )) { [void]$island.Add($p) }
    $mushrooms = @(@(-40, -70, 14), @(38, -45, 18), @(-48, 5, 22), @(45, 35, 16), @(-20, 60, 12), @(48, 85, 20), @(-45, 120, 18), @(25, 140, 14), @(-55, 160, 24))
    $n = 1
    foreach ($m in $mushrooms) {
        [void]$island.Add((Part "Stem$n" @(2.5, $m[2], 2.5) @($m[0], ($m[2] / 2), $m[1]) $STEM $MAT_SMOOTH))
        [void]$island.Add((Part "Cap$n" @(($m[2] * 0.8), 2.5, ($m[2] * 0.8)) @($m[0], ($m[2] + 1), $m[1]) $CAP $MAT_NEON))
        $n++
    }
    foreach ($p in (Sea)) { [void]$island.Add($p) }
    $clouds = @(
        (Part "Cloud1" @(40, 8, 14) @(0, 4, (-30)) $POISON $MAT_SMOOTH @{ Transparency = 0.6; CanCollide = $false; CanQuery = $false; CanTouch = $false; CastShadow = $false; Attributes = @{ PoisonCloud = $true } })
        (Part "Cloud2" @(40, 8, 14) @(0, 4, 40) $POISON $MAT_SMOOTH @{ Transparency = 0.6; CanCollide = $false; CanQuery = $false; CanTouch = $false; CastShadow = $false; Attributes = @{ PoisonCloud = $true } })
        (Part "Cloud3" @(40, 8, 14) @(0, 4, 100) $POISON $MAT_SMOOTH @{ Transparency = 0.6; CanCollide = $false; CanQuery = $false; CanTouch = $false; CastShadow = $false; Attributes = @{ PoisonCloud = $true } })
    )
    $buildings = @(
        (Building "Hut1" 28 (-20) 14 14 "west" "Note" "shack")
        (Building "Hut2" (-28) 40 14 14 "east" "Note" "shack")
        (Building "Hut3" 28 100 14 14 "west" "Note" "shack")
        (Building "LastHouse" 0 170 22 18 "south" "Drawing")
    )
    $zones = @(
        (Zone "Zone1" (-55) @(@(-30, -25), @(30, -20), @(0, -10)))
        (Zone "Zone2" 5 @(@(-35, 45), @(35, 40), @(0, 60)))
        (Zone "Zone3" 65 @(@(-35, 105), @(35, 110), @(0, 125)))
        (Zone "Zone4" 128 @(@(-25, 188), @(25, 188), @(0, 195)))
    )
    return @(
        (Model "Island" $island)
        (Model "PoisonClouds" $clouds)
        (Model "Harbor" (Harbor))
        (Model "Boat" (Boat $WARM))
        (Model "Lanterns" (Lanterns (-95) 170 (@(200, 120, 255)) $WARM))
        (Model "Buildings" $buildings)
        (Model "Zones" $zones)
        (Hidden "StartSpawn" @(6, 1, 6) @(0, 2, -112))
    )
}

# Stage 12: Stormklif. A bare cliff top with tall rock spires; the storm (story/server/StormService)
# now and then knocks out every light in Lanterns and Boat.
function Stage12() {
    $island = New-Object System.Collections.ArrayList
    foreach ($p in @(
        (Part "Rock" @(150, 4, 300) @(0, -2, 45) $ROCK $MAT_ROCK)
        (Part "Heath" @(100, 0.2, 200) @(0, 0.1, 70) $HEATH $MAT_GRASS)
        (Part "Path" @(8, 0.2, 270) @(0, 0.25, 50) $DIRT $MAT_GROUND)
    )) { [void]$island.Add($p) }
    $spires = @(@(-55, -60, 30), @(55, -20, 40), @(-60, 40, 36), @(58, 90, 44), @(-50, 140, 32), @(50, 175, 38), @(-30, -90, 12), @(30, 60, 14))
    $n = 1
    foreach ($s in $spires) {
        [void]$island.Add((Part "Spire$n" @(10, $s[2], 10) @($s[0], ($s[2] / 2), $s[1]) $ROCK $MAT_ROCK))
        $n++
    }
    foreach ($p in (Sea)) { [void]$island.Add($p) }
    $buildings = @(
        (Building "Hut1" 28 (-20) 14 14 "west" "Note")
        (Building "Hut2" (-28) 40 14 14 "east" "Note")
        (Building "WeatherStation" 28 100 16 16 "west" "Note")
        (Building "LastHouse" 0 170 22 18 "south" "Compass")
    )
    $zones = @(
        (Zone "Zone1" (-55) @(@(-30, -25), @(30, -20), @(0, -5)))
        (Zone "Zone2" 5 @(@(-35, 45), @(35, 40), @(0, 60)))
        (Zone "Zone3" 65 @(@(-35, 105), @(35, 110), @(0, 125)))
        (Zone "Zone4" 128 @(@(-25, 188), @(25, 188), @(0, 195)))
    )
    return @(
        (Model "Island" $island)
        (Model "Harbor" (Harbor))
        (Model "Boat" (Boat $WARM))
        (Model "Lanterns" (Lanterns (-95) 170 (@(170, 200, 255)) $WARM))
        (Model "Buildings" $buildings)
        (Model "Zones" $zones)
        (Hidden "StartSpawn" @(6, 1, 6) @(0, 2, -112))
    )
}

# Stage 13: Lavakust. Black basalt with three lava streams across the route (Lava.*: standing in
# them hurts a lot, story/server/HazardService); stepping stones lead over them.
function LavaStream($name, $z) {
    return (Part $name @(160, 1, 10) @(0, (-0.3), $z) $LAVA $MAT_NEON @{ CanCollide = $false; CanQuery = $false; CanTouch = $false; Attributes = @{ Lava = $true } } @((PointLight $LAVA 24 1.5)))
}

function Stage13() {
    $island = New-Object System.Collections.ArrayList
    foreach ($p in @(
        (Part "Basalt" @(150, 4, 300) @(0, -2, 45) $BASALT $MAT_ROCK)
        (Part "Path" @(8, 0.2, 270) @(0, 0.25, 50) $ASH $MAT_GROUND)
    )) { [void]$island.Add($p) }
    # Stepping stones: three per stream, 1.2 studs above the ground (above the lava).
    $n = 1
    foreach ($z in @(-30, 40, 100)) {
        foreach ($dz in @(-3.5, 0, 3.5)) {
            [void]$island.Add((Part "Stone$n" @(4, 1.2, 2.6) @(0, 0.6, ($z + $dz)) $STONE $MAT_SLATE))
            $n++
        }
    }
    $cones = @(@(-55, -60, 18), @(58, 10, 24), @(-60, 80, 20), @(55, 140, 26))
    $n = 1
    foreach ($c in $cones) {
        [void]$island.Add((Part "Cone$n" @(16, $c[2], 16) @($c[0], ($c[2] / 2), $c[1]) $BASALT $MAT_ROCK))
        [void]$island.Add((Part "Crater$n" @(8, 1, 8) @($c[0], ($c[2] + 0.3), $c[1]) $LAVA $MAT_NEON))
        $n++
    }
    foreach ($p in (Sea)) { [void]$island.Add($p) }
    $lava = @((LavaStream "Stream1" (-30)), (LavaStream "Stream2" 40), (LavaStream "Stream3" 100))
    $buildings = @(
        (Building "Hut1" 28 (-55) 14 14 "west" "Note")
        (Building "Hut2" (-28) 10 14 14 "east" "Note")
        (Building "Hut3" 28 70 14 14 "west" "Note")
        (Building "LastHouse" 0 165 22 18 "south" "Stone")
    )
    $zones = @(
        (Zone "Zone1" (-55) @(@(-30, -15), @(30, -10), @(0, -5)))
        (Zone "Zone2" 5 @(@(-35, 55), @(35, 60), @(0, 65)))
        (Zone "Zone3" 65 @(@(-35, 115), @(35, 115), @(0, 125)))
        (Zone "Zone4" 128 @(@(-25, 185), @(25, 185), @(0, 192)))
    )
    return @(
        (Model "Island" $island)
        (Model "Lava" $lava)
        (Model "Harbor" (Harbor))
        (Model "Boat" (Boat $WARM))
        (Model "Lanterns" (Lanterns (-95) 170 $WARM (@(255, 120, 60))))
        (Model "Buildings" $buildings)
        (Model "Zones" $zones)
        (Hidden "StartSpawn" @(6, 1, 6) @(0, 2, -112))
    )
}

# Stage 14: Mistarchipel. Small islands joined by plank bridges in thick mist; mist ghosts are only
# visible in your flashlight (story/client/MistGhostController, Config/StoryStages ghosts = true).
function Stage14() {
    $island = New-Object System.Collections.ArrayList
    $islets = @(@(-95, -60, 60), @(-35, 20, 70), @(45, 100, 70), @(130, 200, 80))
    $n = 1
    foreach ($i in $islets) {
        $len = $i[1] - $i[0]
        [void]$island.Add((Part "Islet$n" @($i[2], 4, $len) @(0, -2, (($i[0] + $i[1]) / 2)) $MIST_GRASS $MAT_GRASS))
        $n++
    }
    $bridges = @(@(-60, -35), @(20, 45), @(100, 130))
    $n = 1
    foreach ($b in $bridges) {
        $len = $b[1] - $b[0]
        [void]$island.Add((Part "Bridge$n" @(8, 0.6, ($len + 2)) @(0, -0.3, (($b[0] + $b[1]) / 2)) $WOOD $MAT_PLANKS))
        [void]$island.Add((Part "RailW$n" @(0.4, 2, ($len + 2)) @(-4, 1, (($b[0] + $b[1]) / 2)) $WOOD_DARK $MAT_WOOD))
        [void]$island.Add((Part "RailE$n" @(0.4, 2, ($len + 2)) @(4, 1, (($b[0] + $b[1]) / 2)) $WOOD_DARK $MAT_WOOD))
        $n++
    }
    [void]$island.Add((Part "Path" @(6, 0.2, 290) @(0, 0.1, 50) $DIRT $MAT_GROUND))
    $stones = @(@(-25, -80), @(28, -50), @(-30, 0), @(30, 70), @(-25, 90), @(35, 150), @(-30, 185))
    $n = 1
    foreach ($s in $stones) {
        [void]$island.Add((Part "Standing$n" @(2, 7, 2) @($s[0], 3.5, $s[1]) $STONE $MAT_SLATE))
        $n++
    }
    foreach ($p in (Sea)) { [void]$island.Add($p) }
    $buildings = @(
        (Building "Hut1" 22 (-15) 14 14 "west" "Note" "shack")
        (Building "Hut2" (-22) 60 14 14 "east" "Note" "shack")
        (Building "Hut3" 22 85 14 14 "west" "Note" "shack")
        (Building "LastHouse" 0 175 22 18 "south" "Signal")
    )
    $zones = @(
        (Zone "Zone1" (-55) @(@(-20, -10), @(20, 0), @(0, 10)))
        (Zone "Zone2" 5 @(@(-25, 60), @(25, 55), @(0, 70)))
        (Zone "Zone3" 65 @(@(-25, 140), @(25, 145), @(0, 150)))
        (Zone "Zone4" 128 @(@(-25, 190), @(25, 190), @(0, 196)))
    )
    return @(
        (Model "Island" $island)
        (Model "Harbor" (Harbor))
        (Model "Boat" (Boat $WARM))
        (Model "Lanterns" (Lanterns (-95) 170 (@(200, 220, 255)) $WARM))
        (Model "Buildings" $buildings)
        (Model "Zones" $zones)
        (Hidden "StartSpawn" @(6, 1, 6) @(0, 2, -112))
    )
}

# Stage 15: De Laatste Haven. A dark harbour full of containers and cranes; the route ends at a
# quay (the boss fight with De Leviathan) in front of the shelter where the survivors hide (LastHouse).
# Survivors.Spawn* are where the rescued survivors appear (StoryMatchService).
function Stage15() {
    $island = New-Object System.Collections.ArrayList
    foreach ($p in @(
        (Part "Quay" @(160, 4, 360) @(0, -2, 75) $CONCRETE $MAT_CONCRETE)
        (Part "Road" @(12, 0.2, 250) @(0, 0.1, 15) $ASPHALT_GREY $MAT_ASPHALT)
        (Part "Plaza" @(80, 0.2, 60) @(0, 0.1, 165) $STONE $MAT_SLATE)
    )) { [void]$island.Add($p) }
    $containers = @(@(-30, -70, 1), @(-40, -20, 2), @(35, -40, 3), @(40, 20, 1), @(-35, 50, 3), @(38, 80, 2), @(-40, 110, 1), @(30, 130, 2))
    $colors = @($CONTAINER_RED, $CONTAINER_BLUE, $CONTAINER_GREEN, $CONTAINER_RED)
    $n = 1
    foreach ($c in $containers) {
        for ($h = 0; $h -lt $c[2]; $h++) {
            [void]$island.Add((Part "Container$n" @(8, 8, 20) @($c[0], (4 + $h * 8), $c[1]) $colors[($n % 4)] $MAT_METAL))
            $n++
        }
    }
    foreach ($cr in @(@(-60, 0), @(60, 100))) {
        [void]$island.Add((Part "CraneTower" @(3, 40, 3) @($cr[0], 20, $cr[1]) $CRANE $MAT_METAL))
        [void]$island.Add((Part "CraneArm" @(30, 2, 2) @(($cr[0] / 2), 39, $cr[1]) $CRANE $MAT_METAL))
    }
    foreach ($p in (Sea)) { [void]$island.Add($p) }
    $buildings = @(
        (Building "Office" 28 (-30) 14 14 "west" "Note")
        (Building "Warehouse" (-28) 40 16 16 "east" "Note")
        (Building "Canteen" 28 95 14 14 "west" "Note")
        (Building "LastHouse" 0 215 30 22 "south" "Survivors")
    )
    $survivors = @(
        (Hidden "Spawn1" @(2, 1, 2) @(-6, 1, 208))
        (Hidden "Spawn2" @(2, 1, 2) @(-3, 1, 212))
        (Hidden "Spawn3" @(2, 1, 2) @(0, 1, 208))
        (Hidden "Spawn4" @(2, 1, 2) @(3, 1, 212))
        (Hidden "Spawn5" @(2, 1, 2) @(6, 1, 208))
    )
    $zones = @(
        (Zone "Zone1" (-55) @(@(-20, -25), @(20, -20), @(0, -5)))
        (Zone "Zone2" 5 @(@(-25, 45), @(25, 40), @(0, 60)))
        (Zone "Zone3" 65 @(@(-25, 105), @(25, 110), @(0, 125)))
        (Zone "Zone4" 130 @(@(0, 185), @(-30, 175), @(30, 175), @(-20, 190), @(20, 190)))
    )
    return @(
        (Model "Island" $island)
        (Model "Harbor" (Harbor))
        (Model "Boat" (Boat $WARM))
        (Model "Lanterns" (Lanterns (-95) 195 $TURQ $WARM))
        (Model "Buildings" $buildings)
        (Model "Survivors" $survivors)
        (Model "Zones" $zones)
        (Hidden "StartSpawn" @(6, 1, 6) @(0, 2, -112))
    )
}

$stages = @{ 1 = ${function:Stage1}; 2 = ${function:Stage2}; 3 = ${function:Stage3}; 4 = ${function:Stage4}; 5 = ${function:Stage5}; 6 = ${function:Stage6}; 7 = ${function:Stage7}; 8 = ${function:Stage8}; 9 = ${function:Stage9}; 10 = ${function:Stage10}; 11 = ${function:Stage11}; 12 = ${function:Stage12}; 13 = ${function:Stage13}; 14 = ${function:Stage14}; 15 = ${function:Stage15} }
foreach ($number in ($stages.Keys | Sort-Object)) {
    if ($Stage -eq 0 -or $Stage -eq $number) {
        Write-Map $number (& $stages[$number])
    }
}
