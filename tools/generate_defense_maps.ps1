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
#   Water.*             (Onderwaterkoepel) pools that slow everyone (match/server/WaterService)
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
$SEA_FLOOR = @(120, 135, 115)
$DEEP_GLASS = @(60, 170, 190)
$RIB_METAL = @(70, 85, 90)
$POOL_WATER = @(70, 220, 225)
$PLANK = @(120, 95, 70)
$CORAL_PINK = @(230, 90, 140)
$CORAL_ORANGE = @(240, 140, 70)
$SEAWEED = @(50, 120, 70)
$REEF_ROCK = @(60, 80, 85)
$WHALE = @(40, 60, 85)
$SAND_DESERT = @(205, 175, 120)
$SAND_LIGHT = @(220, 195, 145)
$SANDSTONE = @(200, 165, 110)
$SANDSTONE_DARK = @(150, 120, 80)
$GOLD = @(255, 200, 70)
$OASIS_WATER = @(70, 190, 185)
$PALM_TRUNK = @(120, 90, 60)
$PALM_LEAF = @(70, 120, 60)
$TOMB_GREY = @(120, 125, 130)
$TOMB_DARK = @(60, 65, 70)
$GRAVE_DIRT = @(65, 52, 42)
$GRAVE_GRASS = @(45, 60, 48)
$DEAD_WOOD = @(55, 48, 42)
$SPIRIT = @(120, 255, 190)
$PALE_MOON = @(205, 220, 205)

$MAT_SMOOTH = 272
$MAT_PLANKS = 528
$MAT_LIMESTONE = 820
$MAT_GRASS = 1280
$MAT_SAND = 1296
$MAT_GROUND = 1360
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
# Location 5: Onderwaterkoepel. The sea floor under a long glass dome on metal ribs; pools where
# the dome leaks (Map.Water: slows everyone) with dry plank walkways over them, coral and seaweed.

# Rotation around Z in degrees (for the ribs and panels of the dome).
function RotateZ($degrees) {
    $a = $degrees * [Math]::PI / 180
    $c = [Math]::Round([Math]::Cos($a), 5)
    $s = [Math]::Round([Math]::Sin($a), 5)
    return @(@($c, (-$s), 0), @($s, $c, 0), @(0, 0, 1))
}

# Half a tube over the field, built from flat panels (a ball or cylinder is invisible from inside).
function GlassDome($radius, $fromZ, $toZ) {
    $list = New-Object System.Collections.ArrayList
    $count = 10
    $step = 180 / $count
    $width = [Math]::Round(2 * $radius * [Math]::Tan($step / 2 * [Math]::PI / 180) + 0.5, 2)
    $middle = ($fromZ + $toZ) / 2
    for ($i = 0; $i -lt $count; $i++) {
        $angle = $step * ($i + 0.5)
        $rad = $angle * [Math]::PI / 180
        $x = [Math]::Round($radius * [Math]::Cos($rad), 2)
        $y = [Math]::Round($radius * [Math]::Sin($rad), 2)
        $turn = RotateZ ($angle + 90)
        [void]$list.Add((Decor "Glass$($i + 1)" @($width, 0.6, ($toZ - $fromZ)) @($x, $y, $middle) $DEEP_GLASS $MAT_SMOOTH @{ Orientation = $turn; Transparency = 0.7 }))
        foreach ($z in @($fromZ, $middle, $toZ)) {
            [void]$list.Add((Decor "Rib$($i + 1)" @($width, 2.5, 3) @($x, $y, $z) $RIB_METAL $MAT_METAL @{ Orientation = $turn }))
        }
    }
    return , $list.ToArray()
}

# Shallow water 0.6 high on the ground: feet on the ground are inside it, walkways stand above it.
function Pool($name, $sizeX, $sizeZ, $x, $z) {
    return Part $name @($sizeX, 0.6, $sizeZ) @($x, 0.3, $z) $POOL_WATER $MAT_SMOOTH @{ Transparency = 0.35; CanCollide = $false; CanQuery = $false; CanTouch = $false; CastShadow = $false; Attributes = @{ SlowWater = $true } }
}

function Coral($name, $x, $z, $rgb, $height) {
    return Model $name @(
        (Part "Stem" @(2, $height, 2) @($x, ($height / 2), $z) $rgb $MAT_SMOOTH)
        (Part "BranchLeft" @(5, 1.4, 1.4) @(($x - 2.5), ($height * 0.6), $z) $rgb $MAT_SMOOTH)
        (Part "BranchRight" @(1.4, 1.4, 5) @($x, ($height * 0.8), ($z + 2.5)) $rgb $MAT_SMOOTH)
        (Part "Tip" @(1.6, 1.6, 1.6) @($x, ($height + 0.8), $z) $rgb $MAT_NEON @{ CanCollide = $false })
    )
}

function UnderwaterDome() {
    $pools = @(
        (Pool "PoolFront" 90 26 0 40)
        (Pool "PoolLeft" 50 44 (-85) 75)
        (Pool "PoolRight" 50 44 85 75)
        (Pool "PoolFar" 110 22 0 100)
    )
    $walkways = @(
        (Part "Walkway1" @(8, 0.6, 34) @(-22, 0.6, 40) $PLANK $MAT_PLANKS)
        (Part "Walkway2" @(8, 0.6, 34) @(22, 0.6, 40) $PLANK $MAT_PLANKS)
        (Part "Walkway3" @(8, 0.6, 30) @(0, 0.6, 100) $PLANK $MAT_PLANKS)
    )
    $reef = @(
        (Coral "Coral1" (-70) 20 $CORAL_PINK 8)
        (Coral "Coral2" 72 15 $CORAL_ORANGE 10)
        (Coral "Coral3" (-45) (-60) $CORAL_ORANGE 7)
        (Coral "Coral4" 60 (-65) $CORAL_PINK 9)
        (Coral "Coral5" (-100) 120 $CORAL_PINK 12)
        (Coral "Coral6" 105 125 $CORAL_ORANGE 11)
        (Coral "Coral7" 55 62 $CORAL_PINK 6)
        (Coral "Coral8" (-52) 98 $CORAL_ORANGE 6)
        (Part "Weed1" @(0.8, 14, 0.8) @(-95, 7, 0) $SEAWEED $MAT_SMOOTH)
        (Part "Weed2" @(0.8, 18, 0.8) @(-92, 9, 4) $SEAWEED $MAT_SMOOTH)
        (Part "Weed3" @(0.8, 16, 0.8) @(96, 8, -10) $SEAWEED $MAT_SMOOTH)
        (Part "Weed4" @(0.8, 12, 0.8) @(93, 6, -6) $SEAWEED $MAT_SMOOTH)
    )
    $outside = @(
        (Decor "WhaleBody" @(30, 26, 80) @(-210, 110, 120) $WHALE $MAT_SMOOTH)
        (Decor "WhaleTail" @(46, 5, 18) @(-210, 114, 70) $WHALE $MAT_SMOOTH)
        (Decor "WhaleEye" @(2, 3, 3) @(-194, 112, 150) $POOL_WATER $MAT_NEON)
    )
    return @(
        (Lighthouse @(200, 215, 215) @(40, 130, 140))
        (WaveBell)
        (EnemySpawns)
        (Model "Ground" @((Part "Ground" @(260, 0.2, 240) @(0, 0.1, 25) $SEA_FLOOR $MAT_SAND)))
        (Model "Water" $pools)
        (Model "Walkways" $walkways)
        (Model "Reef" $reef)
        (Model "Dome" (GlassDome 140 (-95) 145))
        (Model "Outside" $outside)
        (Model "Lanterns" (Lanterns $LANTERN_POINTS $RIB_METAL))
        (Walls $REEF_ROCK $MAT_ROCK 10)
    )
}

# ---------------------------------------------------------------------------------------------
# Location 6: Woestijnvuurtoren. Sand with ruins, obelisks and an oasis; big pyramids in the back.
# Every now and then a sandstorm (Config/DefenseLocations sandstorm).

function Pyramid($name, $x, $z, $size, $layers) {
    $list = New-Object System.Collections.ArrayList
    $height = $size * 0.6 / $layers
    for ($i = 0; $i -lt $layers; $i++) {
        $side = $size * (1 - $i / $layers)
        [void]$list.Add((Decor "Layer$($i + 1)" @($side, $height, $side) @($x, ($height * ($i + 0.5)), $z) $SANDSTONE $MAT_LIMESTONE))
    }
    [void]$list.Add((Decor "Capstone" @(($size / $layers / 2), ($height / 2), ($size / $layers / 2)) @($x, ($height * ($layers + 0.25)), $z) $GOLD $MAT_NEON))
    return Model $name $list.ToArray()
}

function Obelisk($name, $x, $z) {
    return Model $name @(
        (Part "Base" @(6, 1.5, 6) @($x, 0.95, $z) $SANDSTONE_DARK $MAT_LIMESTONE)
        (Part "Shaft" @(3, 18, 3) @($x, 10.7, $z) $SANDSTONE $MAT_LIMESTONE)
        (Part "Tip" @(1.8, 1.8, 1.8) @($x, 20.6, $z) $GOLD $MAT_NEON @{ CanCollide = $false })
    )
}

function Palm($name, $x, $z) {
    return Model $name @(
        (Part "Trunk" @(1.4, 13, 1.4) @($x, 6.7, $z) $PALM_TRUNK $MAT_WOOD)
        (Part "LeavesA" @(12, 0.8, 3) @($x, 13.4, $z) $PALM_LEAF $MAT_SMOOTH @{ CanCollide = $false })
        (Part "LeavesB" @(3, 0.8, 12) @($x, 13.6, $z) $PALM_LEAF $MAT_SMOOTH @{ CanCollide = $false })
    )
}

function DesertLighthouse() {
    $ruins = @(
        (Part "Column1" @(4, 12, 4) @(-40, 6, 50) $SANDSTONE $MAT_LIMESTONE)
        (Part "Column2" @(4, 7, 4) @(-40, 3.5, 66) $SANDSTONE $MAT_LIMESTONE)
        (Part "Column3" @(4, 10, 4) @(40, 5, 50) $SANDSTONE $MAT_LIMESTONE)
        (Part "Column4" @(4, 5, 4) @(40, 2.5, 66) $SANDSTONE $MAT_LIMESTONE)
        (Part "FallenColumn" @(16, 3.5, 3.5) @(62, 1.9, 58) $SANDSTONE_DARK $MAT_LIMESTONE)
        (Part "WallPiece1" @(18, 5, 3) @(-75, 2.7, 90) $SANDSTONE_DARK $MAT_LIMESTONE)
        (Part "WallPiece2" @(14, 4, 3) @(80, 2.2, 95) $SANDSTONE_DARK $MAT_LIMESTONE)
    )
    $dunes = @(
        (Part "Dune1" @(50, 3, 18) @(-95, 1.5, 130) $SAND_LIGHT $MAT_SAND)
        (Part "Dune2" @(44, 2.5, 16) @(95, 1.2, 132) $SAND_LIGHT $MAT_SAND)
        (Part "Dune3" @(26, 2, 14) @(-85, 1, -70) $SAND_LIGHT $MAT_SAND)
    )
    $oasis = @(
        (Decor "OasisWater" @(30, 0.1, 22) @(85, 0.26, -55) $OASIS_WATER $MAT_NEON)
        (Palm "Palm1" 68 (-62))
        (Palm "Palm2" 102 (-48))
        (Palm "Palm3" 88 (-74))
    )
    $pyramids = @(
        (Pyramid "PyramidBig" 0 300 180 9)
        (Pyramid "PyramidLeft" (-170) 260 110 7)
        (Pyramid "PyramidRight" 165 270 120 7)
    )
    return @(
        (Lighthouse @(215, 190, 140) @(50, 130, 140))
        (WaveBell)
        (EnemySpawns)
        (Model "Ground" @(
            (Part "Ground" @(260, 0.2, 240) @(0, 0.1, 25) $SAND_DESERT $MAT_SAND)
            (Decor "FarSand" @(900, 0.2, 500) @(0, 0.02, 395) $SAND_DESERT $MAT_SAND)
        ))
        (Model "Ruins" $ruins)
        (Model "Obelisks" @((Obelisk "Obelisk1" (-28) 85), (Obelisk "Obelisk2" 28 85), (Obelisk "Obelisk3" (-60) (-20)), (Obelisk "Obelisk4" 60 (-10))))
        (Model "Dunes" $dunes)
        (Model "Oasis" $oasis)
        (Model "Pyramids" $pyramids)
        (Model "Lanterns" (Lanterns $LANTERN_POINTS $SANDSTONE_DARK))
        (Walls $SANDSTONE_DARK $MAT_LIMESTONE 16)
    )
}

# ---------------------------------------------------------------------------------------------
# Location 7: Spookvuurtoren. A dark graveyard: rows of tombstones, a crypt, dead trees and a pale
# moon. Only two lanterns (Config/DefenseLocations dark: everyone has a flashlight).

function Tombstone($name, $x, $z, $height) {
    return Model $name @(
        (Part "Stone" @(3, $height, 0.8) @($x, ($height / 2 + 0.2), $z) $TOMB_GREY $MAT_SLATE)
        (Part "Grave" @(3, 0.3, 6) @($x, 0.3, ($z - 3.6)) $GRAVE_DIRT $MAT_GROUND)
    )
}

function DeadTree($name, $x, $z) {
    return Model $name @(
        (Part "Trunk" @(2, 14, 2) @($x, 7.2, $z) $DEAD_WOOD $MAT_WOOD)
        (Part "BranchA" @(9, 1, 1) @(($x + 4), 11, $z) $DEAD_WOOD $MAT_WOOD @{ CanCollide = $false })
        (Part "BranchB" @(1, 1, 8) @($x, 13, ($z + 3.5)) $DEAD_WOOD $MAT_WOOD @{ CanCollide = $false })
    )
}

function GhostLighthouse() {
    $graves = New-Object System.Collections.ArrayList
    $n = 0
    foreach ($z in @(45, 65, 85, 105)) {
        foreach ($x in @(-80, -62, -44, -26, 26, 44, 62, 80)) {
            $n++
            $height = 3 + ($n * 7 % 4) * 0.6
            [void]$graves.Add((Tombstone "Tomb$n" $x $z $height))
        }
    }
    $crypt = @(
        (Part "Base" @(26, 12, 20) @(-80, 6, -50) $TOMB_DARK $MAT_SLATE)
        (Part "Roof" @(30, 2, 24) @(-80, 13, -50) $TOMB_GREY $MAT_SLATE)
        (Part "Door" @(7, 9, 0.6) @(-80, 4.7, -39.8) $DEAD_WOOD $MAT_WOOD)
        (Part "Glow" @(2, 2, 0.6) @(-80, 10.5, -39.8) $SPIRIT $MAT_NEON @{ CanCollide = $false } @((PointLight $SPIRIT 18 1)))
    )
    $trees = @(
        (DeadTree "Tree1" (-95) 15)
        (DeadTree "Tree2" 92 5)
        (DeadTree "Tree3" 70 (-60))
        (DeadTree "Tree4" (-15) 122)
        (DeadTree "Tree5" 100 115)
        (DeadTree "Tree6" (-105) 100)
    )
    return @(
        (Lighthouse @(95, 100, 105) @(45, 70, 65))
        (WaveBell)
        (EnemySpawns)
        (Model "Ground" @(
            (Part "Ground" @(260, 0.2, 240) @(0, 0.1, 25) $GRAVE_GRASS $MAT_GRASS)
            (Part "Path" @(14, 0.1, 140) @(0, 0.2, 60) $GRAVE_DIRT $MAT_GROUND)
        ))
        (Model "Graves" $graves.ToArray())
        (Model "Crypt" $crypt)
        (Model "Trees" $trees)
        (Model "Sky" @((Decor "PaleMoon" @(90, 90, 90) @(180, 320, 800) $PALE_MOON $MAT_NEON @{ Shape = @{ Enum = $SHAPE_BALL } })))
        (Model "Lanterns" (Lanterns @(@(-22, -6), @(22, -6)) $POST_DARK))
        (Walls $TOMB_DARK $MAT_SLATE 14)
    )
}

# ---------------------------------------------------------------------------------------------

$maps = [ordered]@{
    VolcanoLighthouse = ${function:VolcanoLighthouse}
    MoonBase          = ${function:MoonBase}
    PolarLighthouse   = ${function:PolarLighthouse}
    UnderwaterDome    = ${function:UnderwaterDome}
    DesertLighthouse  = ${function:DesertLighthouse}
    GhostLighthouse   = ${function:GhostLighthouse}
}
foreach ($id in $maps.Keys) {
    if ($Location -eq "" -or $Location -eq $id) {
        Write-Map $id (& $maps[$id])
    }
}
