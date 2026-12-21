import std/[dom, math]

# --- Babylon.js バインディング定義 ---
type
  Engine {.importjs: "BABYLON.Engine".} = ref object
  Scene {.importjs: "BABYLON.Scene".} = ref object
    clearColor*: Color4
  Vector3 {.importjs: "BABYLON.Vector3".} = ref object
    x*, y*, z*: float
  Color3 {.importjs: "BABYLON.Color3".} = ref object
  Color4 {.importjs: "BABYLON.Color4".} = ref object
  Camera {.importjs: "BABYLON.FreeCamera".} = ref object
    position*: Vector3
  HemisphericLight {.importjs: "BABYLON.HemisphericLight".} = ref object
    intensity*: float
  DirectionalLight {.importjs: "BABYLON.DirectionalLight".} = ref object
    position*: Vector3
    intensity*: float
  ShadowGenerator {.importjs: "BABYLON.ShadowGenerator".} = ref object
    useBlurExponentialShadowMap*: bool
  TransformNode {.importjs: "BABYLON.TransformNode".} = ref object
    position*: Vector3
    rotation*: Vector3
    parent*: TransformNode
  Mesh {.importjs: "BABYLON.Mesh".} = ref object
    position*: Vector3
    rotation*: Vector3
    scaling*: Vector3
    material*: StandardMaterial
    parent*: TransformNode
    receiveShadows*: bool
  StandardMaterial {.importjs: "BABYLON.StandardMaterial".} = ref object
    diffuseColor*: Color3
    specularColor*: Color3
    emissiveColor*: Color3
    alpha*: float

proc newEngine(canvas: Element, antialias: bool): Engine {.importjs: "new BABYLON.Engine(#, #)".}
proc newScene(engine: Engine): Scene {.importjs: "new BABYLON.Scene(#)".}
proc newVector3(x, y, z: float): Vector3 {.importjs: "new BABYLON.Vector3(#, #, #)".}
proc newColor3(r, g, b: float): Color3 {.importjs: "new BABYLON.Color3(#, #, #)".}
proc newColor4(r, g, b, a: float): Color4 {.importjs: "new BABYLON.Color4(#, #, #, #)".}
proc newFreeCamera(name: cstring, pos: Vector3, scene: Scene): Camera {.importjs: "new BABYLON.FreeCamera(#, #, #)".}
proc newHemisphericLight(name: cstring, dir: Vector3, scene: Scene): HemisphericLight {.importjs: "new BABYLON.HemisphericLight(#, #, #)".}
proc newDirectionalLight(name: cstring, dir: Vector3, scene: Scene): DirectionalLight {.importjs: "new BABYLON.DirectionalLight(#, #, #)".}
proc newShadowGenerator(size: int, light: DirectionalLight): ShadowGenerator {.importjs: "new BABYLON.ShadowGenerator(#, #)".}
proc newTransformNode(name: cstring, scene: Scene): TransformNode {.importjs: "new BABYLON.TransformNode(#, #)".}
proc newStandardMaterial(name: cstring, scene: Scene): StandardMaterial {.importjs: "new BABYLON.StandardMaterial(#, #)".}

proc createBox(name: cstring, w, h, d: float, scene: Scene): Mesh {.importjs: "BABYLON.MeshBuilder.CreateBox(#, {width: #, height: #, depth: #}, #)".}
proc createCylinder(name: cstring, h, dTop, dBot: float, tess: int, scene: Scene): Mesh {.importjs: "BABYLON.MeshBuilder.CreateCylinder(#, {height: #, diameterTop: #, diameterBottom: #, tessellation: #}, #)".}
proc createSphere(name: cstring, diameter: float, scene: Scene): Mesh {.importjs: "BABYLON.MeshBuilder.CreateSphere(#, {diameter: #}, #)".}
proc createGround(name: cstring, w, h: float, scene: Scene): Mesh {.importjs: "BABYLON.MeshBuilder.CreateGround(#, {width: #, height: #}, #)".}

proc addShadowCaster(sg: ShadowGenerator, mesh: Mesh, includeDescendants: bool) {.importjs: "#.addShadowCaster(#, #)".}
proc setTarget(cam: Camera, target: Vector3) {.importjs: "#.setTarget(#)".}
proc render(scene: Scene) {.importjs: "#.render()".}
proc runRenderLoop(engine: Engine, fn: proc()) {.importjs: "#.runRenderLoop(#)".}
proc dispose(mesh: Mesh) {.importjs: "#.dispose()".}

# --- ゲームデータの型定義 ---
type
  Shell = object
    mesh: Mesh
    vx, vz: float
    life: int

  Explosion = object
    mesh: Mesh
    life: int

# --- 戦車3Dモデル構築プロシージャ ---
proc buildTankModel(prefix: string, bodyMat, darkMat, wheelMat: StandardMaterial, sg: ShadowGenerator, scene: Scene): tuple[root, turret: TransformNode] =
  let root = newTransformNode(cstring(prefix & "_root"), scene)

  # 車体メイン装甲
  let hull = createBox(cstring(prefix & "_hull"), 2.2, 0.75, 3.8, scene)
  hull.position = newVector3(0, 0.7, 0)
  hull.material = bodyMat
  hull.parent = root
  sg.addShadowCaster(hull, true)

  # 前面傾斜装甲
  let frontSlope = createBox(cstring(prefix & "_slope"), 2.15, 0.55, 1.0, scene)
  frontSlope.position = newVector3(0, 0.65, 1.8)
  frontSlope.rotation.x = 0.55
  frontSlope.material = bodyMat
  frontSlope.parent = root
  sg.addShadowCaster(frontSlope, true)

  # 左右の履帯（キャタピラ）とサイドスカート
  for side in [-1.0, 1.0]:
    let track = createBox(cstring(prefix & "_track"), 0.55, 0.65, 4.1, scene)
    track.position = newVector3(side * 1.25, 0.35, 0)
    track.material = darkMat
    track.parent = root
    sg.addShadowCaster(track, true)

    let skirt = createBox(cstring(prefix & "_skirt"), 0.6, 0.25, 4.0, scene)
    skirt.position = newVector3(side * 1.25, 0.75, 0)
    skirt.material = bodyMat
    skirt.parent = root

    # 転輪（片側5輪）
    for i in 0..4:
      let wheel = createCylinder(cstring(prefix & "_wheel"), 0.6, 0.52, 0.52, 16, scene)
      wheel.rotation.z = PI / 2.0
      wheel.position = newVector3(side * 1.25, 0.32, -1.5 + float(i) * 0.75)
      wheel.material = wheelMat
      wheel.parent = root

  # 砲塔ノード（独立して回転可能）
  let turret = newTransformNode(cstring(prefix & "_turretNode"), scene)
  turret.position = newVector3(0, 1.1, -0.1)
  turret.parent = root

  # 砲塔本体
  let turretMain = createBox(cstring(prefix & "_turret"), 1.65, 0.65, 2.0, scene)
  turretMain.position = newVector3(0, 0.3, 0)
  turretMain.material = bodyMat
  turretMain.parent = turret
  sg.addShadowCaster(turretMain, true)

  # 砲塔後部バスル（弾薬庫）
  let bustle = createBox(cstring(prefix & "_bustle"), 1.4, 0.5, 0.8, scene)
  bustle.position = newVector3(0, 0.35, -1.1)
  bustle.material = bodyMat
  bustle.parent = turret

  # 車長用キューポラ（ハッチ）
  let cupola = createCylinder(cstring(prefix & "_cupola"), 0.25, 0.55, 0.6, 16, scene)
  cupola.position = newVector3(-0.4, 0.7, -0.3)
  cupola.material = darkMat
  cupola.parent = turret

  # 防盾（ガンマントレット）
  let mantlet = createBox(cstring(prefix & "_mantlet"), 0.7, 0.45, 0.5, scene)
  mantlet.position = newVector3(0, 0.3, 1.05)
  mantlet.material = darkMat
  mantlet.parent = turret

  # 主砲身（円筒）
  let barrel = createCylinder(cstring(prefix & "_barrel"), 2.8, 0.18, 0.24, 16, scene)
  barrel.rotation.x = PI / 2.0
  barrel.position = newVector3(0, 0.3, 2.4)
  barrel.material = bodyMat
  barrel.parent = turret
  sg.addShadowCaster(barrel, true)

  # マズルブレーキ（砲口制退器）
  let muzzle = createCylinder(cstring(prefix & "_muzzle"), 0.45, 0.32, 0.32, 16, scene)
  muzzle.rotation.x = PI / 2.0
  muzzle.position = newVector3(0, 0.3, 3.8)
  muzzle.material = darkMat
  muzzle.parent = turret

  result = (root, turret)

# --- メイン処理 ---
proc main() =
  let canvas = document.getElementById("renderCanvas")
  let engine = newEngine(canvas, true)
  let scene = newScene(engine)

  # 青空の背景色
  scene.clearColor = newColor4(0.53, 0.75, 0.92, 1.0)

  # カメラとライティング
  let camera = newFreeCamera("cam", newVector3(0, 8, -16), scene)
  let hemiLight = newHemisphericLight("hemi", newVector3(0, 1, 0), scene)
  hemiLight.intensity = 0.55

  let sunLight = newDirectionalLight("sun", newVector3(-0.6, -1.0, 0.5), scene)
  sunLight.position = newVector3(40, 80, -40)
  sunLight.intensity = 0.9

  # リアルな影の生成器
  let sg = newShadowGenerator(2048, sunLight)
  sg.useBlurExponentialShadowMap = true

  # マテリアル設定
  let groundMat = newStandardMaterial("groundMat", scene)
  groundMat.diffuseColor = newColor3(0.32, 0.42, 0.26)
  groundMat.specularColor = newColor3(0.05, 0.05, 0.05)

  let playerGreen = newStandardMaterial("playerGreen", scene)
  playerGreen.diffuseColor = newColor3(0.24, 0.36, 0.22)
  playerGreen.specularColor = newColor3(0.2, 0.2, 0.2)

  let darkMetal = newStandardMaterial("darkMetal", scene)
  darkMetal.diffuseColor = newColor3(0.14, 0.15, 0.14)

  let wheelRubber = newStandardMaterial("wheelRubber", scene)
  wheelRubber.diffuseColor = newColor3(0.22, 0.24, 0.22)

  let enemyRed = newStandardMaterial("enemyRed", scene)
  enemyRed.diffuseColor = newColor3(0.65, 0.22, 0.20)

  let concreteMat = newStandardMaterial("concreteMat", scene)
  concreteMat.diffuseColor = newColor3(0.62, 0.60, 0.56)

  let shellMat = newStandardMaterial("shellMat", scene)
  shellMat.diffuseColor = newColor3(1.0, 0.85, 0.2)
  shellMat.emissiveColor = newColor3(0.8, 0.5, 0.0)

  let expMat = newStandardMaterial("expMat", scene)
  expMat.diffuseColor = newColor3(1.0, 0.4, 0.05)
  expMat.emissiveColor = newColor3(1.0, 0.3, 0.0)
  expMat.alpha = 0.85

  # 地面（影を受け取る）
  let ground = createGround("ground", 200.0, 200.0, scene)
  ground.material = groundMat
  ground.receiveShadows = true

  # 自機戦車の生成
  let playerTank = buildTankModel("player", playerGreen, darkMetal, wheelRubber, sg, scene)

  # 敵戦車（ターゲット）の生成
  var enemies: seq[TransformNode] = @[]
  let enemyPositions = [(0.0, 30.0, PI), (-22.0, 42.0, PI * 0.8), (24.0, 45.0, -PI * 0.85), (-30.0, 18.0, PI * 0.5), (32.0, 22.0, -PI * 0.6)]
  for i, pos in enemyPositions:
    let eTank = buildTankModel("enemy_" & $i, enemyRed, darkMetal, wheelRubber, sg, scene)
    eTank.root.position = newVector3(pos[0], 0.0, pos[1])
    eTank.root.rotation.y = pos[2]
    enemies.add(eTank.root)

  # 遮蔽物（コンクリート壁・建物）の配置
  var walls: seq[Mesh] = @[]
  let wallData = [
    (-10.0, 15.0, 6.0, 2.5, 1.5),
    (12.0, 20.0, 5.0, 3.0, 2.0),
    (0.0, 48.0, 14.0, 4.0, 3.0),
    (-28.0, 32.0, 4.0, 5.0, 4.0),
    (28.0, 35.0, 4.0, 6.0, 4.0)
  ]
  for i, wd in wallData:
    let w = createBox(cstring("wall_" & $i), wd[2], wd[3], wd[4], scene)
    w.position = newVector3(wd[0], wd[3] / 2.0, wd[1])
    w.material = concreteMat
    w.receiveShadows = true
    sg.addShadowCaster(w, true)
    walls.add(w)

  # 状態変数
  var tankX = 0.0
  var tankZ = 0.0
  var hullAngle = 0.0
  var turretAngle = 0.0 # 車体に対する砲塔の相対角度
  var shells: seq[Shell] = @[]
  var explosions: seq[Explosion] = @[]
  var cooldown = 0

  # キー入力管理
  var keys: array[256, bool]
  window.addEventListener("keydown", proc(e: Event) =
    let ke = cast[KeyboardEvent](e)
    if ke.keyCode < 256: keys[ke.keyCode] = true
  )
  window.addEventListener("keyup", proc(e: Event) =
    let ke = cast[KeyboardEvent](e)
    if ke.keyCode < 256: keys[ke.keyCode] = false
  )

  # メインゲームループ
  engine.runRenderLoop(proc() =
    if cooldown > 0: dec cooldown

    # 車体旋回（A: 65, D: 68）
    if keys[65]: hullAngle -= 0.025
    if keys[68]: hullAngle += 0.025

    # 砲塔旋回（Q: 81, E: 69）
    if keys[81]: turretAngle -= 0.035
    if keys[69]: turretAngle += 0.035

    # 前進・後退（W: 87, S: 83）
    var speed = 0.0
    if keys[87]: speed = 0.22
    if keys[83]: speed = -0.12

    tankX += sin(hullAngle) * speed
    tankZ += cos(hullAngle) * speed

    playerTank.root.position.x = tankX
    playerTank.root.position.z = tankZ
    playerTank.root.rotation.y = hullAngle
    playerTank.turret.rotation.y = turretAngle

    # 砲塔のワールド角度（車体＋砲塔）
    let totalAngle = hullAngle + turretAngle

    # 主砲発射（スペースキー: 32）
    if keys[32] and cooldown == 0:
      let sMesh = createSphere("shell", 0.35, scene)
      sMesh.position = newVector3(
        tankX + sin(totalAngle) * 4.2,
        1.4,
        tankZ + cos(totalAngle) * 4.2
      )
      sMesh.material = shellMat
      shells.add(Shell(
        mesh: sMesh,
        vx: sin(totalAngle) * 1.4,
        vz: cos(totalAngle) * 1.4,
        life: 90
      ))
      cooldown = 25

    # 砲弾の移動と当たり判定
    var i = 0
    while i < shells.len:
      shells[i].mesh.position.x += shells[i].vx
      shells[i].mesh.position.z += shells[i].vz
      dec shells[i].life

      var hit = false
      let sx = shells[i].mesh.position.x
      let sz = shells[i].mesh.position.z

      # 敵戦車との判定
      var j = 0
      while j < enemies.len:
        let dx = sx - enemies[j].position.x
        let dz = sz - enemies[j].position.z
        if sqrt(dx*dx + dz*dz) < 2.5:
          enemies[j].position.y = -100.0
          enemies.delete(j)
          hit = true
          break
        inc j

      # 壁との当たり判定
      if not hit:
        for w in walls:
          if abs(sx - w.position.x) < 2.5 and abs(sz - w.position.z) < 1.5:
            hit = true
            break

      if hit or shells[i].life <= 0:
        if hit:
          let expMesh = createSphere("exp", 1.5, scene)
          expMesh.position = newVector3(sx, 1.2, sz)
          expMesh.material = expMat
          explosions.add(Explosion(mesh: expMesh, life: 15))
        shells[i].mesh.dispose()
        shells.delete(i)
      else:
        inc i

    # 爆発エフェクトのアニメーション
    var k = 0
    while k < explosions.len:
      dec explosions[k].life
      let scale = 1.0 + float(15 - explosions[k].life) * 0.25
      explosions[k].mesh.scaling = newVector3(scale, scale, scale)
      if explosions[k].life <= 0:
        explosions[k].mesh.dispose()
        explosions.delete(k)
      else:
        inc k

    # カメラは砲塔の向きに合わせて追従（照準しやすいTPS視点）
    camera.position.x = tankX - sin(totalAngle) * 12.0
    camera.position.z = tankZ - cos(totalAngle) * 12.0
    camera.position.y = 5.5
    camera.setTarget(newVector3(tankX + sin(totalAngle) * 8.0, 1.8, tankZ + cos(totalAngle) * 8.0))

    scene.render()
  )

window.onload = proc(e: Event) = main()
