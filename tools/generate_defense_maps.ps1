# Generates the Defense maps of locations 2-10: src/world/DefenseMaps/<LocationId>.model.json
# (Rojo puts them in ServerStorage.DefenseMaps; DefenseMatchService clones the chosen one into
# Workspace as "Map"). Location 1 (NeonLighthouse) is the hand-made src/world/Defense.model.json.
# Every map has the same playing field as location 1, so the waves, the Climber and the light beam
# work everywhere:
#   Lighthouse          copied from Defense.model.json (only recoloured): Tower, Gallery, Lamp,
#                       Door.AttackPoint (where enemies hit), ...
#   WaveBell            copied from WaveBell.model.json (players shoot the Bell to start a wave)
#   EnemySpawns         invisible parts: three far in front (z 130), two on the flanks (x +-95)
#   players spawn on the place's SpawnLocation at (0, 0.5, 0); the ground's top is at y 0.2.
# Around that each location gets its own ground, decor and special parts:
#   Lava.*              (Vulkaanvuurtoren) parts that hurt players standing in them (match/server/HazardService)
#   material Ice        (Poolvuurtoren) players slide on it (match/client/IceController)
# Grey placeholders; replace them later with voxel MeshParts but keep these names.
# Usage (from the repo root):
#   powershell -ExecutionPolicy Bypass -File tools/generate_defense_maps.ps1                     (all)
#   powershell -ExecutionPolicy Bypass -File tools/generate_defense_maps.ps1 -Location MoonBase   (one)

param([string]$Location = "")

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$world = Join-Path $root "src/world"
$outDir = Join-Path $world "DefenseMaps"
New-Item -ItemType Directory -Force $outDir | Out-Null

$HIDDEN = @(255, 80, 80)
$WARM = @(255, 200, 120)
$POST_DARK = @(50, 45, 45)
$BASALT = @(42, 36, 38)
$BASALT_LIGHT = @(70, 60, 58)
$LAVA = @(255, 110, 30)
$LAVA_DEEP = @(230, 70, 20)
$MOON_GREY = @(150, 150, 160)
$MOON_DARK = @(95, 95, 105)
$MOON_RIM = @(175, 175, 185)
$DOME_GLASS = @(170, 220, 255)
$PANEL_WHITE = @(220, 222, 228)
$EARTH_BLUE = @(60, 120, 220)
$SNOW = @(225, 232, 240)
$ICE = @(160, 210, 235)
$GLACIER = @(185, 225, 245)
$FROZEN_SEA = @(120, 170, 200)

$MAT_SMOOTH = 272
$MAT_NEON = 288
$MAT_WOOD = 512
$MAT_SLATE = 800
$MAT_BASALT = 788
$MAT_CRACKED_LAVA = 804
$MAT_ROCK = 896
$MAT_CONCRETE = 816
$MAT_METAL = 1088
$MAT_DIAMOND = 1056
$MAT_SNOW = 1328
$MAT_ICE = 1536
$MAT_GLACIER = 1552
$MAT_GLASS = 1568

$SHAPE_BALL = 0
$SHAPE_CYLINDER = 2

$IDENTITY = @(@(1, 0, 0), @(0, 1, 0), @(0, 0, 1))
# A Roblox cylinder's axis is X; this turns it upright (axis Y).
$UPRIGHT = @(@(0, -1, 0), @(1, 0, 0), @(0, 0, 1))

function Color($rgb) { return @(($rgb[0] / 255), ($rgb[1] / 255), ($rgb[2] / 255)) }

# $extra: extra properties; "Attributes" goes next to Properties, "Orientation" is the rotation.
function Part($name, $size, $position, $rgb, $material, [hashtable]$extra = @{}, $children = @()) {
    $orientation = if ($extra.ContainsKey("Orientation")) { $extra["Orientation"] } else { $IDENTITY }
    $props = [ordered]@{
        Anchored      = $true
        Size          = $size
        CFrame        = @{ CFrame = [ordered]@{ position = $position; orientation = $orientation } }
        Color         = (Color $rgb)
        Material      = @{ Enum = $material }
        TopSurface    = @{ Enum = 0 }
        BottomSurface = @{ Enum = 0 }
    }
    foreach ($key in $extra.Keys) { if ($key -ne "Attributes" -and $key -ne "Orientation") { $props[$key] = $extra[$key] } }
    $part = [ordered]@{ Name = $name; ClassName = "Part"; Properties = $props }
    if ($extra.ContainsKey("Attributes")) { $part.Attributes = $extra["Attributes"] }
    if ($children.Count -gt 0) { $part.Children = $children }
    return $part
}

function Hidden($name, $size, $position) {
    return Part $name $size $position $HIDDEN $MAT_SMOOTH @{ Transparency = 1; CanCollide = $false; CanQuery = $false; CanTouch = $false }
}

function Model($name, $children) {
    return [ordered]@{ Name = $name; ClassName = "Model"; Children = $children }
}

function PointLight($rgb, $range, $brightness) {
    return [ordered]@{ Name = "Light"; ClassName = "PointLight"; Properties = [ordered]@{ Color = (Color $rgb); Range = $range; Brightness = $brightness } }
}

# Decor that players and enemies ignore (no collision, no raycasts).
function Decor($name, $size, $position, $rgb, $material, [hashtable]$extra = @{}) {
    $all = @{ CanCollide = $false; CanQuery = $false; CanTouch = $false; CastShadow = $false }
    foreach ($key in $extra.Keys) { $all[$key] = $extra[$key] }
    return Part $name $size $position $rgb $material $all
}

# ---------------------------------------------------------------------------------------------
# The shared playing field (taken from location 1)

function Load-Json($file) {
    return Get-Content -Raw (Join-Path $world $file) | ConvertFrom-Json
}

function Set-PartColor($node, $name, $rgb) {
    if ($node.Name -eq $name -and $node.Properties) { $node.Properties.Color = (Color $rgb) }
    if ($node.Children) { foreach ($child in $node.Children) { Set-PartColor $child $name $rgb } }
}

# The lighthouse of location 1 with other colours for the tower and its stripes.
function Lighthouse($towerRgb, $stripeRgb) {
    $lighthouse = (Load-Json "Defense.model.json").Children | Where-Object { $_.Name -eq "Lighthouse" }
    Set-PartColor $lighthouse "Tower" $towerRgb
    Set-PartColor $lighthouse "StripeLow" $stripeRgb
    Set-PartColor $lighthouse "StripeHigh" $stripeRgb
    return $lighthouse
}

function WaveBell() {
    $bell = Load-Json "WaveBell.model.json"
    $bell | Add-Member -NotePropertyName Name -NotePropertyValue "WaveBell" -Force
    return $bell
}

function EnemySpawns() {
    return Model "EnemySpawns" @(
        (Model "Front" @(
            (Hidden "Spawn1" @(4, 1, 4) @(-50, 3.2, 130))
            (Hidden "Spawn2" @(4, 1, 4) @(0, 3.2, 130))
            (Hidden "Spawn3" @(4, 1, 4) @(50, 3.2, 130))
        ))
        (Model "Flanks" @(
            (Hidden "FlankLeft" @(4, 1, 4) @(-95, 3.2, 30))
            (Hidden "FlankRight" @(4, 1, 4) @(95, 3.2, 30))
        ))
    )
}

# Lantern posts; ThemeLighting colours every part named LanternGlow in the theme's colours.
function Lanterns($points, $postRgb) {
    $list = New-Object System.Collections.ArrayList
    $i = 0
    foreach ($p in $points) {
        $i++
        [void]$list.Add((Model "Lantern$i" @(
            (Part "Post" @(0.8, 7, 0.8) @($p[0], 3.7, $p[1]) $postRgb $MAT_METAL)
            (Part "LanternGlow" @(1.6, 1.6, 1.6) @($p[0], 7.6, $p[1]) $WARM $MAT_NEON @{ CanCollide = $false } @((PointLight $WARM 26 1.6)))
        )))
    }
    return , $list.ToArray()
}

$LANTERN_POINTS = @(@(-22, -6), @(22, -6), @(-38, 22), @(38, 22), @(-55, -45), @(55, -45))

# Walls around the field (x +-130, behind the lighthouse) so nobody walks off the map.
function Walls($rgb, $material, $height) {
    $y = $height / 2
    return Model "Walls" @(
        (Part "WallLeft" @(20, $height, 250) @(-132, $y, 25) $rgb $material)
        (Part "WallRight" @(20, $height, 250) @(132, $y, 25) $rgb $material)
        (Part "WallBack" @(284, $height, 14) @(0, $y, -102) $rgb $material)
    )
}

function Write-Map($id, $children) {
    $map = [ordered]@{ ClassName = "Model"; Children = $children }
    $json = $map | ConvertTo-Json -Depth 40
    $file = Join-Path $outDir "$id.model.json"
    [System.IO.File]::WriteAllText($file, $json + "`n", (New-Object System.Text.UTF8Encoding $false))
    Write-Output "wrote src/world/DefenseMaps/$id.model.json"
}

# ---------------------------------------------------------------------------------------------
# Location 2: Vulkaanvuurtoren. Black basalt with two lava streams across the field (bridges of
# stone over them) and a lava lake in the back, under a big volcano.

function LavaStrip($name, $size, $position) {
    return Part $name $size $position $LAVA $MAT_NEON @{ CanCollide = $false; CanQuery = $false; CanTouch = $false; CastShadow = $false; Attributes = @{ Lava = $true } } @((PointLight $LAVA 45 1.2))
}

function VolcanoLighthouse() {
    $ground = @(
        (Part "Ground" @(260, 0.2, 240) @(0, 0.1, 25) $BASALT $MAT_BASALT)
        (Part "CrackedPatch1" @(40, 0.22, 30) @(-60, 0.11, 65) $BASALT_LIGHT $MAT_CRACKED_LAVA)
        (Part "CrackedPatch2" @(36, 0.22, 26) @(65, 0.11, 0) $BASALT_LIGHT $MAT_CRACKED_LAVA)
    )
    # Streams 0.4 high: ground top 0.2, so feet on the ground are inside them. Bridges stand above.
    $lavaParts = @(
        (LavaStrip "Stream1" @(244, 0.4, 10) @(0, 0.2, 40))
        (LavaStrip "Stream2" @(244, 0.4, 10) @(0, 0.2, 95))
        (LavaStrip "LavaLake" @(260, 0.4, 110) @(0, 0.2, 200))
    )
    $bridges = New-Object System.Collections.ArrayList
    $n = 0
    foreach ($z in @(40, 95)) {
        foreach ($x in @(-60, 0, 60)) {
            $n++
            [void]$bridges.Add((Part "Bridge$n" @(12, 0.6, 16) @($x, 0.5, $z) $BASALT_LIGHT $MAT_ROCK))
        }
    }
    $volcano = @(
        (Decor "Base" @(220, 40, 120) @(0, 20, 320) $BASALT $MAT_BASALT)
        (Decor "Middle" @(150, 40, 90) @(0, 60, 325) $BASALT $MAT_BASALT)
        (Decor "Top" @(90, 30, 60) @(0, 95, 330) $BASALT_LIGHT $MAT_ROCK)
        (Decor "Crater" @(60, 2, 40) @(0, 111, 330) $LAVA $MAT_NEON)
        (Decor "LavaFallLeft" @(10, 90, 2) @(-20, 50, 274) $LAVA_DEEP $MAT_NEON)
        (Decor "LavaFallRight" @(8, 70, 2) @(28, 40, 274) $LAVA_DEEP $MAT_NEON)
    )
    $rocks = @(
        (Part "Rock1" @(14, 9, 12) @(-90, 4.5, 60) $BASALT_LIGHT $MAT_ROCK)
        (Part "Rock2" @(10, 6, 14) @(88, 3, 70) $BASALT_LIGHT $MAT_ROCK)
        (Part "Rock3" @(8, 12, 8) @(-70, 6, -60) $BASALT_LIGHT $MAT_ROCK)
        (Part "Rock4" @(12, 7, 9) @(75, 3.5, -55) $BASALT_LIGHT $MAT_ROCK)
        (Part "Rock5" @(6, 5, 6) @(30, 2.5, 120) $BASALT_LIGHT $MAT_ROCK)
        (Part "Rock6" @(7, 4, 8) @(-35, 2, 125) $BASALT_LIGHT $MAT_ROCK)
    )
    return @(
        (Lighthouse @(60, 55, 55) @(200, 70, 40))
        (WaveBell)
        (EnemySpawns)
        (Model "Ground" $ground)
        (Model "Lava" $lavaParts)
        (Model "Bridges" $bridges.ToArray())
        (Model "Volcano" $volcano)
        (Model "Rocks" $rocks)
        (Model "Lanterns" (Lanterns $LANTERN_POINTS $POST_DARK))
        (Walls $BASALT $MAT_BASALT 18)
    )
}

# ---------------------------------------------------------------------------------------------
# Location 3: Maanbasis. Pale grey dust full of craters, a base with glass domes and a dish next
# to the lighthouse, the Earth in the sky. Low gravity (Config/DefenseLocations gravity).

function Crater($name, $x, $z, $radius) {
    $d = $radius * 2
    return Model $name @(
        (Part "Rim" @(1.4, $d, $d) @($x, 0.7, $z) $MOON_RIM $MAT_SLATE @{ Shape = @{ Enum = $SHAPE_CYLINDER }; Orientation = $UPRIGHT })
        (Part "Floor" @(1.5, ($d - 5), ($d - 5)) @($x, 0.7, $z) $MOON_DARK $MAT_SLATE @{ Shape = @{ Enum = $SHAPE_CYLINDER }; Orientation = $UPRIGHT })
    )
}

function Dome($name, $x, $z, $size) {
    return Model $name @(
        (Part "Glass" @($size, $size, $size) @($x, 0, $z) $DOME_GLASS $MAT_GLASS @{ Shape = @{ Enum = $SHAPE_BALL }; Transparency = 0.45 })
        (Part "Ring" @(1.2, ($size + 2), ($size + 2)) @($x, 0.6, $z) $PANEL_WHITE $MAT_METAL @{ Shape = @{ Enum = $SHAPE_CYLINDER }; Orientation = $UPRIGHT })
        (Part "Glow" @(2, 2, 2) @($x, 4, $z) $DOME_GLASS $MAT_NEON @{ CanCollide = $false } @((PointLight $DOME_GLASS 30 1.4)))
    )
}

function MoonBase() {
    $craters = @(
        (Crater "Crater1" (-60) 55 14)
        (Crater "Crater2" 45 85 18)
        (Crater "Crater3" (-15) 115 10)
        (Crater "Crater4" 85 20 9)
        (Crater "Crater5" (-95) 100 12)
        (Crater "Crater6" 20 40 7)
    )
    $base = @(
        (Dome "DomeWest" (-55) (-25) 26)
        (Dome "DomeEast" 50 (-35) 20)
        (Part "Tunnel" @(30, 5, 5) @(-28, 2.5, -27) $PANEL_WHITE $MAT_METAL)
        (Part "DishPost" @(1.5, 12, 1.5) @(30, 6, -60) $PANEL_WHITE $MAT_METAL)
        (Part "Dish" @(1, 14, 14) @(30, 13, -60) $PANEL_WHITE $MAT_DIAMOND @{ Shape = @{ Enum = $SHAPE_CYLINDER }; Orientation = @(@(0.7071, -0.7071, 0), @(0.7071, 0.7071, 0), @(0, 0, 1)) })
        (Part "RoverBody" @(6, 2.5, 9) @(-25, 2.2, 15) $PANEL_WHITE $MAT_METAL)
        (Part "RoverWheels" @(7, 1.6, 7) @(-25, 0.9, 15) $MOON_DARK $MAT_METAL)
        (Part "RoverLight" @(4, 0.6, 0.4) @(-25, 2.6, 10.4) $DOME_GLASS $MAT_NEON @{ CanCollide = $false })
    )
    $sky = @(
        (Decor "Earth" @(160, 160, 160) @(-320, 260, 750) $EARTH_BLUE $MAT_SMOOTH @{ Shape = @{ Enum = $SHAPE_BALL } })
        (Decor "EarthLand" @(70, 90, 70) @(-300, 280, 690) @(70, 150, 80) $MAT_SMOOTH @{ Shape = @{ Enum = $SHAPE_BALL } })
    )
    $ridges = @(
        (Part "Ridge1" @(60, 14, 30) @(0, 7, 175) $MOON_RIM $MAT_SLATE)
        (Part "Ridge2" @(50, 20, 26) @(-80, 10, 170) $MOON_DARK $MAT_SLATE)
        (Part "Ridge3" @(46, 16, 24) @(80, 8, 168) $MOON_DARK $MAT_SLATE)
    )
    return @(
        (Lighthouse @(225, 225, 230) @(120, 125, 135))
        (WaveBell)
        (EnemySpawns)
        (Model "Ground" @((Part "Ground" @(260, 0.2, 240) @(0, 0.1, 25) $MOON_GREY $MAT_SLATE)))
        (Model "Craters" $craters)
        (Model "Base" $base)
        (Model "Ridges" $ridges)
        (Model "Sky" $sky)
        (Model "Lanterns" (Lanterns $LANTERN_POINTS $PANEL_WHITE))
        (Walls $MOON_DARK $MAT_SLATE 14)
    )
}

# ---------------------------------------------------------------------------------------------
# Location 4: Poolvuurtoren. Snow with slippery ice fields (one right in front of the door), a
# frozen sea with icebergs in the back and igloos beside the lighthouse.

function IceField($name, $sizeX, $sizeZ, $x, $z) {
    return Part $name @($sizeX, 0.3, $sizeZ) @($x, 0.15, $z) $ICE $MAT_ICE @{ Transparency = 0.1 }
}

function Igloo($name, $x, $z) {
    return Model $name @(
        (Part "Dome" @(18, 18, 18) @($x, 0, $z) $SNOW $MAT_SNOW @{ Shape = @{ Enum = $SHAPE_BALL } })
        (Part "Entrance" @(6, 5, 6) @($x, 2.5, ($z + 9)) $SNOW $MAT_SNOW)
    )
}

function PolarLighthouse() {
    $iceFields = @(
        (IceField "IceFront" 70 30 0 15)
        (IceField "IceLeft" 60 40 (-60) 70)
        (IceField "IceRight" 60 40 60 70)
        (IceField "IceFar" 120 20 0 115)
    )
    $sea = @(
        (Part "FrozenSea" @(260, 0.2, 120) @(0, 0.1, 205) $FROZEN_SEA $MAT_GLACIER)
        (Part "Iceberg1" @(40, 30, 30) @(-70, 15, 210) $GLACIER $MAT_GLACIER)
        (Part "Iceberg2" @(30, 45, 26) @(40, 22.5, 230) $GLACIER $MAT_GLACIER)
        (Part "Iceberg3" @(24, 20, 20) @(95, 10, 190) $GLACIER $MAT_GLACIER)
        (Part "Iceberg4" @(18, 14, 16) @(-10, 7, 180) $GLACIER $MAT_GLACIER)
    )
    $decor = @(
        (Igloo "IglooWest" (-50) (-45))
        (Igloo "IglooEast" 55 (-40))
        (Part "Drift1" @(30, 3, 10) @(-90, 1.5, 20) $SNOW $MAT_SNOW)
        (Part "Drift2" @(24, 2.5, 12) @(92, 1.2, 35) $SNOW $MAT_SNOW)
        (Part "Spike1" @(3, 14, 3) @(-30, 7, 140) $GLACIER $MAT_GLACIER)
        (Part "Spike2" @(2.5, 10, 2.5) @(25, 5, 145) $GLACIER $MAT_GLACIER)
        (Part "Spike3" @(3, 12, 3) @(-85, 6, -70) $GLACIER $MAT_GLACIER)
    )
    return @(
        (Lighthouse @(235, 238, 242) @(190, 40, 45))
        (WaveBell)
        (EnemySpawns)
        (Model "Ground" @((Part "Ground" @(260, 0.2, 240) @(0, 0.1, 25) $SNOW $MAT_SNOW)))
        (Model "Ice" $iceFields)
        (Model "Sea" $sea)
        (Model "Decor" $decor)
        (Model "Lanterns" (Lanterns $LANTERN_POINTS $POST_DARK))
        (Walls $GLACIER $MAT_GLACIER 16)
    )
}

# ---------------------------------------------------------------------------------------------

$maps = [ordered]@{
    VolcanoLighthouse = ${function:VolcanoLighthouse}
    MoonBase          = ${function:MoonBase}
    PolarLighthouse   = ${function:PolarLighthouse}
}
foreach ($id in $maps.Keys) {
    if ($Location -eq "" -or $Location -eq $id) {
        Write-Map $id (& $maps[$id])
    }
}
