//
//  KyakSecret.swift
//  KyakContainer
//
//  Shh.
//

import SwiftUI

struct KyakSecretButton: View {
    @State private var open = false

    var body: some View {
        Section {
            Button {
                open = true
            } label: {
                Text("🤫 Do not press")
                    .frame(maxWidth: .infinity)
            }
            .fullScreenCover(isPresented: $open) {
                RunnerScreen(html: Self.game)
            }
        }
    }

    static let game = #"""
    <!doctype html><meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1, user-scalable=no, viewport-fit=cover">
    <style>html,body{margin:0;height:100%;overflow:hidden;background:#1565a8;touch-action:none}canvas{display:block}</style>
    <canvas></canvas>
    <script>
    const c = document.querySelector("canvas"), g = c.getContext("2d");
    let w, h, x, target, things, score, speed, over = true, tick = 0;
    let best = +localStorage.getItem("kyakBest") || 0;
    function size() { w = c.width = innerWidth; h = c.height = innerHeight; }
    addEventListener("resize", size); size();
    function start() { x = target = w / 2; things = []; score = 0; speed = 4; over = false; }
    addEventListener("pointerdown", e => { if (over) start(); target = e.clientX; });
    addEventListener("pointermove", e => target = e.clientX);
    function text(t, y, s) { g.font = "bold " + s + "px system-ui"; g.textAlign = "center"; g.fillStyle = "#fff"; g.fillText(t, w / 2, y); }
    function frame() {
      tick++;
      g.fillStyle = "#1565a8"; g.fillRect(0, 0, w, h);
      g.fillStyle = "#ffffff22";
      for (let i = 0; i < 20; i++) g.fillRect((i * 97) % w, (i * 151 + tick * 3) % h, 30, 3);
      const y = h - 130;
      if (!over) {
        x += (target - x) * 0.15;
        speed += 0.002;
        if (tick % 28 === 0) things.push({ x: 20 + Math.random() * (w - 40), y: -40, heart: Math.random() < 0.25 });
        for (const t of things) {
          t.y += speed;
          if (Math.hypot(t.x - x, t.y - y) < 36) {
            if (t.heart) { score += 5; t.y = h * 2; }
            else { over = true; best = Math.max(best, score); localStorage.setItem("kyakBest", best); }
          }
        }
        things = things.filter(t => t.y < h + 40);
        if (tick % 60 === 0) score++;
      }
      g.textAlign = "center"; g.textBaseline = "middle"; g.font = "36px system-ui"; g.fillStyle = "#fff";
      for (const t of things || []) g.fillText(t.heart ? "💛" : "🪨", t.x, t.y);
      g.fillStyle = "#ffe066"; g.beginPath(); g.ellipse(x || w / 2, y, 14, 42, 0, 0, 7); g.fill();
      g.fillStyle = "#333"; g.beginPath(); g.arc(x || w / 2, y, 9, 0, 7); g.fill();
      g.save(); g.translate(x || w / 2, y); g.rotate(Math.sin(tick / 8) / 3); g.fillRect(-34, -2, 68, 4); g.restore();
      if (over) {
        text("You found Kyak Rapids!", h / 3, 24);
        text(score === undefined ? "Tap to paddle" : "Score " + score + " · tap to retry", h / 3 + 36, 18);
        text("Best " + best, h / 3 + 66, 15);
      } else text(score, 70, 32);
      requestAnimationFrame(frame);
    }
    frame();
    </script>
    """#
}
