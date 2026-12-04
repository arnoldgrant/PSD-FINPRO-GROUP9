# Digital Puzzle Controller — Zybo Z7-10

Final Project Perancangan Sistem Digital 2026.
Pemain harus menyelesaikan **3 teka-teki digital berurutan** untuk membuka pintu virtual sebelum waktu habis.

## Gameplay

| Tahap | Puzzle | Cara main |
|---|---|---|
| P1 | **Password** | Masukkan 4 digit hex (0–F) via `SW[3:0]`, tiap digit konfirmasi `BTN0`. 7-seg: `[posisi][digit]` |
| P2 | **Desimal → Biner** | 7-seg menampilkan angka acak 0–15 (LFSR). Set `SW` ke biner yang benar, tekan `BTN0`. 3 ronde. |
| P3 | **Memory Sequence** | LED berkedip membentuk urutan 4 langkah acak. Ulangi: set `SW` = pola LED, tekan `BTN0`. |

Fitur global:
- **Timer** 99 detik (counter BCD). Tahan `BTN2` untuk melihat sisa waktu.
- **Batas percobaan**: 3 nyawa (ditampilkan di LD0–LD3). Salah → `Er`, nyawa habis → `Lo` (terkunci).
- **Hint** (`BTN1`, maks 2×, penalti −10 detik): P1 menampilkan digit password, P2 menampilkan versi hex, P3 memutar ulang urutan.
- **Menang** → `OP` (OPEN), RGB hijau, LED berkedip.

## I/O

| Hardware | Fungsi |
|---|---|
| SW0–SW3 | Input nilai (hex / biner / pola) |
| BTN0 | ENTER |
| BTN1 | HINT |
| BTN2 | VIEW timer di digit kiri (tahan) |
| BTN3 | START / RESTART |
| LD0–LD3 | Nyawa / urutan puzzle 3 |
| LD6 (RGB) | Biru = main, Merah = salah/kalah, Hijau = menang |
| **Modul TM1637 4-digit** di JC | `[puzzle][puzzle] : [waktu][waktu]` |

> Zybo Z7-10 **tidak punya 7-segment bawaan**, jadi dipakai modul TM1637 (serial 2 kabel).
> Wiring (jumper female-female): **CLK → JC1, DIO → JC2, GND → JC5, VCC → JC6 (3.3V)**.
> Jangan beri VCC 5V: pull-up DIO di modul tersambung ke VCC, dan pin FPGA hanya tahan 3.3V.
> (Alternatif Pmod SSD 2-digit: `src/alt/ssd_mux.vhd`.)

## Arsitektur

```mermaid
flowchart LR
  BTN[BTN0-3] --> DB[debounce x4] --> FSM
  SW[SW0-3] --> SYNC[2-FF sync] --> FSM
  CLK[125 MHz] --> T1[tick 1 Hz] --> FSM
  CLK --> T4[tick 4 Hz] --> FSM
  LFSR[LFSR 8-bit] --> FSM[puzzle_fsm<br/>FSM + register + comparator + counter]
  FSM --> DEC[seg7_decoder x4] --> TM[tm1637_driver] --> SSD[TM1637 4-digit]
  FSM --> LED[LD0-3]
  FSM --> PWM[PWM dim] --> RGB[LD6]
```

```mermaid
stateDiagram-v2
  [*] --> IDLE
  IDLE --> MSG: START ("P1")
  MSG --> P1
  P1 --> MSG: salah ("Er") / hint
  P1 --> MSG: benar ("P2")
  MSG --> P2
  P2 --> MSG: 3 ronde benar ("P3")
  MSG --> P3_SHOW
  P3_SHOW --> P3_IN: urutan selesai
  P3_IN --> P3_SHOW: salah / hint
  P3_IN --> WIN: 4 langkah benar
  P1 --> LOSE: nyawa = 0 / waktu = 00
  P2 --> LOSE
  P3_IN --> LOSE
  WIN --> MSG: START
  LOSE --> MSG: START
```

Elemen logika yang dipakai: **FSM** (8 state), **comparator** (password, jawaban biner, pola LED), **counter** (timer BCD, nyawa, hint, ronde, step), **register** (digit password, target, urutan), **LFSR**, **debouncer**, **driver serial TM1637** (FSM protokol 2-wire).

## Struktur repo

```
src/
  puzzle_pkg.vhd     tipe & konstanta (kode karakter 7-seg)
  puzzle_fsm.vhd     inti game (FSM + datapath)
  top_puzzle.vhd     top level Zybo
  debounce.vhd       sync + debounce + edge detect
  tick_gen.vhd       clock enable 1 Hz / 4 Hz
  lfsr8.vhd          pembangkit acak
  seg7_decoder.vhd   karakter -> segmen
  tm1637_driver.vhd  driver serial display TM1637
  alt/ssd_mux.vhd    (cadangan) driver Pmod SSD 2-digit
sim/
  tb_puzzle_fsm.vhd  testbench self-checking game (8 skenario)
  tb_tm1637.vhd      testbench driver TM1637 (model chip, cek protokol)
  run_ghdl.sh        simulasi via GHDL
constraints/
  zybo_z7_10.xdc
docs/                laporan, foto, video demo
```

## Build (Vivado)

1. Create project → part **xc7z010clg400-1** (atau pilih board Zybo Z7-10).
2. Add sources `src/*.vhd` (tanpa `src/alt/`), constraints `constraints/zybo_z7_10.xdc`, simulation `sim/tb_puzzle_fsm.vhd`.
3. Set `top_puzzle` sebagai top (synthesis), `tb_puzzle_fsm` atau `tb_tm1637` sebagai top (simulation).
4. Run Simulation → cek console: `SEMUA TEST LULUS`.
5. Generate Bitstream → Program Device.

Password default: `2 0 2 6` (ubah lewat generic `PASSWORD` di `puzzle_fsm`).

## Simulasi (GHDL)

```bash
./sim/run_ghdl.sh        # atau: ./sim/run_ghdl.sh wave  -> sim/tb.ghw
```

## Checklist uji di board

- [ ] Display menyala & urutan digit benar (kalau terlalu redup/terang: ubah generic `BRIGHT` 0-7)
- [ ] Tombol tidak double-trigger (naikkan `MS` debounce jika perlu)
- [ ] Timer turun tepat 1 detik (bandingkan stopwatch)
- [ ] Soal P2 & urutan P3 berbeda tiap game
- [ ] Semua jalur: menang, kalah timeout, kalah nyawa, hint habis (`h-`)
