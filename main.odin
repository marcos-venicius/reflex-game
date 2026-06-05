package main

import rl "vendor:raylib"
import "core:math/rand"
import "core:math"
import "core:fmt"
import "core:time"

Ball :: struct {
  x, y, vx, vy, r, created_at, lifetime: f64
}

Particle :: struct {
  x, y, r, vx, vy, created_at, lifetime: f64,
  color: rl.Color
}

MAX_BALL_RADIUS :: 20

main :: proc () {
  rl.InitWindow(800, 800, nil)

  w := rl.GetScreenWidth()
  h := rl.GetScreenHeight()

  ball_lifetime : f64 = 1.5

  ball := spawn_ball(w, h)
  particles := make(map[i64][dynamic]Particle)

  distractions: [dynamic]Ball

  points := 0

  rl.SetTargetFPS(144)

  red := false
  red_start : f64 = 0
  red_lifetime : f64 = 0.3
  velocity_y := 0.0
  velocity_x := 0.0

  for !rl.WindowShouldClose() {
    if rl.IsKeyPressed(.Q) {
      break
    }

    ball.x += velocity_x
    ball.y += velocity_y

    if ball.x + MAX_BALL_RADIUS >= f64(w) {
      ball.x = f64(w) - MAX_BALL_RADIUS
      velocity_x = -velocity_x
    }

    if ball.x - MAX_BALL_RADIUS < 0 {
      ball.x = MAX_BALL_RADIUS
      velocity_x = velocity_x * -1
    }

    if ball.y + MAX_BALL_RADIUS >= f64(h) {
      ball.y = f64(h) - MAX_BALL_RADIUS
      velocity_y = -velocity_y
    }

    if ball.y - MAX_BALL_RADIUS < 0 {
      ball.y = MAX_BALL_RADIUS
      velocity_y = velocity_y * -1
    }

    for &distraction in distractions {
      distraction.x += distraction.vx
      distraction.y += distraction.vy

      if distraction.x + MAX_BALL_RADIUS >= f64(w) {
        distraction.x = f64(w) - MAX_BALL_RADIUS
        distraction.vx = -distraction.vx
      }

      if distraction.x - MAX_BALL_RADIUS < 0 {
        distraction.x = MAX_BALL_RADIUS
        distraction.vx = distraction.vx * -1
      }

      if distraction.y + MAX_BALL_RADIUS >= f64(h) {
        distraction.y = f64(h) - MAX_BALL_RADIUS
        distraction.vy = -distraction.vy
      }

      if distraction.y - MAX_BALL_RADIUS < 0 {
        distraction.y = MAX_BALL_RADIUS
        distraction.vy = distraction.vy * -1
      }
    }

    // check if player clicked in the ball
    if rl.IsMouseButtonPressed(.LEFT) {
      p := rl.GetMousePosition()

      a := (f64(p.x) - ball.x)
      b := (f64(p.y) - ball.y)

      d := a * a + b * b
      r := ball.r * ball.r

      if d < r {
        points += 1

        if points % 10 == 0 && points != 0 {
          velocity_y += 0.5
          ball_lifetime += 0.3

          particles[time.to_unix_seconds(time.now())] = spawn_particles(ball.x, ball.y)
        }

        if points % 15 == 0 && points != 0 {
          velocity_x += 0.5

          append(&distractions, spawn_ball(w, h))
        }

        ball = spawn_ball(w, h)
      }
    }

    tick := f64(time.to_unix_seconds(time.now()))

    if tick >= ball.created_at + ball_lifetime {
      ball = spawn_ball(w, h)

      points -= 1
      red = true
      red_start = f64(time.to_unix_seconds(time.now()))
    }

    rl.BeginDrawing()
    if red {
      rl.ClearBackground(rl.RED)

      if tick >= red_start + red_lifetime {
        red = false
      }
    } else {
      rl.ClearBackground(rl.Color{ 20, 20, 20, 255 })
    }

    for distraction in distractions {
      rl.DrawCircle(i32(distraction.x), i32(distraction.y), f32(distraction.r), rl.GRAY)
    }

    rl.DrawCircle(i32(ball.x), i32(ball.y), f32(ball.r), rl.WHITE)

    for key, cluster in particles {
      has_alive := false

      for &p in cluster {
        if tick > p.created_at + p.lifetime {
          continue
        }

        has_alive = true

        p.x += p.vx
        p.y += p.vy
        p.r -= 0.01

        rl.DrawCircle(i32(p.x), i32(p.y), f32(p.r), p.color)
      }

      if !has_alive {
        delete_key(&particles, key)
      }
    }

    if rl.IsMouseButtonDown(.LEFT) {
      p := rl.GetMousePosition()

      rl.DrawCircle(i32(p.x), i32(p.y), f32(ball.r / 3), rl.MAGENTA)
    }

    s := fmt.ctprintf("points: %d", points)

    rl.DrawText(s, 10, 10, 15, rl.WHITE)

    rl.EndDrawing()
  }

  rl.CloseWindow()
}

spawn_ball :: proc(screen_width, screen_height: i32) -> Ball {
  min_w := MAX_BALL_RADIUS * 2
  max_w := int(screen_width) - MAX_BALL_RADIUS * 2

  min_h := MAX_BALL_RADIUS * 2
  max_h := int(screen_height) - MAX_BALL_RADIUS * 2


  vx := f64(rand.int_max(100)) / 100.0
  vy := f64(rand.int_max(100)) / 100.0

  return Ball{
    x = f64(rand.int_max(max_w - min_w + 1) + min_w),
    y = f64(rand.int_max(max_h - min_h + 1) + min_h),
    vx = vx,
    vy = vy,
    r = 20,
    created_at = f64(time.to_unix_seconds(time.now()))
  }
}

spawn_particles :: proc(x, y: f64) -> [dynamic]Particle {
  N :: 35

  particles: [dynamic]Particle

  angle_step := (math.PI * 2) / N
  initial_speed := 0.6

  colors : []rl.Color = {
    rl.PURPLE,
    rl.VIOLET,
    rl.YELLOW,
    rl.ORANGE,
    rl.LIME,
    rl.WHITE
  }

  for i := 0; i < N; i += 1 {
    angle := f64(i) * angle_step

    created_at := f64(time.to_unix_seconds(time.now()))

    m := f64(8)
    r := f64(rand.int_max(int(m)))

    speed := initial_speed + (m / r)

    append(&particles, Particle{
      x = x + f64(r),
      y = y - f64(r),
      vx = speed * math.cos(angle),
      vy = speed * math.sin(angle),
      r = 3,
      color = colors[i % len(colors)],
      created_at = created_at,
      lifetime = 1.5 // seconds
    })
  }

  return particles
}
