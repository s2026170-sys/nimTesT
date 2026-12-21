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
    scaling*: Vector3
    parent*: TransformNode
  Mesh {.importjs: "BABYLON.Mesh".} = ref object
    position*: Vector3
    rotation*: Vector3
    scaling*: Vector3
    material*: StandardMaterial
    parent*: TransformNode
    receiveShadows*: bool
    color*: Color3
    alpha*: float
  StandardMaterial {.importjs: "BABYLON.StandardMaterial".} = ref object
    diffuseColor*: Color3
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
proc createSphere(name: cstring, diameter: float, scene: Scene): Mesh {.importjs: "BABYLON.MeshBuilder.CreateSphere(#, {diameter: #}, #)".}
proc createGround(name: cstring, w, h: float, scene: Scene): Mesh {.importjs: "new BABYLON.MeshBuilder.CreateGround(#, {width: #, height: #}, #)".}
proc createLineSystem(name: cstring, lines: seq[seq[Vector3]], scene: Scene): Mesh {.importjs: "BABYLON.MeshBuilder.CreateLineSystem(#, {lines: #}, #)".}

proc importMesh(meshNames, rootUrl, fileName: cstring, scene: Scene, onSuccess: proc(meshes: seq[Mesh])) {.importjs: "BABYLON.SceneLoader.ImportMesh(#, #, #, #, #)".}
proc cloneMesh(mesh: Mesh, name: cstring, newParent: TransformNode): Mesh {.importjs: "#.clone(#, #)".}

proc addShadowCaster(sg: ShadowGenerator, mesh: Mesh, includeDescendants: bool) {.importjs: "#.addShadowCaster(#, #)".}
proc setTarget(cam: Camera, target: Vector3) {.importjs: "#.setTarget(#)".}
proc render(scene: Scene) {.importjs: "#.render()".}
proc runRenderLoop(engine: Engine, fn: proc()) {.importjs: "#.runRenderLoop(#)".}
proc dispose(mesh: Mesh) {.importjs: "#.dispose()".}

type
  Shell = object
    mesh: Mesh
    vx, vz: float
    life: int

  Explosion = object
    mesh: Mesh
    life: int

proc main() =
  let canvas = document.getElementById("renderCanvas")
  let engine = newEngine(canvas, true)
  let scene = newScene(engine)

  scene.clearColor = newColor4(0.53, 0.75, 0.92, 1.0)

  let camera = newFreeCamera("cam", newVector3(0, 10, -18), scene)
  let hemiLight = newHemisphericLight("hemi", newVector3(0, 1, 0), scene)
  hemiLight.intensity = 0.75

  let sunLight = newDirectionalLight("sun", newVector3(-0.6, -1.0, 0.5), scene)
  sunLight.position = newVector3(40, 80, -40)
  sunLight.intensity = 0.9

  let sg = newShadowGenerator(1024, sunLight)
  sg.useBlurExponentialShadowMap = true

  let groundMat = newStandardMaterial("groundMat", scene)
  groundMat.diffuseColor = newColor3(0.32, 0.42, 0.26)

  let concreteMat = newStandardMaterial("concreteMat", scene)
  concreteMat.diffuseColor = newColor3(0.62, 0.60, 0.56)

  let shellMat = newStandardMaterial("shellMat", scene)
  shellMat.diffuseColor = newColor3(1.0, 0.85, 0.2)
  shellMat.emissiveColor = newColor3(0.8, 0.5, 0.0)

  let expMat = newStandardMaterial("expMat", scene)
  expMat.diffuseColor = newColor3(1.0, 0.4, 0.05)
  expMat.emissiveColor = newColor3(1.0, 0.3, 0.0)
  expMat.alpha = 0.85

  let ground = createGround("ground", 200.0, 200.0, scene)
  ground.material = groundMat
  ground.receiveShadows = true

  # 3D酔い防止用の地面グリッド線（距離感をつかみやすくする）
  var gridLines: seq[seq[Vector3]] = @[]
  for i in -10..10:
    let pos = float(i) * 10.0
    gridLines.add(@[newVector3(pos, 0.02, -100.0), newVector3(pos, 0.02, 100.0)])
    gridLines.add(@[newVector3(-100.0, 0.02, pos), newVector3(100.0, 0.02, pos)])
  let grid = createLineSystem("grid", gridLines, scene)
  grid.color = newColor3(0.25, 0.33, 0.20)
  grid.alpha = 0.5

  var walls: seq[Mesh] = @[]
  let wallData = [
    (-10.0, 15.0, 6.0, 2.5, 1.5),
    (12.0, 20.0, 5.0, 3.0, 2.0),
    (0.0, 48.0, 14.0, 4.0, 3.0)
  ]
  for i, wd in wallData:
    let w = createBox(cstring("wall_" & $i), wd[2], wd[3], wd[4], scene)
    w.position = newVector3(wd[0], wd[3] / 2.0, wd[1])
    w.material = concreteMat
    w.receiveShadows = true
    sg.addShadowCaster(w, true)
    walls.add(w)

  let playerRoot = newTransformNode("playerRoot", scene)
  var enemies: seq[TransformNode] = @[]

  importMesh("", "./", "tank.glb", scene, proc(meshes: seq[Mesh]) =
    if meshes.len > 0:
      let playerHolder = newTransformNode("playerHolder", scene)
      playerHolder.parent = playerRoot
      playerHolder.scaling = newVector3(0.45, 0.45, 0.45)
      playerHolder.rotation.y = -PI / 2.0
      meshes[0].parent = playerHolder

      for m in meshes:
        sg.addShadowCaster(m, true)

      let enemyPositions = [(0.0, 30.0, PI), (-22.0, 42.0, PI * 0.8), (24.0, 45.0, -PI * 0.85)]
      for i, pos in enemyPositions:
        let eRoot = newTransformNode(cstring("enemy_" & $i), scene)
        eRoot.position = newVector3(pos[0], 0.0, pos[1])
        eRoot.rotation.y = pos[2]

        let eHolder = newTransformNode(cstring("eHolder_" & $i), scene)
        eHolder.parent = eRoot
        eHolder.scaling = newVector3(0.45, 0.45, 0.45)
        eHolder.rotation.y = -PI / 2.0

        let cloned = meshes[0].cloneMesh(cstring("eMesh_" & $i), eHolder)
        sg.addShadowCaster(cloned, true)
        enemies.add(eRoot)
  )

  var tankX = 0.0
  var tankZ = 0.0
  var hullAngle = 0.0
  var leftTrackVel = 0.0
  var rightTrackVel = 0.0

  var shells: seq[Shell] = @[]
  var explosions: seq[Explosion] = @[]
  var cooldown = 0

  var keys: array[256, bool]
  window.addEventListener("keydown", proc(e: Event) =
    let ke = cast[KeyboardEvent](e)
    if ke.keyCode < 256: keys[ke.keyCode] = true
  )
  window.addEventListener("keyup", proc(e: Event) =
    let ke = cast[KeyboardEvent](e)
    if ke.keyCode < 256: keys[ke.keyCode] = false
  )

  engine.runRenderLoop(proc() =
    if cooldown > 0: dec cooldown

    var targetLeft = 0.0
    var targetRight = 0.0
    let maxSpeed = 0.22
    let turnPower = 0.12 # 旋回を少し穏やかにして視界の回転酔いを防止

    if keys[87]: # W
      targetLeft += maxSpeed
      targetRight += maxSpeed
    if keys[83]: # S
      targetLeft -= maxSpeed * 0.6
      targetRight -= maxSpeed * 0.6

    if keys[65]: # A
      if keys[87] or keys[83]:
        targetLeft *= 0.35
        targetRight *= 1.05
      else:
        targetLeft = -turnPower
        targetRight = turnPower

    if keys[68]: # D
      if keys[87] or keys[83]:
        targetRight *= 0.35
        targetLeft *= 1.05
      else:
        targetLeft = turnPower
        targetRight = -turnPower

    leftTrackVel += (targetLeft - leftTrackVel) * 0.08
    rightTrackVel += (targetRight - rightTrackVel) * 0.08

    let forwardVel = (leftTrackVel + rightTrackVel) * 0.5
    let angularVel = (leftTrackVel - rightTrackVel) * 0.075

    hullAngle += angularVel
    tankX += sin(hullAngle) * forwardVel
    tankZ += cos(hullAngle) * forwardVel

    playerRoot.position.x = tankX
    playerRoot.position.z = tankZ
    playerRoot.rotation.y = hullAngle

    if keys[32] and cooldown == 0:
      let sMesh = createSphere("shell", 0.35, scene)
      sMesh.position = newVector3(tankX + sin(hullAngle) * 4.2, 1.5, tankZ + cos(hullAngle) * 4.2)
      sMesh.material = shellMat
      shells.add(Shell(mesh: sMesh, vx: sin(hullAngle) * 1.4, vz: cos(hullAngle) * 1.4, life: 90))
      cooldown = 25

    var i = 0
    while i < shells.len:
      shells[i].mesh.position.x += shells[i].vx
      shells[i].mesh.position.z += shells[i].vz
      dec shells[i].life

      var hit = false
      let sx = shells[i].mesh.position.x
      let sz = shells[i].mesh.position.z

      var j = 0
      while j < enemies.len:
        let dx = sx - enemies[j].position.x
        let dz = sz - enemies[j].position.z
        if sqrt(dx*dx + dz*dz) < 2.8:
          enemies[j].position.y = -100.0
          enemies.delete(j)
          hit = true
          break
        inc j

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

    # 3D酔い防止：カメラの遅延をゼロにし、少し高い位置から安定して見下ろす
    camera.position.x = tankX - sin(hullAngle) * 15.0
    camera.position.z = tankZ - cos(hullAngle) * 15.0
    camera.position.y = 8.0
    camera.setTarget(newVector3(tankX + sin(hullAngle) * 6.0, 1.0, tankZ + cos(hullAngle) * 6.0))

    scene.render()
  )

window.onload = proc(e: Event) = main()
