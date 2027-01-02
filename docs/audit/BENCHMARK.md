# Performance benchmark (Phase 0)

Measured in the cloud container: 4 processor cores, **no graphics chip and no phone**. The numbers are for comparing versions, not for promising frame rates.

| | training 0.70.0 | old eleven a side |
|---|---|---|
| Start to first scene | 0.4 s | n/a |
| Setting up a match | 0.55 s without pictures | 1.5 s without pictures |
| Game code per picture, median / 95 % | 1.05 / 2.0 ms | 4.3 / 5.1 ms (engine, 22 bodies) |
| All processor work per picture | at most 4.6 ms (coarse, the engine reports the worst of a second) | not measured |
| Draw calls (street / arena / stadium) | 132 / 125 / 126 | 379 |
| Triangles | 141,000 / 113,000 / 116,000 | 232,000 |
| Texture / buffer memory | 165 to 172 / 62 MB | 276 / 62 MB |
| APK | 139 MB | not built |

Old world: 1.0 to 1.4 s to create, 30 ms a day, worst day 1.0 s, save 2.3 MB in 0.18 s, load 0.22 s, same after loading.

**Headless loading numbers say nothing about a phone**: no textures are uploaded and no shaders compiled. The owner reports slow loading on a real one (P1).

Targets to agree on: 16.7 ms a picture on the owner's phone, match ready within 5 s, no broadcast before the picture stands.
