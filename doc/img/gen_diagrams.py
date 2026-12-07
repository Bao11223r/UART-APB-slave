#!/usr/bin/env python3
"""Generates the SVG figures in doc/img. Run: python doc/img/gen_diagrams.py"""
from pathlib import Path

OUT = Path(__file__).resolve().parent
FONT = "Helvetica, Arial, sans-serif"
INK, QUIET, EDGE = "#0f172a", "#475569", "#334155"
C_IN, C_ENG, C_MAC, C_EG, C_CSR, C_TB = "#e0f2fe", "#fef3c7", "#ede9fe", "#dcfce7", "#f1f5f9", "#fce7f3"


class Svg:
    def __init__(self, w, h, title):
        self.w, self.h = w, h
        self.p = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w} {h}" width="{w}" height="{h}" '
                  f'font-family="{FONT}" role="img" aria-label="{title}">',
                  '<defs>'
                  f'<marker id="a" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" markerHeight="7" orient="auto-start-reverse"><path d="M0 0L10 5L0 10z" fill="{EDGE}"/></marker>'
                  f'<marker id="q" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" markerHeight="7" orient="auto-start-reverse"><path d="M0 0L10 5L0 10z" fill="{QUIET}"/></marker>'
                  '</defs>',
                  f'<rect width="{w}" height="{h}" fill="#ffffff"/>']

    def rect(self, x, y, w, h, fill="none", stroke=EDGE, sw=1.4, rx=8, dash=None):
        d = f' stroke-dasharray="{dash}"' if dash else ""
        self.p.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{rx}" fill="{fill}" stroke="{stroke}" stroke-width="{sw}"{d}/>')

    def text(self, x, y, s, size=13, weight=400, anchor="start", fill=INK, mono=False):
        fam = ' font-family="Menlo, Consolas, monospace"' if mono else ""
        s = s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")
        self.p.append(f'<text x="{x}" y="{y}" font-size="{size}" font-weight="{weight}" text-anchor="{anchor}" fill="{fill}"{fam}>{s}</text>')

    def line(self, pts, arrow_end=True, arrow_start=False, color=EDGE, sw=1.4, dash=None):
        d = "M" + " L".join(f"{x} {y}" for x, y in pts)
        m = "a" if color == EDGE else "q"
        me = f' marker-end="url(#{m})"' if arrow_end else ""
        ms = f' marker-start="url(#{m})"' if arrow_start else ""
        da = f' stroke-dasharray="{dash}"' if dash else ""
        self.p.append(f'<path d="{d}" fill="none" stroke="{color}" stroke-width="{sw}"{me}{ms}{da}/>')

    def circle(self, cx, cy, r, fill, stroke=EDGE, sw=1.4):
        self.p.append(f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="{fill}" stroke="{stroke}" stroke-width="{sw}"/>')

    def poly(self, pts, fill, stroke=EDGE):
        s = " ".join(f"{x},{y}" for x, y in pts)
        self.p.append(f'<polygon points="{s}" fill="{fill}" stroke="{stroke}" stroke-width="1.4"/>')

    def box(self, x, y, w, h, title, lines=(), fill="#fff", size=13, lsize=11.5, mono=False):
        self.rect(x, y, w, h, fill)
        self.text(x + w / 2, y + 20, title, size, 700, "middle")
        for i, l in enumerate(lines):
            self.text(x + w / 2, y + 38 + 16 * i, l, lsize, 400, "middle", QUIET, mono)


    # ---- RTL symbols -----------------------------------------------------
    def flop(self, x, y, name, w=74, h=58, en=None):
        """D flip-flop: D on the left at y+20, Q on the right at y+20, clock at the bottom."""
        self.rect(x, y, w, h, "#fff", rx=3)
        self.text(x + 6, y + 24, "D", 11, 600)
        self.text(x + w - 6, y + 24, "Q", 11, 600, "end")
        self.p.append(f'<path d="M{x} {y+h-16} L{x+9} {y+h-10} L{x} {y+h-4}" fill="none" stroke="{EDGE}" stroke-width="1.2"/>')
        if en:
            self.text(x + 6, y + 44, "EN", 10, 600)
        self.text(x + w / 2, y - 6, name, 11.5, 700, "middle")

    def mux(self, x, y, h=56, top="1", bot="0"):
        """2:1 mux, inputs at y+14 and y+h-14 on the left, output at y+h/2 on the right, select at the bottom."""
        self.p.append(f'<polygon points="{x},{y} {x+28},{y+12} {x+28},{y+h-12} {x},{y+h}" fill="#fff" stroke="{EDGE}" stroke-width="1.4"/>')
        self.text(x + 5, y + 18, top, 10, 600)
        self.text(x + 5, y + h - 10, bot, 10, 600)

    def and_g(self, x, y, h=36):
        r = h / 2
        self.p.append(f'<path d="M{x} {y} H{x+18} A{r} {r} 0 0 1 {x+18} {y+h} H{x} Z" fill="#fff" stroke="{EDGE}" stroke-width="1.4"/>')

    def or_g(self, x, y, h=36):
        self.p.append(f'<path d="M{x} {y} Q{x+12} {y+h/2} {x} {y+h} Q{x+30} {y+h} {x+44} {y+h/2} Q{x+30} {y} {x} {y} Z" fill="#fff" stroke="{EDGE}" stroke-width="1.4"/>')

    def bubble(self, x, y):
        self.p.append(f'<circle cx="{x}" cy="{y}" r="4" fill="#fff" stroke="{EDGE}" stroke-width="1.4"/>')

    def op(self, x, y, sym, w=None, h=34):
        """operator box (comparator, adder ...) centred on its left edge mid-height y"""
        w = w or max(34, 8 + 7 * len(sym))
        self.rect(x, y - h / 2, w, h, "#fff", rx=4)
        self.text(x + w / 2, y + 4, sym, 11.5, 700, "middle", mono=True)
        return x + w

    def wire(self, pts, arrow=True, color=EDGE):
        self.line(pts, arrow_end=arrow, color=color, sw=1.3)

    def sig(self, x, y, name, anchor="end", color=INK):
        self.text(x, y + 4, name, 11.5, 600, anchor, color, mono=True)

    def save(self, name):
        (OUT / name).write_text("\n".join(self.p + ["</svg>"]) + "\n", encoding="utf-8")



def pinout():
    s = Svg(900, 520, "apb_uart_top pinout")
    s.text(450, 34, "apb_uart_top — I/O pins", 18, 700, "middle")
    bx, by, bw, bh = 340, 60, 220, 430
    s.rect(bx, by, bw, bh, "#f8fafc", sw=2)
    s.text(bx + bw / 2, by + bh / 2 - 6, "apb_uart_top", 17, 700, "middle")
    s.text(bx + bw / 2, by + bh / 2 + 14, "APB3 UART, 8N1", 12, 400, "middle", QUIET)

    def pin(side, y, name, width, direction):
        if side == "L":
            x0, x1 = 190, bx
            s.line([(x0, y), (x1, y)] if direction == "in" else [(x1, y), (x0, y)])
            s.text(x0 - 8, y + 4, name, 12.5, 600, "end", mono=True)
            s.text(bx + 8, y + 4, width, 11, 400, "start", QUIET, mono=True)
        else:
            x0, x1 = bx + bw, bx + bw + 140
            s.line([(x1, y), (x0, y)] if direction == "in" else [(x0, y), (x1, y)])
            s.text(x1 + 8, y + 4, name, 12.5, 600, "start", mono=True)
            s.text(bx + bw - 8, y + 4, width, 11, 400, "end", QUIET, mono=True)

    def group(side, y0, y1, label, fill):
        x = 20 if side == "L" else bx + bw + 150
        s.rect(x, y0, 160 if side == "L" else 170, y1 - y0, fill, stroke="#cbd5e1", sw=1, rx=6)
        s.text(x + 8, y0 + 15, label, 11, 700, "start", QUIET)

    group("L", 72, 140, "Clock / reset", C_CSR)
    pin("L", 102, "clk", "1", "in"); pin("L", 126, "rst_n", "1", "in")
    group("L", 158, 418, "APB3 slave", C_IN)
    for i, (n, w, d) in enumerate([("psel", "1", "in"), ("penable", "1", "in"), ("pwrite", "1", "in"),
                                   ("paddr", "[7:0]", "in"), ("pwdata", "[31:0]", "in"),
                                   ("prdata", "[31:0]", "out"), ("pready", "1", "out"), ("pslverr", "1", "out")]):
        pin("L", 188 + 29 * i, n, w, d)
    group("R", 158, 250, "Serial line", C_EG)
    pin("R", 190, "uart_txd", "1", "out"); pin("R", 222, "uart_rxd", "1", "in")
    group("R", 270, 320, "Interrupt", C_MAC)
    pin("R", 300, "irq", "1", "out")
    s.text(580, 380, "clk: 50 MHz in the testbench", 11.5, 400, "start", QUIET)
    s.text(580, 400, "rst_n: active-low, asynchronous", 11.5, 400, "start", QUIET)
    s.text(580, 420, "uart_txd / uart_rxd idle high", 11.5, 400, "start", QUIET)
    s.text(580, 440, "pready tied to 1 (no wait states)", 11.5, 400, "start", QUIET)
    s.save("pinout.svg")


def block():
    s = Svg(1100, 530, "apb_uart_top block diagram")
    s.text(550, 34, "apb_uart_top — block diagram", 18, 700, "middle")
    s.box(40, 80, 230, 300, "apb_uart_regs", ["APB3 decode, PSLVERR", "", "CTRL  (TX_EN RX_EN LOOPBACK)", "BAUD_DIV[15:0]", "INT_EN[3:0]",
                                             "STATUS (FIFO flags, counts)", "INT_STATUS", "  TX_EMPTY, RX_AVAIL (level)",
                                             "  RX_OVERRUN, FRAME_ERR (W1C)", "", "irq = |(INT_STATUS & INT_EN)"], C_CSR)
    s.line([(4, 230), (40, 230)]); s.text(8, 222, "APB", 11, 700, "start", QUIET)
    s.line([(155, 380), (155, 420)]); s.text(163, 414, "irq", 11, 700, "start", QUIET)
    # TX path
    s.box(350, 80, 180, 80, "TX FIFO 16 × 8", ["push: write TXDATA", "full → PSLVERR"], C_IN)
    s.box(600, 80, 200, 80, "uart_tx", ["IDLE→START→DATA×8→STOP", "16 ticks per bit"], C_EG)
    s.line([(270, 120), (350, 120)]); s.text(310, 112, "tx_push", 11, 600, "middle", QUIET)
    s.line([(530, 120), (600, 120)]); s.text(565, 112, "pop", 11, 600, "middle", QUIET)
    s.text(500, 184, "tx_start = TX_EN & !empty & !busy", 10.5, 400, "middle", QUIET, mono=True)
    s.poly([(870, 92), (900, 104), (900, 136), (870, 148)], "#fff")
    s.text(880, 124, "", 1)
    s.line([(800, 120), (870, 120)])
    s.line([(900, 120), (1080, 120)]); s.text(1080, 112, "uart_txd", 11.5, 700, "end", mono=True)
    s.text(885, 168, "LOOPBACK ? 1 : txd", 10.5, 400, "middle", QUIET, mono=True)
    # baud
    s.box(600, 210, 200, 70, "uart_baud_gen", ["tick every BAUD_DIV+1 clk", "= 16 × baud rate"], C_MAC)
    s.line([(700, 210), (700, 160)]); s.line([(700, 280), (700, 330)])
    s.text(708, 190, "tick", 11, 600, "start", QUIET); s.text(708, 310, "tick", 11, 600, "start", QUIET)
    s.line([(270, 245), (600, 245)]); s.text(435, 237, "BAUD_DIV", 11, 600, "middle", QUIET)
    # RX path
    s.box(600, 330, 200, 90, "uart_rx", ["2-FF sync, falling edge", "start checked at tick 8", "data/stop sampled mid-bit"], C_EG)
    s.box(350, 335, 180, 80, "RX FIFO 16 × 8", ["pop: read RXDATA", "empty → PSLVERR"], C_IN)
    s.line([(600, 375), (530, 375)]); s.text(565, 367, "push", 11, 600, "middle", QUIET)
    s.line([(350, 375), (270, 375)]); s.text(310, 367, "rx_rdata", 11, 600, "middle", QUIET)
    s.poly([(900, 348), (870, 360), (870, 392), (900, 404)], "#fff")
    s.line([(1080, 390), (900, 390)]); s.text(1080, 410, "uart_rxd", 11.5, 700, "end", mono=True)
    s.line([(870, 376), (800, 376)])
    s.line([(830, 120), (830, 300), (885, 300), (885, 354)], color=QUIET, dash="5 4")
    s.text(838, 290, "loopback path", 10.5, 400, "start", QUIET)
    s.text(885, 430, "!RX_EN ? 1 : LOOPBACK ? txd : uart_rxd", 10.5, 400, "middle", QUIET, mono=True)
    s.text(565, 488, "push = valid & !frame_err & !full", 10.5, 400, "middle", QUIET, mono=True)
    s.text(565, 506, "overrun = valid & !frame_err & full   ·   frame_err event = valid & frame_err", 10.5, 400, "middle", QUIET, mono=True)
    s.line([(540, 455), (270, 455), (270, 380)], color=QUIET, dash="5 4")
    s.text(300, 448, "events", 10.5, 400, "start", QUIET)
    s.save("block_diagram.svg")


def tb_arch():
    s = Svg(1060, 520, "testbench architecture")
    s.text(530, 34, "Testbench architecture (class-based, mailbox connected)", 18, 700, "middle")
    s.rect(20, 56, 1020, 330, "#fafafa", "#94a3b8", 1.2)
    s.text(36, 78, "testbench (module)  →  test (base_test + 9 child tests, chosen by +TESTNAME)", 12.5, 700, "start", QUIET)
    s.rect(40, 92, 980, 280, "#fff", "#94a3b8", 1)
    s.text(56, 112, "environment", 12.5, 700, "start", QUIET)
    s.box(70, 130, 170, 70, "stimulus", ["send_tx / send_rx", "gen_tx / gen_rx / gen_random"], C_TB, lsize=10.5)
    s.box(330, 130, 190, 70, "driver", ["TX: APB write TXDATA", "RX: bit-bang uart_rxd + read"], C_IN, lsize=10.5)
    s.box(610, 130, 190, 70, "monitor", ["decode uart_txd frames", "catch APB reads of RXDATA"], C_EG, lsize=10.5)
    s.box(610, 260, 190, 80, "scoreboard", ["TX / RX queues, in order", "bad-stop frames must drop", "check() + coverage bins"], C_ENG, lsize=10.5)
    s.line([(240, 165), (330, 165)]); s.text(285, 157, "s2d_mb", 11, 700, "middle", QUIET, mono=True)
    s.line([(155, 200), (155, 300), (610, 300)]); s.text(380, 292, "s2s_mb (expected)", 11, 700, "middle", QUIET, mono=True)
    s.line([(705, 200), (705, 260)]); s.text(713, 236, "m2s_mb (actual)", 11, 700, "start", QUIET, mono=True)
    s.box(860, 150, 140, 60, "test tasks", ["write_reg / check_reg", "expect_tx / expect_rx"], "#fff", lsize=10.5)
    s.line([(860, 180), (800, 180)], color=QUIET, dash="5 4")
    s.rect(330, 430, 470, 60, "#f8fafc", EDGE, 2)
    s.text(565, 466, "uart_if  →  DUT apb_uart_top", 14, 700, "middle")
    s.line([(425, 200), (425, 430)], arrow_start=False); s.text(433, 420, "APB + uart_rxd", 11, 600, "start", QUIET)
    s.line([(760, 430), (760, 200)]); s.text(768, 420, "uart_txd + APB", 11, 600, "start", QUIET)
    s.save("tb_arch.svg")


def frame():
    s = Svg(1060, 300, "UART 8N1 frame")
    s.text(530, 32, "8N1 frame on uart_txd / uart_rxd (LSB first) and RX sampling", 17, 700, "middle")
    x0, bw, hi, lo = 80, 80, 90, 140
    labels = ["idle", "start", "D0", "D1", "D2", "D3", "D4", "D5", "D6", "D7", "stop"]
    bits = [1, 0, 1, 0, 1, 1, 0, 0, 1, 0, 1]   # 0x4D = 0100_1101 -> LSB first 1,0,1,1,0,0,1,0
    bits = [1, 0, 1, 0, 1, 1, 0, 0, 1, 0, 1]
    data = 0x4D
    bits = [1, 0] + [(data >> i) & 1 for i in range(8)] + [1]
    pts = []
    for i, b in enumerate(bits):
        y = hi if b else lo
        x = x0 + i * bw
        pts += [(x, y), (x + bw, y)]
    d = "M" + " L".join(f"{x} {y}" for x, y in pts)
    s.p.append(f'<path d="{d}" fill="none" stroke="{INK}" stroke-width="2"/>')
    for i, lab in enumerate(labels):
        x = x0 + i * bw
        s.line([(x, 70), (x, 160)], arrow_end=False, color="#cbd5e1", sw=1)
        s.text(x + bw / 2, 66, lab, 12, 600, "middle")
        if 2 <= i <= 9:
            s.text(x + bw / 2, 178, str(bits[i]), 12, 600, "middle", QUIET, mono=True)
        if 1 <= i <= 10:
            s.p.append(f'<circle cx="{x + bw / 2}" cy="{hi if bits[i] else lo}" r="5" fill="{C_EG}" stroke="#15803d" stroke-width="1.5"/>')
    s.text(x0 + 11 * bw + 8, 120, "", 1)
    s.text(530, 210, "data = 8'h4D, sent LSB first. One bit = 16 ticks = 16 × (BAUD_DIV + 1) clock cycles.", 12, 400, "middle", QUIET)
    s.text(530, 232, "● sample point: start bit re-checked after 8 ticks, then every 16 ticks (middle of each bit).", 12, 400, "middle", QUIET)
    s.text(530, 254, "Stop bit sampled as 0 → FRAME_ERR, byte dropped.  RX FIFO full when a byte completes → RX_OVERRUN, byte dropped.", 12, 400, "middle", QUIET)
    s.save("uart_frame.svg")


if __name__ == "__main__":
    pinout(); block(); tb_arch(); frame()
    print("written:", ", ".join(p.name for p in sorted(OUT.glob("*.svg"))))
