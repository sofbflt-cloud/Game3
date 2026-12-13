#!/usr/bin/env python3
"""Generate a custom, mobile-conscious 911 GT3 RS-inspired GLB.
The mesh is original procedural geometry; it does not include Porsche badges/logos.
"""
from __future__ import annotations
import math
from pathlib import Path
import numpy as np
import trimesh
from trimesh.visual.material import PBRMaterial

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets" / "models" / "porsche_911_gt3rs_custom.glb"
scene = trimesh.Scene(base_frame="world")
scene.graph.update(frame_to="Porsche_911_GT3_RS", frame_from="world", matrix=np.eye(4))

MATS = {
    "paint": PBRMaterial(name="Racing_Yellow_Metallic_Paint", baseColorFactor=[245, 177, 36, 255], metallicFactor=0.82, roughnessFactor=0.20),
    "carbon": PBRMaterial(name="Forged_Carbon_Fiber", baseColorFactor=[26, 31, 35, 255], metallicFactor=0.48, roughnessFactor=0.32),
    "glass": PBRMaterial(name="Deep_Tinted_Glass", baseColorFactor=[11, 25, 35, 238], metallicFactor=0.24, roughnessFactor=0.11, alphaMode="BLEND", doubleSided=True),
    "rubber": PBRMaterial(name="Performance_Rubber", baseColorFactor=[18, 20, 22, 255], metallicFactor=0.0, roughnessFactor=0.88),
    "rim": PBRMaterial(name="Satin_Graphite_Rims", baseColorFactor=[184, 24, 37, 255], metallicFactor=0.88, roughnessFactor=0.22),
    "metal": PBRMaterial(name="Brushed_Metal", baseColorFactor=[164, 177, 184, 255], metallicFactor=0.92, roughnessFactor=0.28),
    "brake": PBRMaterial(name="Carbon_Ceramic_Brake", baseColorFactor=[75, 82, 88, 255], metallicFactor=0.7, roughnessFactor=0.38),
    "caliper": PBRMaterial(name="Performance_Red_Caliper", baseColorFactor=[196, 24, 31, 255], metallicFactor=0.36, roughnessFactor=0.28),
    "lamp": PBRMaterial(name="LED_White", baseColorFactor=[215, 243, 255, 255], emissiveFactor=[0.8, 0.92, 1.0], metallicFactor=0.05, roughnessFactor=0.12),
    "tail": PBRMaterial(name="LED_Red", baseColorFactor=[210, 28, 35, 255], emissiveFactor=[0.8, 0.035, 0.025], metallicFactor=0.05, roughnessFactor=0.18),
    "black": PBRMaterial(name="Intake_Black", baseColorFactor=[7, 10, 13, 255], metallicFactor=0.22, roughnessFactor=0.43),
    "accent": PBRMaterial(name="Warm_Accent", baseColorFactor=[243, 198, 94, 255], metallicFactor=0.72, roughnessFactor=0.26),
}

def add_mesh(name: str, mesh: trimesh.Trimesh, mat: str, parent: str = "Porsche_911_GT3_RS") -> None:
    mesh.remove_unreferenced_vertices()
    mesh.visual = trimesh.visual.TextureVisuals(material=MATS[mat])
    scene.add_geometry(mesh, node_name=name, geom_name=name, parent_node_name=parent)

def box(name: str, size, center, mat: str, rotation=None, parent="Porsche_911_GT3_RS"):
    mesh = trimesh.creation.box(extents=size)
    if rotation is not None:
        mesh.apply_transform(rotation)
    mesh.apply_translation(center)
    add_mesh(name, mesh, mat, parent)

def cyl(name: str, radius: float, height: float, center, mat: str, axis="x", sections=48, parent="Porsche_911_GT3_RS"):
    direction = {"x":[1,0,0], "y":[0,1,0], "z":[0,0,1]}[axis]
    mesh = trimesh.creation.cylinder(radius=radius, height=height, sections=sections, transform=trimesh.geometry.align_vectors([0,0,1], direction))
    mesh.apply_translation(center)
    add_mesh(name, mesh, mat, parent)

def ellipsoid(name: str, radii, center, mat: str, subdivisions=3, parent="Porsche_911_GT3_RS"):
    mesh = trimesh.creation.icosphere(subdivisions=subdivisions, radius=1.0)
    mesh.apply_scale(radii)
    mesh.apply_translation(center)
    add_mesh(name, mesh, mat, parent)

def loft(name: str, stations, mat: str, around=36):
    """Stations: z, half-width, base-y, height. Smooth, closed transverse body loft."""
    verts=[]
    for z,w,base,h in stations:
        for j in range(around):
            a=2*math.pi*j/around
            x=w*math.sin(a)
            y=base+h*math.cos(a)
            verts.append([x,y,z])
    faces=[]
    for i in range(len(stations)-1):
        for j in range(around):
            a=i*around+j; b=i*around+(j+1)%around
            c=(i+1)*around+(j+1)%around; d=(i+1)*around+j
            faces.extend([[a,b,c],[a,c,d]])
    for end, reverse in [(0, True),(len(stations)-1,False)]:
        z,w,base,h=stations[end]
        center_idx=len(verts); verts.append([0,base,z])
        for j in range(around):
            a=end*around+j; b=end*around+(j+1)%around
            faces.append([center_idx,b,a] if reverse else [center_idx,a,b])
    mesh=trimesh.Trimesh(vertices=np.asarray(verts), faces=np.asarray(faces), process=True)
    mesh.fix_normals()
    add_mesh(name,mesh,mat)
    return mesh

def torus_x(name, major, minor, center, mat, parent, major_sections=72, minor_sections=20):
    mesh=trimesh.creation.torus(major_radius=major, minor_radius=minor, major_sections=major_sections, minor_sections=minor_sections)
    rot=trimesh.transformations.rotation_matrix(math.pi/2,[0,1,0])
    mesh.apply_transform(rot); mesh.apply_translation(center)
    add_mesh(name,mesh,mat,parent)

def rot_x(angle):
    return trimesh.transformations.rotation_matrix(angle,[1,0,0])

body_stations=[
    (-2.43,0.50,0.53,0.13),(-2.34,0.72,0.54,0.22),(-2.18,0.86,0.56,0.28),
    (-1.95,0.94,0.59,0.34),(-1.68,0.99,0.61,0.39),(-1.36,0.98,0.62,0.40),
    (-1.05,0.91,0.63,0.37),(-0.72,0.88,0.64,0.34),(-0.25,0.91,0.64,0.34),
    (0.30,0.95,0.63,0.36),(0.82,0.99,0.62,0.38),(1.24,1.00,0.61,0.37),
    (1.60,0.96,0.60,0.33),(1.94,0.88,0.59,0.29),(2.22,0.73,0.58,0.22),
    (2.42,0.48,0.56,0.13)
]
loft("Body_Sculpted_Shell", body_stations,"paint",48)
loft("Bonnet_Upper_Inlay",[(-2.18,0.68,0.83,0.035),(-1.92,0.76,0.88,0.025),(-1.55,0.71,0.89,0.018),(-1.23,0.62,0.88,0.012)],"paint",32)
loft("Rear_Deck_Accent",[(1.23,0.68,0.88,0.018),(1.54,0.73,0.88,0.018),(1.90,0.68,0.84,0.02),(2.12,0.53,0.76,0.018)],"carbon",32)
cabin_stations=[
    (-1.13,0.59,0.89,0.22),(-0.94,0.67,0.91,0.48),(-0.62,0.69,0.93,0.67),
    (-0.18,0.70,0.94,0.75),(0.32,0.69,0.94,0.75),(0.69,0.65,0.91,0.63),
    (1.02,0.55,0.88,0.36),(1.20,0.42,0.86,0.17)
]
loft("Dark_Glass_Canopy",cabin_stations,"glass",40)
loft("Floating_Roof_Panel",[(-0.54,0.46,1.64,0.055),(-0.24,0.51,1.68,0.055),(0.22,0.50,1.68,0.055),(0.54,0.45,1.59,0.06)],"carbon",32)
box("Front_Windshield_Cowl",[1.18,0.055,0.12],[0,1.11,-0.98],"carbon")
box("Rear_Glass_Trim",[1.10,0.045,0.10],[0,1.12,0.99],"carbon")
for side in [-1,1]:
    box(f"Mirror_Stem_{side}",[0.13,0.10,0.25],[side*0.72,1.15,-0.75],"carbon")
    ellipsoid(f"Mirror_Housing_{side}",[0.15,0.10,0.23],[side*0.84,1.18,-0.78],"paint",2)
    box(f"Mirror_Glass_{side}",[0.015,0.07,0.16],[side*0.965,1.19,-0.78],"metal")
box("Front_Splitter",[2.00,0.075,0.42],[0,0.31,-2.31],"carbon")
box("Front_Splitter_Lip",[1.92,0.04,0.12],[0,0.29,-2.47],"accent")
for side in [-1,1]:
    box(f"Side_Skirt_{side}",[0.12,0.16,2.85],[side*0.94,0.34,0.02],"carbon")
    box(f"Side_Skirt_Accent_{side}",[0.045,0.035,2.55],[side*1.01,0.31,0.02],"accent")
    for n,z in enumerate([-1.63,-1.48,-1.33]):
        box(f"Front_Fender_Louver_{side}_{n}",[0.022,0.18,0.055],[side*0.93,0.94,z],"carbon",rotation=rot_x(-0.12))
    for n,z in enumerate([0.93,1.08,1.23]):
        box(f"Rear_Fender_Louver_{side}_{n}",[0.022,0.15,0.05],[side*0.96,0.94,z],"carbon")
    box(f"Side_Intake_{side}",[0.035,0.25,0.42],[side*0.945,0.70,0.82],"black")
    box(f"Side_Intake_Trim_{side}",[0.035,0.035,0.36],[side*0.97,0.80,0.82],"carbon")
for x in [-0.57,0.0,0.57]:
    box(f"Front_Intake_{x}",[0.56 if x else 0.44,0.26,0.07],[x,0.52,-2.34],"black")
for side in [-1,1]:
    box(f"Front_Aero_Fin_{side}",[0.055,0.19,0.40],[side*0.89,0.43,-2.24],"carbon")
for side in [-1,1]:
    ellipsoid(f"Headlamp_Housing_{side}",[0.28,0.085,0.18],[side*0.66,0.78,-2.05],"carbon",2)
    for i in range(4):
        ellipsoid(f"Headlamp_LED_{side}_{i}",[0.035,0.035,0.045],[side*(0.54+i*0.08),0.83,-2.12],"lamp",2)
    box(f"Front_DRL_{side}",[0.34,0.045,0.04],[side*0.60,0.72,-2.20],"lamp")
box("Rear_LED_Lightbar",[1.54,0.085,0.055],[0,0.91,2.34],"tail")
for side in [-1,1]:
    cyl(f"Exhaust_Outlet_{side}",0.095,0.18,[side*0.43,0.43,2.35],"metal",axis="z",sections=36)
    cyl(f"Exhaust_Inner_{side}",0.068,0.19,[side*0.43,0.43,2.41],"black",axis="z",sections=32)
box("Rear_Diffuser",[1.78,0.17,0.46],[0,0.31,2.18],"carbon")
for i in range(7):
    box(f"Diffuser_Fin_{i}",[0.045,0.16,0.50],[-0.72+i*0.24,0.27,2.12],"carbon")
for side in [-1,1]:
    box(f"Wing_Swan_Neck_{side}",[0.065,0.57,0.08],[side*0.56,1.37,1.96],"carbon",rotation=rot_x(-0.08))
    box(f"Wing_Foot_{side}",[0.20,0.09,0.20],[side*0.56,1.12,1.94],"carbon")
box("Rear_Wing",[1.88,0.12,0.43],[0,1.66,2.04],"carbon",rotation=rot_x(-0.06))
box("Rear_Wing_Leading_Edge",[1.90,0.05,0.06],[0,1.71,1.85],"paint")

for code, x, z, steering in [("FL",-0.96,-1.48,True),("FR",0.96,-1.48,True),("RL",-0.98,1.42,False),("RR",0.98,1.42,False)]:
    pivot=f"Wheel_{code}"
    loc=np.eye(4); loc[:3,3]=[x,0.44,z]
    scene.graph.update(frame_to=pivot,frame_from="Porsche_911_GT3_RS",matrix=loc)
    torus_x(f"Wheel_{code}_Tire",0.345,0.105,[0,0,0],"rubber",pivot,88,28)
    torus_x(f"Wheel_{code}_Rim",0.252,0.026,[0,0,0],"rim",pivot,72,18)
    disc=trimesh.creation.cylinder(radius=0.238,height=0.045,sections=72,transform=trimesh.geometry.align_vectors([0,0,1],[1,0,0]))
    add_mesh(f"Wheel_{code}_Brake_Disc",disc,"brake",pivot)
    hub=trimesh.creation.cylinder(radius=0.075,height=0.08,sections=48,transform=trimesh.geometry.align_vectors([0,0,1],[1,0,0]))
    add_mesh(f"Wheel_{code}_Hub",hub,"metal",pivot)
    for i in range(10):
        a=2*math.pi*i/10.0
        r=0.145
        pos=[0.0,math.cos(a)*r,math.sin(a)*r]
        m=trimesh.creation.box(extents=[0.035,0.25,0.045])
        m.apply_transform(rot_x(a))
        m.apply_translation(pos)
        add_mesh(f"Wheel_{code}_Spoke_{i}",m,"rim",pivot)
    box(f"Wheel_{code}_Caliper",[0.09,0.24,0.16],[0.0,0.20,0.10],"caliper",parent=pivot)
    for i in range(5):
        a=2*math.pi*i/5.0
        ellipsoid(f"Wheel_{code}_Lug_{i}",[0.025,0.025,0.025],[0,math.cos(a)*0.09,math.sin(a)*0.09],"metal",1,parent=pivot)

def optimize_scene(source: trimesh.Scene) -> trimesh.Scene:
    optimized = trimesh.Scene(base_frame="world")
    optimized.graph.update(frame_to="Porsche_911_GT3_RS", frame_from="world", matrix=np.eye(4))
    wheel_frames = ["Wheel_FL", "Wheel_FR", "Wheel_RL", "Wheel_RR"]
    for wheel_frame in wheel_frames:
        wheel_matrix, _ = source.graph.get(wheel_frame)
        optimized.graph.update(frame_to=wheel_frame, frame_from="Porsche_911_GT3_RS", matrix=wheel_matrix.copy())
    groups: dict[tuple[str, str], list[trimesh.Trimesh]] = {}
    for node_name in list(source.graph.nodes_geometry):
        node_matrix, geometry_name = source.graph.get(node_name)
        parent_frame = source.graph.transforms.parents[node_name]
        parent_matrix, _ = source.graph.get(parent_frame)
        local_matrix = np.linalg.inv(parent_matrix) @ node_matrix
        mesh = source.geometry[geometry_name].copy()
        mesh.apply_transform(local_matrix)
        material = getattr(mesh.visual, "material", None)
        material_name = material.name if material is not None else "Unassigned"
        groups.setdefault((parent_frame, material_name), []).append(mesh)
    friendly_names = {
        "Racing_Yellow_Metallic_Paint": "Painted_Bodywork",
        "Forged_Carbon_Fiber": "Carbon_Aero",
        "Deep_Tinted_Glass": "Tinted_Glass",
        "Performance_Rubber": "Performance_Tires",
        "Satin_Graphite_Rims": "Racing_Red_Wheels",
        "Brushed_Metal": "Brushed_Metal_Details",
        "Carbon_Ceramic_Brake": "Ceramic_Brakes",
        "Performance_Red_Caliper": "Red_Brake_Calipers",
        "LED_White": "White_LED_Lighting",
        "LED_Red": "Red_LED_Lighting",
        "Intake_Black": "Black_Aero_Details",
        "Warm_Accent": "Warm_Aero_Accents",
    }
    for (parent_frame, material_name), pieces in groups.items():
        merged = trimesh.util.concatenate(pieces)
        merged.visual = trimesh.visual.TextureVisuals(material=MATS[next(k for k, v in MATS.items() if v.name == material_name)])
        base_name = friendly_names.get(material_name, material_name)
        if parent_frame in wheel_frames:
            suffix = parent_frame.replace("Wheel_", "")
            node_name = f"{suffix}_{base_name}"
        else:
            node_name = base_name
        optimized.add_geometry(merged, node_name=node_name, geom_name=node_name, parent_node_name=parent_frame)
    optimized.metadata.update(source.metadata)
    return optimized

scene.metadata["asset"] = "Original procedural 911 GT3 RS-inspired game vehicle; no Porsche logo or badge."
scene.metadata["units"] = "meters"
scene = optimize_scene(scene)
scene.export(OUT, file_type="glb")
print(f"Wrote {OUT} ({OUT.stat().st_size:,} bytes)")
loaded = trimesh.load(OUT, force="scene")
face_count = sum(len(g.faces) for g in loaded.geometry.values())
print(f"Geometries: {len(loaded.geometry)}; nodes: {len(loaded.graph.nodes_geometry)}; triangles: {face_count}; bounds: {loaded.bounds.tolist()}")
print("Wheel pivots:", [n for n in loaded.graph.nodes if n in {"Wheel_FL", "Wheel_FR", "Wheel_RL", "Wheel_RR"}])
