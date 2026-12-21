import std/[dom, math]

# --- Babylon.js バインディング定義 ---
type
  Engine {.importjs: "BABYLON.Engine".} = ref object
  Scene {.importjs: "BABYLON.Scene".} = ref object
  Vector3 {.importjs: "BABYLON.Vector3".} = ref object
    x*, y*, z*: float
  Color3 {.importjs: "BABYLON.Color3".} = ref object
  Camera {.importjs: "BABYLON.FreeCamera".} = ref object
    position*: Vector3
  Light {.importjs: "BABYLON.HemisphericLight".} = ref object
  Mesh {.importjs: "BABYLON.Mesh".} = ref object
    position*: Vector3
    rotation*: Vector3
    material*: StandardMaterial
  StandardMaterial {.importjs: "BABYLON.StandardMaterial".} = ref object
    diffuseColor*: Color3

proc newEngine(canvas: Element, antialias: bool): Engine {.importjs: "new BABYLON.Engine(#, #)".}
proc newScene(engine: Engine): Scene {.importjs: "new BABYLON.Scene(#)".}
proc newVector3(x, y, z: float): Vector3 {.importjs: "new BABYLON.Vector3(#, #, #)".}
proc newColor3(r, g, b: float): Color3 {.importjs: "new BABYLON.Color3(#, #, #)".}
proc newFreeCamera(name: cstring, pos: Vector3, scene: Scene): Camera {.importjs: "new BABYLON.FreeCamera(#, #, #)".}
proc newHemisphericLight(name: cstring, dir: Vector3, scene: Scene): Light {.importjs: "new BABYLON.HemisphericLight(#, #, #)".}
proc newStandardMaterial(name: cstring, scene: Scene): StandardMaterial {.importjs: "new BABYLON.StandardMaterial(#, #)".}

proc createBox(name: cstring, w, h, d: float, scene: Scene): Mesh {.importjs: "BABYLON.MeshBuilder.CreateBox(#, {width: #, height: #, depth: #}, #)".}
proc createSphere(name: cstring, diameter: float, scene: Scene): Mesh {.importjs: "BABYLON.MeshBuilder.CreateSphere(#, {diameter: #}, #)".}
proc createGround(name: cstring, w, h: float, scene: Scene): Mesh {.importjs: "BABYLON.MeshBuilder.CreateGround(#, {width: #, height: #}, #)".}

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

# --- メインゲーム処理 ---
proc main() =
  let canvas = document.getElementById("renderCanvas")
  let engine = newEngine(canvas, true)
  let scene = newScene(engine)

  # カメラとライト
  let camera = newFreeCamera("cam", newVector3(0, 12, -18), scene)
  let light = newHemisphericLight("light", newVector3(0.5, 1, -0.5), scene)

  # マテリアル（色）作成
  let groundMat = newStandardMaterial("groundMat", scene)
  groundMat.diffuseColor = newColor3(0.35, 0.45, 0.3) # 草原の色

  let tankMat = newStandardMaterial("tankMat", scene)
  tankMat.diffuseColor = newColor3(0.2, 0.35, 0.2) # 戦車の深緑

  let targetMat = newStandardMaterial("targetMat", scene)
  targetMat.diffuseColor = newColor3(0.85, 0.2, 0.2) # 標的の赤

  let shellMat = newStandardMaterial("shellMat", scene)
  shellMat.diffuseColor = newColor3(1.0, 0.8, 0.1) # 砲弾の黄色

  # 地面（フィールド）
  let ground = createGround("ground", 120.0, 120.0, scene)
  ground.material = groundMat

  # 自機（戦車）のパーツ作成
  let tankBody = createBox("tankBody", 2.4, 1.0, 3.6, scene)
  tankBody.position.y = 0.5
  tankBody.material = tankMat

  let tankTurret = createBox("tankTurret", 1.5, 0.7, 1.8, scene)
  tankTurret.position.y = 1.3
  tankTurret.material = tankMat

  let tankBarrel = createBox("tankBarrel", 0.25, 0.25, 2.5, scene)
  tankBarrel.position.y = 1.3
  tankBarrel.material = tankMat

  # 標的（敵ターゲット）をいくつか配置
  var targets: seq[Mesh] = @[]
  let positions = [(0.0, 25.0), (-18.0, 35.0), (20.0, 40.0), (-25.0, 15.0), (28.0, 20.0)]
  for i, pos in positions:
    let t = createBox("target_" & $i, 3.0, 3.0, 3.0, scene)
    t.position = newVector3(pos[0], 1.5, pos[1])
    t.material = targetMat
    targets.add(t)

  # 状態変数
  var tankX = 0.0
  var tankZ = 0.0
  var tankAngle = 0.0
  var shells: seq[Shell] = @[]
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

  # 毎フレームのゲームループ（1秒間に60回実行）
  engine.runRenderLoop(proc() =
    if cooldown > 0: dec cooldown

    # 旋回（A: 65, D: 68）
    if keys[65]: tankAngle -= 0.035
    if keys[68]: tankAngle += 0.035

    # 前進・後退（W: 87, S: 83）
    var speed = 0.0
    if keys[87]: speed = 0.25
    if keys[83]: speed = -0.15

    tankX += sin(tankAngle) * speed
    tankZ += cos(tankAngle) * speed

    # 戦車パーツの位置・角度を同期
    tankBody.position.x = tankX
    tankBody.position.z = tankZ
    tankBody.rotation.y = tankAngle

    tankTurret.position.x = tankX
    tankTurret.position.z = tankZ
    tankTurret.rotation.y = tankAngle

    tankBarrel.position.x = tankX + sin(tankAngle) * 1.5
    tankBarrel.position.z = tankZ + cos(tankAngle) * 1.5
    tankBarrel.rotation.y = tankAngle

    # 砲弾発射（スペースキー: 32）
    if keys[32] and cooldown == 0:
      let sMesh = createSphere("shell", 0.4, scene)
      sMesh.position = newVector3(
        tankX + sin(tankAngle) * 2.8,
        1.3,
        tankZ + cos(tankAngle) * 2.8
      )
      sMesh.material = shellMat
      shells.add(Shell(
        mesh: sMesh,
        vx: sin(tankAngle) * 1.1,
        vz: cos(tankAngle) * 1.1,
        life: 90
      ))
      cooldown = 20

    # 砲弾の移動と当たり判定
    var i = 0
    while i < shells.len:
      shells[i].mesh.position.x += shells[i].vx
      shells[i].mesh.position.z += shells[i].vz
      dec shells[i].life

      var hit = false
      var j = 0
      while j < targets.len:
        let dx = shells[i].mesh.position.x - targets[j].position.x
        let dz = shells[i].mesh.position.z - targets[j].position.z
        if sqrt(dx*dx + dz*dz) < 2.0:
          targets[j].dispose()
          targets.delete(j)
          hit = true
          break
        inc j

      if hit or shells[i].life <= 0:
        shells[i].mesh.dispose()
        shells.delete(i)
      else:
        inc i

    # カメラが戦車の後ろを追従する
    camera.position.x = tankX - sin(tankAngle) * 14.0
    camera.position.z = tankZ - cos(tankAngle) * 14.0
    camera.position.y = 7.0
    camera.setTarget(newVector3(tankX + sin(tankAngle) * 5.0, 1.5, tankZ + cos(tankAngle) * 5.0))

    scene.render()
  )

window.onload = proc(e: Event) = main()
