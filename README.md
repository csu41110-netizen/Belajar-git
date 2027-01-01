# Hutan Openworld

Prototipe game perang hutan open-world untuk Godot 4.8. Proyek ini merupakan vertical slice playable, bukan game open-world komersial penuh.

## Fitur

- Terrain hutan procedural dengan FastNoiseLite dan collision trimesh
- Sungai dengan aliran, refraksi screen texture, foam, dan refleksi planar approksimasi
- Material PBR procedural dengan albedo, roughness variation, dan bump mapping
- Instanced scattering untuk pepohonan, rumput, dan batu
- Golden hour, haze, volumetric fog, emissive bloom, dan color grading
- Depth of field pada kamera pemain
- Rifle hitscan, reload, amunisi, muzzle flash, dan impact particles
- Delapan musuh dengan AI chase dan tembakan
- Health, damage, kematian, pickups, objektif misi, pause, dan restart
- Sound effect procedural dan ambient hutan
- Ikon HUD vektor custom tanpa emoji

## Kontrol

| Aksi | Tombol |
| --- | --- |
| Gerak | W A S D |
| Lihat | Mouse |
| Tembak | Klik kiri atau F |
| Reload | R |
| Sprint | Shift |
| Lompat | Space |
| Jeda | Esc |
| Restart setelah kalah atau menang | Enter |

## Menjalankan

Buka `project.godot` dengan Godot 4.8, atau jalankan:

```bash
godot --path .
```

## Verifikasi

```bash
godot --headless --path . --quit-after 120
godot --headless --path . --script tests/smoke_test.gd
```

Smoke test memeriksa pemuatan scene, jumlah musuh, dasar sungai, tembakan, damage, dan pengurangan objektif.
