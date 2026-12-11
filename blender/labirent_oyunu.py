"""
3B Labirent Oyunu - Blender icin
================================

Nasil calistirilir:
  1. Blender'i ac (3.2 veya ustu; 4.x / 5.x onerilir).
  2. Ustteki "Scripting" sekmesine gec.
  3. Text Editor'de "Open" ile bu dosyayi ac (ya da icerigini yapistir).
  4. "Run Script" (▶) dugmesine bas veya Alt+P.
  5. Fareyi 3B gorunum (3D Viewport) uzerine getir ve oyna!

Kontroller:
  W A S D / Ok tuslari : Topu hareket ettir (kameraya gore)
  Q / E                : Kamerayi sola / saga dondur
  Sag tik + fare       : Kamerayi serbestce dondur
  Fare tekerlegi       : Yakinlas / uzaklas
  V                    : Kamera modu (takip / birinci sahis / kus bakisi)
  M                    : Gorunum (hizli / malzeme onizleme - parlayan objeler)
  R                    : Seviyeyi yeniden baslat (yeni labirent)
  ESC                  : Oyundan cik

Amac: Altin paralari topla ve yesil parlayan cikisa ulas.
Her seviyede labirent buyur.
"""

bl_info = {
    "name": "3B Labirent Oyunu",
    "author": "Claude",
    "version": (1, 0, 0),
    "blender": (3, 2, 0),
    "location": "3D Viewport",
    "description": "Blender icinde oynanan 3B labirent oyunu",
    "category": "Game",
}

import math
import random
import time
from collections import deque

import blf
import bmesh
import bpy
from mathutils import Euler, Matrix, Quaternion, Vector

# ---------------------------------------------------------------------------
# Ayarlar
# ---------------------------------------------------------------------------
CELL = 2.0          # Bir hucrenin genisligi (metre)
WALL_H = 2.2        # Duvar yuksekligi
PLAYER_R = 0.45     # Top yaricapi
SPEED = 5.5         # Hareket hizi (m/s)
TURN_SPEED = 2.2    # Q/E donus hizi (rad/s)
COLLECTION = "Labirent"

MOVE_KEYS = {
    "W", "A", "S", "D", "Q", "E",
    "UP_ARROW", "DOWN_ARROW", "LEFT_ARROW", "RIGHT_ARROW",
}

CAMERA_MODES = ("takip", "birinci sahis", "kus bakisi")


# ---------------------------------------------------------------------------
# Labirent uretimi (iterative recursive-backtracker)
# ---------------------------------------------------------------------------
def generate_maze(cells_w, cells_h, rng):
    """1 = duvar, 0 = yol. Boyut (2*h+1) x (2*w+1)."""
    W, H = 2 * cells_w + 1, 2 * cells_h + 1
    grid = [[1] * W for _ in range(H)]
    start = (0, 0)
    grid[1][1] = 0
    stack = [start]
    visited = {start}
    while stack:
        cx, cy = stack[-1]
        neighbors = []
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nx, ny = cx + dx, cy + dy
            if 0 <= nx < cells_w and 0 <= ny < cells_h and (nx, ny) not in visited:
                neighbors.append((nx, ny, dx, dy))
        if not neighbors:
            stack.pop()
            continue
        nx, ny, dx, dy = rng.choice(neighbors)
        grid[2 * cy + 1 + dy][2 * cx + 1 + dx] = 0
        grid[2 * ny + 1][2 * nx + 1] = 0
        visited.add((nx, ny))
        stack.append((nx, ny))

    # Biraz dongu ekle: labirent daha az "tek yol" olsun
    extra = max(1, (cells_w * cells_h) // 12)
    for _ in range(extra):
        r = rng.randrange(1, H - 1)
        c = rng.randrange(1, W - 1)
        if grid[r][c] == 1 and (r % 2) != (c % 2):
            if (r % 2 == 1 and grid[r][c - 1] == 0 and grid[r][c + 1] == 0) or (
                c % 2 == 1 and grid[r - 1][c] == 0 and grid[r + 1][c] == 0
            ):
                grid[r][c] = 0
    return grid


def farthest_cell(grid, start):
    """BFS ile baslangica en uzak yol hucresi ve tum mesafeler."""
    H, W = len(grid), len(grid[0])
    dist = {start: 0}
    q = deque([start])
    while q:
        r, c = q.popleft()
        for dr, dc in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nr, nc = r + dr, c + dc
            if 0 <= nr < H and 0 <= nc < W and grid[nr][nc] == 0 and (nr, nc) not in dist:
                dist[(nr, nc)] = dist[(r, c)] + 1
                q.append((nr, nc))
    far = max(dist, key=dist.get)
    return far, dist


def cell_to_world(r, c):
    return Vector((c * CELL, r * CELL, 0.0))


# ---------------------------------------------------------------------------
# Sahne kurulum yardimcilari
# ---------------------------------------------------------------------------
def make_material(name, color, emission=None, strength=0.0, metallic=0.0, roughness=0.5):
    mat = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    mat.diffuse_color = (*color, 1.0)       # Solid gorunumde kullanilan renk
    mat.metallic = metallic
    mat.roughness = roughness
    try:
        mat.use_nodes = True
    except Exception:
        pass
    nt = getattr(mat, "node_tree", None)
    if nt:
        bsdf = next((n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"), None)
        if bsdf:
            bsdf.inputs["Base Color"].default_value = (*color, 1.0)
            if "Metallic" in bsdf.inputs:
                bsdf.inputs["Metallic"].default_value = metallic
            if "Roughness" in bsdf.inputs:
                bsdf.inputs["Roughness"].default_value = roughness
            if emission:
                key = "Emission Color" if "Emission Color" in bsdf.inputs else "Emission"
                if key in bsdf.inputs:
                    bsdf.inputs[key].default_value = (*emission, 1.0)
                if "Emission Strength" in bsdf.inputs:
                    bsdf.inputs["Emission Strength"].default_value = strength
    return mat


def new_object(name, bm, mat, coll):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = False
    if mat:
        me.materials.append(mat)
    ob = bpy.data.objects.new(name, me)
    coll.objects.link(ob)
    return ob


def smooth_mesh(ob):
    for p in ob.data.polygons:
        p.use_smooth = True


def get_collection(scene):
    coll = bpy.data.collections.get(COLLECTION)
    if coll is None:
        coll = bpy.data.collections.new(COLLECTION)
    if coll.name not in scene.collection.children:
        scene.collection.children.link(coll)
    return coll


def clear_collection(coll):
    for ob in list(coll.objects):
        data = ob.data
        bpy.data.objects.remove(ob, do_unlink=True)
        if data is not None and getattr(data, "users", 1) == 0:
            if isinstance(data, bpy.types.Mesh):
                bpy.data.meshes.remove(data)
            elif isinstance(data, bpy.types.Light):
                bpy.data.lights.remove(data)


def create_uv_sphere(bm, radius, u=24, v=14):
    try:
        bmesh.ops.create_uvsphere(bm, u_segments=u, v_segments=v, radius=radius)
    except TypeError:  # Blender < 3.0
        bmesh.ops.create_uvsphere(bm, u_segments=u, v_segments=v, diameter=radius)


def create_cylinder(bm, radius, depth, segments=32, matrix=None):
    kw = dict(cap_ends=True, segments=segments, depth=depth)
    if matrix is not None:
        kw["matrix"] = matrix
    try:
        bmesh.ops.create_cone(bm, radius1=radius, radius2=radius, **kw)
    except TypeError:  # Blender < 3.0
        bmesh.ops.create_cone(bm, diameter1=radius, diameter2=radius, **kw)


def build_level(scene, level, seed=None):
    """Seviyeyi kurar, oyun durumu icin bir sozluk dondurur."""
    rng = random.Random(seed)
    size = 5 + 2 * level            # hucre sayisi (her seviyede buyur)
    grid = generate_maze(size, size, rng)
    H, W = len(grid), len(grid[0])
    start = (1, 1)
    goal, dist = farthest_cell(grid, start)

    coll = get_collection(scene)
    clear_collection(coll)

    mat_wall = make_material("Lab_Duvar", (0.18, 0.32, 0.75), roughness=0.6)
    mat_top = make_material("Lab_DuvarUst", (0.95, 0.55, 0.15), roughness=0.4)
    mat_floor = make_material("Lab_Zemin", (0.82, 0.80, 0.74), roughness=0.9)
    mat_player = make_material("Lab_Oyuncu", (0.9, 0.1, 0.15), metallic=0.3, roughness=0.25)
    mat_goal = make_material("Lab_Cikis", (0.1, 0.95, 0.3), emission=(0.1, 1.0, 0.3), strength=6.0)
    mat_coin = make_material("Lab_Para", (1.0, 0.78, 0.1), emission=(1.0, 0.6, 0.0),
                             strength=1.5, metallic=1.0, roughness=0.2)

    # Duvarlar (tek mesh: hizli)
    bm = bmesh.new()
    bm_top = bmesh.new()
    for r in range(H):
        for c in range(W):
            if grid[r][c] == 1:
                p = cell_to_world(r, c)
                m = Matrix.Translation((p.x, p.y, WALL_H / 2)) @ Matrix.Diagonal((CELL, CELL, WALL_H, 1.0))
                bmesh.ops.create_cube(bm, size=1.0, matrix=m)
                mt = Matrix.Translation((p.x, p.y, WALL_H + 0.05)) @ Matrix.Diagonal((CELL, CELL, 0.1, 1.0))
                bmesh.ops.create_cube(bm_top, size=1.0, matrix=mt)
    new_object("Lab_Duvarlar", bm, mat_wall, coll)
    new_object("Lab_DuvarUstleri", bm_top, mat_top, coll)

    # Zemin
    bm = bmesh.new()
    cx, cy = (W - 1) * CELL / 2, (H - 1) * CELL / 2
    m = Matrix.Translation((cx, cy, -0.05)) @ Matrix.Diagonal((W * CELL, H * CELL, 0.1, 1.0))
    bmesh.ops.create_cube(bm, size=1.0, matrix=m)
    new_object("Lab_Zemin", bm, mat_floor, coll)

    # Oyuncu
    bm = bmesh.new()
    create_uv_sphere(bm, PLAYER_R)
    player = new_object("Lab_Oyuncu", bm, mat_player, coll)
    smooth_mesh(player)
    sp = cell_to_world(*start)
    player.location = (sp.x, sp.y, PLAYER_R)
    player.rotation_mode = "QUATERNION"

    # Cikis
    bm = bmesh.new()
    create_cylinder(bm, CELL * 0.35, 0.12)
    gp = cell_to_world(*goal)
    goal_ob = new_object("Lab_Cikis", bm, mat_goal, coll)
    goal_ob.location = (gp.x, gp.y, 0.06)
    bm = bmesh.new()
    try:
        bmesh.ops.create_cone(bm, cap_ends=True, segments=4, radius1=0.35, radius2=0.0, depth=0.6)
    except TypeError:
        bmesh.ops.create_cone(bm, cap_ends=True, segments=4, diameter1=0.35, diameter2=0.0, depth=0.6)
    beacon = new_object("Lab_CikisIsareti", bm, mat_goal, coll)
    beacon.location = (gp.x, gp.y, 1.4)
    beacon.rotation_euler = (math.pi, 0, 0)

    # Paralar: yol hucrelerine (baslangic/cikis haric) rastgele dagit
    path_cells = [
        (r, c) for (r, c), d in dist.items()
        if r % 2 == 1 and c % 2 == 1 and d > 3 and (r, c) != goal
    ]
    rng.shuffle(path_cells)
    n_coins = min(len(path_cells), 3 + level * 2)
    coins = []
    for i, (r, c) in enumerate(path_cells[:n_coins]):
        bm = bmesh.new()
        rot = Matrix.Rotation(math.pi / 2, 4, "X")
        create_cylinder(bm, 0.32, 0.08, segments=24, matrix=rot)
        ob = new_object(f"Lab_Para_{i}", bm, mat_coin, coll)
        p = cell_to_world(r, c)
        ob.location = (p.x, p.y, 0.6)
        ob.rotation_euler = (0, 0, rng.random() * math.pi)
        coins.append(ob)

    # Isik (malzeme onizleme / render icin)
    light_data = bpy.data.lights.new("Lab_Gunes", type="SUN")
    light_data.energy = 3.0
    light_ob = bpy.data.objects.new("Lab_Gunes", light_data)
    light_ob.rotation_euler = (math.radians(40), math.radians(15), math.radians(30))
    coll.objects.link(light_ob)

    return {
        "grid": grid,
        "player": player,
        "goal": goal_ob,
        "beacon": beacon,
        "goal_pos": gp,
        "coins": coins,
        "coins_total": n_coins,
        "center": Vector((cx, cy, 0)),
        "size": max(W, H) * CELL,
    }


# ---------------------------------------------------------------------------
# HUD (ekrandaki yazilar)
# ---------------------------------------------------------------------------
def _blf_size(font, size):
    try:
        blf.size(font, size)
    except TypeError:
        blf.size(font, size, 72)


def draw_hud(op):
    try:
        font = 0
        blf.enable(font, blf.SHADOW)
        blf.shadow(font, 3, 0.0, 0.0, 0.0, 0.9)
        blf.shadow_offset(font, 2, -2)

        region = bpy.context.region
        h = region.height if region else 600
        w = region.width if region else 800

        elapsed = op.level_time()
        _blf_size(font, 26)
        blf.color(font, 1.0, 1.0, 1.0, 1.0)
        blf.position(font, 24, h - 50, 0)
        blf.draw(font, f"Seviye {op.level}")

        _blf_size(font, 20)
        blf.color(font, 1.0, 0.85, 0.2, 1.0)
        blf.position(font, 24, h - 82, 0)
        blf.draw(font, f"Para: {op.coins_got}/{op.state['coins_total']}    Toplam puan: {op.score}")

        blf.color(font, 0.85, 0.95, 1.0, 1.0)
        blf.position(font, 24, h - 110, 0)
        blf.draw(font, f"Sure: {elapsed:5.1f} sn    Kamera: {CAMERA_MODES[op.cam_mode]}")

        _blf_size(font, 15)
        blf.color(font, 1.0, 1.0, 1.0, 0.75)
        blf.position(font, 24, 24, 0)
        blf.draw(font, "WASD/Oklar: hareket   Q/E veya Sag tik+fare: kamera   V: kamera modu   "
                       "M: gorunum   R: yeni labirent   ESC: cik")

        if op.message and time.perf_counter() < op.message_until:
            _blf_size(font, 44)
            blf.color(font, 0.4, 1.0, 0.5, 1.0)
            tw, th = blf.dimensions(font, op.message)
            blf.position(font, (w - tw) / 2, h / 2 + 40, 0)
            blf.draw(font, op.message)
        blf.disable(font, blf.SHADOW)
    except Exception as exc:  # HUD hatasi oyunu durdurmasin
        print("HUD hatasi:", exc)


# ---------------------------------------------------------------------------
# Oyun operatoru
# ---------------------------------------------------------------------------
class LABIRENT_OT_oyna(bpy.types.Operator):
    """3B Labirent oyununu baslat"""
    bl_idname = "labirent.oyna"
    bl_label = "3B Labirent Oyunu"

    _timer = None
    _handle = None

    # -- yardimcilar -------------------------------------------------------
    def level_time(self):
        return time.perf_counter() - self.level_start

    def show_message(self, text, seconds=2.5):
        self.message = text
        self.message_until = time.perf_counter() + seconds

    def is_wall(self, r, c):
        g = self.state["grid"]
        if r < 0 or c < 0 or r >= len(g) or c >= len(g[0]):
            return True
        return g[r][c] == 1

    def blocked(self, x, y):
        r_ = PLAYER_R
        half = CELL / 2
        c0 = int(math.floor((x - r_ + half) / CELL))
        c1 = int(math.floor((x + r_ + half) / CELL))
        r0 = int(math.floor((y - r_ + half) / CELL))
        r1 = int(math.floor((y + r_ + half) / CELL))
        for r in range(r0, r1 + 1):
            for c in range(c0, c1 + 1):
                if not self.is_wall(r, c):
                    continue
                # Daire - kare carpisma testi
                minx, maxx = c * CELL - half, c * CELL + half
                miny, maxy = r * CELL - half, r * CELL + half
                nx = min(max(x, minx), maxx)
                ny = min(max(y, miny), maxy)
                if (x - nx) ** 2 + (y - ny) ** 2 < r_ * r_:
                    return True
        return False

    def start_level(self, context):
        self.state = build_level(context.scene, self.level)
        self.coins_got = 0
        self.level_start = time.perf_counter()
        self.held.clear()
        p = self.state["player"]
        # Baslangicta kamera labirentin acik tarafina baksin
        self.yaw = math.radians(-45) if not self.is_wall(1, 2) else 0.0
        self.player_pos = Vector((p.location.x, p.location.y))
        self.apply_camera(context, instant=True)

    def apply_camera(self, context, instant=False):
        rv3d = self.space.region_3d
        player = self.state["player"]
        mode = self.cam_mode
        if mode == 0:      # takip
            pitch, dist, target = self.pitch, self.zoom, player.location.copy()
            target.z += 0.4
            yaw = self.yaw
        elif mode == 1:    # birinci sahis
            pitch, dist = math.radians(88), 0.05
            target = player.location.copy()
            target.z = 1.0
            yaw = self.yaw
        else:              # kus bakisi
            pitch, dist, yaw = math.radians(15), self.state["size"] * 1.15, 0.0
            target = self.state["center"].copy()
        player.hide_viewport = (mode == 1)
        rv3d.view_perspective = "PERSP"
        rot = Euler((pitch, 0.0, yaw)).to_quaternion()
        if instant:
            rv3d.view_location = target
            rv3d.view_rotation = rot
            rv3d.view_distance = dist
        else:
            k = 0.25
            rv3d.view_location = rv3d.view_location.lerp(target, k)
            rv3d.view_rotation = rv3d.view_rotation.slerp(rot, 0.35)
            rv3d.view_distance += (dist - rv3d.view_distance) * k

    # -- oyun dongusu ------------------------------------------------------
    def update(self, context, dt):
        held = self.held
        # Kamera donusu
        if held & {"Q"}:
            self.yaw += TURN_SPEED * dt
        if held & {"E"}:
            self.yaw -= TURN_SPEED * dt

        # Kameraya gore hareket yonu
        fwd = Vector((-math.sin(self.yaw), math.cos(self.yaw)))
        right = Vector((math.cos(self.yaw), math.sin(self.yaw)))
        if self.cam_mode == 2:   # kus bakisinda sabit eksenler
            fwd, right = Vector((0, 1)), Vector((1, 0))
        move = Vector((0.0, 0.0))
        if held & {"W", "UP_ARROW"}:
            move += fwd
        if held & {"S", "DOWN_ARROW"}:
            move -= fwd
        if held & {"D", "RIGHT_ARROW"}:
            move += right
        if held & {"A", "LEFT_ARROW"}:
            move -= right

        player = self.state["player"]
        if move.length > 0:
            move.normalize()
            step = move * SPEED * dt
            old = self.player_pos.copy()
            x, y = old
            # Eksenleri ayri ayri dene -> duvarlar boyunca kayma
            if not self.blocked(x + step.x, y):
                x += step.x
            if not self.blocked(x, y + step.y):
                y += step.y
            self.player_pos = Vector((x, y))
            delta = self.player_pos - old
            d = delta.length
            if d > 1e-6:
                axis = Vector((-delta.y, delta.x, 0.0)).normalized()
                q = Quaternion(axis, d / PLAYER_R)
                player.rotation_quaternion = q @ player.rotation_quaternion
            player.location.x, player.location.y = x, y

        # Animasyonlar
        t = time.perf_counter()
        for coin in self.state["coins"]:
            coin.rotation_euler.z += 3.0 * dt
            coin.location.z = 0.6 + 0.12 * math.sin(t * 3 + coin.location.x)
        self.state["beacon"].rotation_euler.z += 2.0 * dt
        self.state["beacon"].location.z = 1.4 + 0.2 * math.sin(t * 2.5)

        # Para toplama
        pp = self.player_pos
        for coin in list(self.state["coins"]):
            if (Vector((coin.location.x, coin.location.y)) - pp).length < 0.75:
                self.state["coins"].remove(coin)
                bpy.data.objects.remove(coin, do_unlink=True)
                self.coins_got += 1
                self.score += 10
                if not self.state["coins"]:
                    self.show_message("Tum paralar toplandi! +50", 1.8)
                    self.score += 50

        # Cikis
        g = self.state["goal_pos"]
        if (Vector((g.x, g.y)) - pp).length < 0.8:
            secs = self.level_time()
            bonus = max(0, int(200 - secs * 3)) + 100
            self.score += bonus
            self.show_message(f"Seviye {self.level} tamamlandi!  {secs:.1f} sn  (+{bonus})", 3.0)
            self.level += 1
            self.start_level(context)
            return

        self.apply_camera(context)

    # -- Blender olaylari --------------------------------------------------
    def modal(self, context, event):
        if self.area is None or self.area.type != "VIEW_3D":
            self.finish(context)
            return {"CANCELLED"}

        et, ev = event.type, event.value

        if et == "TIMER":
            now = time.perf_counter()
            dt = min(now - self.last_tick, 0.1)
            self.last_tick = now
            try:
                self.update(context, dt)
            except ReferenceError:
                # Objeler disaridan silinmis olabilir -> seviyeyi yeniden kur
                self.start_level(context)
            self.area.tag_redraw()
            return {"RUNNING_MODAL"}

        if et == "ESC" and ev == "PRESS":
            self.finish(context)
            self.report({"INFO"}, f"Oyun bitti. Puan: {self.score}")
            return {"FINISHED"}

        if et in MOVE_KEYS:
            if ev == "PRESS":
                self.held.add(et)
            elif ev == "RELEASE":
                self.held.discard(et)
            return {"RUNNING_MODAL"}

        if ev == "PRESS":
            if et == "V":
                self.cam_mode = (self.cam_mode + 1) % len(CAMERA_MODES)
                self.apply_camera(context, instant=True)
                return {"RUNNING_MODAL"}
            if et == "M":
                sh = self.space.shading
                sh.type = "MATERIAL" if sh.type == "SOLID" else "SOLID"
                return {"RUNNING_MODAL"}
            if et == "R":
                self.start_level(context)
                self.show_message("Yeni labirent!", 1.5)
                return {"RUNNING_MODAL"}

        if et == "RIGHTMOUSE":
            self.mouse_look = (ev == "PRESS")
            return {"RUNNING_MODAL"}
        if et == "MOUSEMOVE" and self.mouse_look:
            dx = event.mouse_x - event.mouse_prev_x
            dy = event.mouse_y - event.mouse_prev_y
            self.yaw -= dx * 0.008
            self.pitch = min(max(self.pitch - dy * 0.006, math.radians(5)), math.radians(85))
            return {"RUNNING_MODAL"}
        if et in {"WHEELUPMOUSE", "WHEELDOWNMOUSE"}:
            f = 0.9 if et == "WHEELUPMOUSE" else 1.1
            self.zoom = min(max(self.zoom * f, 3.0), 40.0)
            return {"RUNNING_MODAL"}

        # Klavye olaylarini yut (Blender kisayollari calismasin), digerlerini gecir
        if event.ascii or et in {"TAB", "SPACE", "DEL", "X", "G"}:
            return {"RUNNING_MODAL"}
        return {"PASS_THROUGH"}

    def invoke(self, context, event):
        area = context.area
        if area is None or area.type != "VIEW_3D":
            area = next((a for a in context.window.screen.areas if a.type == "VIEW_3D"), None)
        if area is None:
            self.report({"ERROR"}, "3D Viewport bulunamadi")
            return {"CANCELLED"}
        self.area = area
        self.space = area.spaces.active

        if context.object and context.object.mode != "OBJECT":
            bpy.ops.object.mode_set(mode="OBJECT")

        # Gorunum ayarlarini kaydet ve oyuna uygun hale getir
        sh = self.space.shading
        self.saved = {
            "overlays": self.space.overlay.show_overlays,
            "gizmo": self.space.show_gizmo,
            "shading_type": sh.type,
            "color_type": sh.color_type,
            "clip_start": self.space.clip_start,
            "clip_end": self.space.clip_end,
        }
        self.space.overlay.show_overlays = False
        self.space.show_gizmo = False
        sh.type = "SOLID"
        sh.color_type = "MATERIAL"
        sh.light = "STUDIO"
        try:
            sh.show_shadows = True
            sh.shadow_intensity = 0.6
            sh.show_cavity = True
        except AttributeError:
            pass
        self.space.clip_start = 0.02
        self.space.clip_end = 1000.0

        # Sahnedeki diger objeleri oyun boyunca gizle
        coll = get_collection(context.scene)
        self.hidden = []
        for ob in context.scene.objects:
            if ob.name not in coll.objects and not ob.hide_get():
                ob.hide_set(True)
                self.hidden.append(ob.name)

        self.level = 1
        self.score = 0
        self.cam_mode = 0
        self.pitch = math.radians(55)
        self.zoom = 9.0
        self.yaw = 0.0
        self.held = set()
        self.mouse_look = False
        self.message = ""
        self.message_until = 0.0
        self.start_level(context)
        self.show_message("Paralari topla, yesil cikisa ulas!", 3.0)

        self.last_tick = time.perf_counter()
        wm = context.window_manager
        self._timer = wm.event_timer_add(1 / 60, window=context.window)
        self._handle = bpy.types.SpaceView3D.draw_handler_add(
            draw_hud, (self,), "WINDOW", "POST_PIXEL"
        )
        wm.modal_handler_add(self)
        area.tag_redraw()
        return {"RUNNING_MODAL"}

    def finish(self, context):
        wm = context.window_manager
        if self._timer:
            wm.event_timer_remove(self._timer)
            self._timer = None
        if self._handle:
            bpy.types.SpaceView3D.draw_handler_remove(self._handle, "WINDOW")
            self._handle = None
        try:
            s = self.saved
            self.space.overlay.show_overlays = s["overlays"]
            self.space.show_gizmo = s["gizmo"]
            self.space.shading.type = s["shading_type"]
            self.space.shading.color_type = s["color_type"]
            self.space.clip_start = s["clip_start"]
            self.space.clip_end = s["clip_end"]
            self.state["player"].hide_viewport = False
        except Exception:
            pass
        for name in self.hidden:
            ob = context.scene.objects.get(name)
            if ob:
                ob.hide_set(False)
        if self.area:
            self.area.tag_redraw()


# ---------------------------------------------------------------------------
# Kayit ve baslatma
# ---------------------------------------------------------------------------
def register():
    try:
        bpy.utils.unregister_class(getattr(bpy.types, "LABIRENT_OT_oyna"))
    except Exception:
        pass
    bpy.utils.register_class(LABIRENT_OT_oyna)


def unregister():
    bpy.utils.unregister_class(LABIRENT_OT_oyna)


def start_game():
    ctx = bpy.context
    window = ctx.window or (ctx.window_manager.windows[0] if ctx.window_manager.windows else None)
    if window is None:
        print("Pencere bulunamadi (Blender arayuzu ile calistirin).")
        return
    area = next((a for a in window.screen.areas if a.type == "VIEW_3D"), None)
    if area is None:
        print("3D Viewport bulunamadi. Ekranda bir 3D Viewport acik olmali.")
        return
    region = next(r for r in area.regions if r.type == "WINDOW")
    with ctx.temp_override(window=window, area=area, region=region):
        bpy.ops.labirent.oyna("INVOKE_DEFAULT")


if __name__ == "__main__":
    register()
    start_game()
