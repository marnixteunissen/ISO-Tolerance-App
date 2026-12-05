# SPEC.md — ISO Tolerance & Fit Companion (v1)

## 1. Product Vision & Scope
A fast, 100% offline mobile (Android) and optional desktop (Windows) utility built with **Flutter** for machinists, CAM programmers, mechanical engineers, and quality inspectors to calculate ISO limits and fits without ads or multi-screen friction.

### In Scope (v1)
- **Framework & Platforms:** Flutter (Dart), targeting Android `.apk` releases first, with pure Dart domain logic compatible with future Windows desktop builds.
- **Units:** Metric only (`mm` for limits/targets, `µm` for deviations/tolerances, `deg` for angular tolerances).
- **ISO 286 Limits & Fits:**
  - Nominal Diameter Range: `> 0 mm` up to `500 mm` per ISO 286-1 / ISO 286-2.
  - Holes: `A` through `ZC` (including `JS`), IT grades `IT01`, `IT0`, `IT1` through `IT18`.
  - Shafts: `a` through `zc` (including `js`), IT grades `IT01`, `IT0`, `IT1` through `IT18`.
- **Visual Fit Diagram:** Proportional graphical representation of the zero line, hole tolerance zone, shaft tolerance zone, and overlap/clearance gap.
- **Fit & CAM Outputs:** Upper/lower deviations, min/max limits, mean target dimension (for CAM nominal programming), fit type (Clearance, Transition, Interference), and min/max play or interference.
- **Engineering Lookups (Gate 4):**
  - Reverse tolerance lookup (find matching ISO 286 classes from a measured value or custom tolerance).
  - ISO 1938-1 Go / No-Go plug and ring gauge limits.
  - ISO 2768-1 (linear/angular classes `f`, `m`, `c`, `v`) and ISO 2768-2 (geometrical classes `H`, `K`, `L`) general tolerances lookup.

### Explicit Non-Goals (Deferred to v2+ Backlog)
- Nominal diameters `500–3150 mm`
- Imperial / inch conversion (reserved for future BSP/NPT thread module)
- Saving custom part lists or user presets
- Thermal expansion compensation
- Camera OCR of engineering drawings
- Apple App Store / iOS distribution

---

## 2. Architecture & Directory Layout
Strict separation between pure Dart engineering math and Flutter UI so math is 100% unit-testable without rendering widgets.

    lib/
      domain/
        iso286/           # Pure Dart: nominal steps, IT grades, fundamental deviations, fit solver
        iso2768/          # Pure Dart: ISO 2768-1 (f,m,c,v) & ISO 2768-2 (H,K,L) lookup tables
        reverse_lookup/   # Pure Dart: reverse matching engine
        gauges/           # Pure Dart: ISO 1938-1 Go/No-Go gauge calculator
      state/              # Riverpod state providers
      ui/
        theme/            # Approved design tokens (colors, typography, spacing)
        screens/          # Main calculator, ISO 2768, reverse lookup, gauge view
        widgets/          # VisualFitDiagram, ClassPicker, CopyableReadout
    test/
      domain/             # Golden ISO 286, ISO 2768, and Gauge verification tests
      widgets/            # Widget interaction tests
    design/
      mockups/            # Standalone HTML/CSS prototypes generated during Gate 2
    docs/
      TODO.md
      OPEN_DECISIONS.md
      LESSONS_LEARNED.md

---

## 3. Core Domain Specification

### 3.1 ISO 286-1 / 286-2 Calculation Rules (`lib/domain/iso286/`)
- Nominal diameter $D$ must satisfy $0 < D \le 500\text{ mm}$; inputs outside this range return a typed validation error.
- Standard tolerance factor ($0 < D \le 500\text{ mm}$):
  $$i = 0.45 \sqrt[3]{D_{\text{geom}}} + 0.001 D_{\text{geom}}$$
  where $D_{\text{geom}} = \sqrt{D_{\min} \cdot D_{\max}}$ for the active ISO nominal size step.
- Fundamental deviations (`A–ZC`, `a–zc`) and IT grade values must match ISO 286-2 rounded values in micrometers ($\mu\text{m}$).
- Symmetrical classes (`JS`, `js`): split $\pm \text{IT}/2$ (for odd IT values in $\mu\text{m}$, follow ISO 286-2 rounding convention).

### 3.2 Output Data Model (`FitResult`)
For a given nominal diameter $D$, optional Hole class, and optional Shaft class:
- **Hole Limits (when selected):** `ES` ($\mu\text{m}$), `EI` ($\mu\text{m}$), `maxLimit` ($\text{mm}$), `minLimit` ($\text{mm}$), `meanTarget` ($\text{mm}$), `toleranceWidth` ($\mu\text{m}$).
- **Shaft Limits (when selected):** `es` ($\mu\text{m}$), `ei` ($\mu\text{m}$), `maxLimit` ($\text{mm}$), `minLimit` ($\text{mm}$), `meanTarget` ($\text{mm}$), `toleranceWidth` ($\mu\text{m}$).
- **Combined Fit (when both Hole and Shaft are selected):**
  - `fitType`: `clearance` (if $EI \ge es$), `interference` (if $ES \le ei$), or `transition` (otherwise).
  - `minClearanceOrMaxInterference` ($\mu\text{m}$): $EI - es$.
  - `maxClearanceOrMinInterference` ($\mu\text{m}$): $ES - ei$.

### 3.3 Golden Test Vectors (Must Pass CI)
1. **Clearance Fit — `Ø25 H7/g6`:**
   - Hole `H7`: `ES = +21 µm`, `EI = 0 µm` | Limits: `25.000 – 25.021 mm` | Mean: `25.0105 mm`
   - Shaft `g6`: `es = -7 µm`, `ei = -20 µm` | Limits: `24.980 – 24.993 mm` | Mean: `24.9865 mm`
   - Fit: `Clearance` | Min clearance: `+7 µm`, Max clearance: `+41 µm`
2. **Interference Fit — `Ø25 H7/p6`:**
   - Hole `H7`: `ES = +21 µm`, `EI = 0 µm` | Limits: `25.000 – 25.021 mm`
   - Shaft `p6`: `es = +35 µm`, `ei = +22 µm` | Limits: `25.022 – 25.035 mm`
   - Fit: `Interference` | Min interference: `1 µm`, Max interference: `35 µm`
3. **Transition Fit — `Ø40 H7/k6`:**
   - Hole `H7`: `ES = +25 µm`, `EI = 0 µm` | Limits: `40.000 – 40.025 mm`
   - Shaft `k6`: `es = +18 µm`, `ei = +2 µm` | Limits: `40.002 – 40.018 mm`
   - Fit: `Transition` | Max clearance: `+23 µm`, Max interference: `18 µm`
4. **ISO 2768-1 Linear (`m`) — `85 mm`:**
   - Nominal step `> 30` to `120 mm`, class `m` $\rightarrow \pm 0.3\text{ mm}$.

---

## 4. Phased Delivery & User Test Gates

### Gate 1 — Pure Dart ISO 286 Math Engine
- **Deliverables:** Complete `lib/domain/iso286/` implementation + unit tests covering all nominal steps (`0–500 mm`), hole/shaft classes, and golden test vectors.
- **Exit Criteria:** `flutter test` passes 100% with zero `flutter analyze` warnings.

### Gate 2 — Visual Design Approval (HTML Mockups)
- **Deliverables:** Designer agent produces 3 standalone, clickable `.html` prototypes in `design/mockups/` exploring distinct visual directions (e.g., *High-Contrast Shop Floor Dark*, *Technical CAD Blueprint*, *Clean Modern Industrial*), including interactive visual fit diagrams.
- **User Test Gate:** User opens the HTML files in a browser, picks the winning style (or requests tweaks), and locks the design tokens into `SPEC.md`.

### Gate 3 — Core Calculator App & First `.apk` Build
- **Deliverables:**
  - Single-screen calculator (`Key('nominal_input')`, `Key('hole_selector')`, `Key('shaft_selector')`).
  - Interactive `VisualFitDiagram` widget (`Key('visual_fit_diagram')`) scaling dynamically to show zero line, hole band, shaft band, and clearance/interference zone.
  - One-tap formatted copy button (`Key('copy_result_btn')`) outputting e.g. `Ø25 H7/g6 | Hole: 25.000–25.021 | Shaft: 24.980–24.993 | Clearance: +0.007 to +0.041 mm`.
  - GitHub Actions builds and attaches `app-release.apk` to a pre-release tag.
- **User Test Gate:** User installs the `.apk` on an Android phone and verifies shop-floor usability.

### Gate 4 — ISO 2768, Reverse Lookup & Go/No-Go Gauges (v1.0 Release)
- **Deliverables:**
  - ISO 2768-1 (`f`, `m`, `c`, `v`) & ISO 2768-2 (`H`, `K`, `L`) general tolerances lookup view.
  - Reverse Tolerance Lookup view (input nominal + measured value or custom upper/lower deviations $\rightarrow$ sorted list of matching ISO classes).
  - ISO 1938-1 Go / No-Go plug and ring gauge limit calculator.
  - Final `v1.0.0` `.apk` release.