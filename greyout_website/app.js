/* ═══════════════════════════════════════════════════════════════════════════
   GREYOUT WEBSITE — RETRO ARCADE & INTERACTIVE ENGINE
   ═══════════════════════════════════════════════════════════════════════════ */

(() => {
  'use strict';

  const VIBE_LEVELS = [
    { name: 'INIT', minScore: 0 },
    { name: 'CHILL', minScore: 100 },
    { name: 'LOCKED IN', minScore: 250 },
    { name: 'ELECTRIC', minScore: 450 },
    { name: 'UNREAL', minScore: 700 },
    { name: 'LEGENDARY', minScore: 1000 },
  ];

  // ── Web Audio 8-Bit Chiptune Synthesizer ──
  const RetroAudio = {
    ctx: null,
    enabled: false,

    ensureContext() {
      if (!this.ctx) {
        const AudioCtx = window.AudioContext || window.webkitAudioContext;
        if (AudioCtx) this.ctx = new AudioCtx();
      }
      if (this.ctx && this.ctx.state === 'suspended') {
        this.ctx.resume().catch(() => {});
      }
    },

    playTone(freq, duration, type = 'square', startTimeOffset = 0, gainVal = 0.06) {
      if (!this.enabled) return;
      this.ensureContext();
      if (!this.ctx) return;

      const now = this.ctx.currentTime + startTimeOffset;
      const osc = this.ctx.createOscillator();
      const gain = this.ctx.createGain();
      osc.type = type;
      osc.frequency.setValueAtTime(freq, now);
      gain.gain.setValueAtTime(gainVal, now);
      gain.gain.exponentialRampToValueAtTime(0.001, now + duration);
      osc.connect(gain);
      gain.connect(this.ctx.destination);
      osc.start(now);
      osc.stop(now + duration);
    },

    coin() {
      this.playTone(987.77, 0.08, 'square', 0, 0.06);
      this.playTone(1318.51, 0.22, 'square', 0.08, 0.06);
    },

    powerup() {
      const notes = [523.25, 659.25, 783.99, 1046.5];
      notes.forEach((n, idx) => this.playTone(n, 0.09, 'triangle', idx * 0.055, 0.07));
    },

    hit() {
      this.playTone(220, 0.12, 'sawtooth', 0, 0.07);
      this.playTone(130, 0.22, 'sawtooth', 0.09, 0.07);
    },

    step() {
      this.playTone(440, 0.045, 'square', 0, 0.03);
    },
  };

  // ── Toast Helper ──
  let toastTimer = null;
  function showToast(msg) {
    const el = document.getElementById('pixel-toast');
    if (!el) return;
    el.textContent = msg;
    el.classList.add('show');
    clearTimeout(toastTimer);
    toastTimer = setTimeout(() => el.classList.remove('show'), 2600);
  }

  // ── System Default Theme + Controls ──
  function initThemeAndControls() {
    const root = document.documentElement;
    const saved = localStorage.getItem('greyout_web_theme');
    const prefersDark = window.matchMedia && window.matchMedia('(prefers-color-scheme: dark)').matches;
    const initialTheme = saved || (prefersDark ? 'dark' : 'light');
    root.setAttribute('data-theme', initialTheme);

    document.getElementById('btn-theme-toggle')?.addEventListener('click', () => {
      const next = root.getAttribute('data-theme') === 'dark' ? 'light' : 'dark';
      root.setAttribute('data-theme', next);
      localStorage.setItem('greyout_web_theme', next);
      RetroAudio.step();
      showToast(`THEME SWITCHED → ${next.toUpperCase()} MODE`);
    });

    const crtOverlay = document.getElementById('crt-overlay');
    const crtBtn = document.getElementById('btn-crt-toggle');
    crtBtn?.addEventListener('click', () => {
      const on = crtOverlay.classList.toggle('active');
      crtBtn.classList.toggle('is-on', on);
      RetroAudio.step();
      showToast(`CRT SCANLINES: ${on ? 'ON' : 'OFF'}`);
    });

    const sfxBtn = document.getElementById('btn-sfx-toggle');
    const sfxIcon = document.getElementById('sfx-icon');
    sfxBtn?.addEventListener('click', () => {
      RetroAudio.enabled = !RetroAudio.enabled;
      sfxBtn.classList.toggle('is-on', RetroAudio.enabled);
      if (sfxIcon) sfxIcon.textContent = RetroAudio.enabled ? '🔊' : '🔇';
      if (RetroAudio.enabled) {
        RetroAudio.coin();
        showToast('8-BIT RETRO SFX ENABLED');
      } else {
        showToast('RETRO SFX MUTED');
      }
    });
  }

  // ── Retro Boot / App Splash Sequence ──
  function initBootSequence() {
    const bootEl = document.getElementById('boot-screen');
    const fill = document.getElementById('boot-progress-fill');
    const statusText = document.getElementById('boot-status-text');
    if (!bootEl) return;

    let timer = null;
    let dismissed = false;

    const closeBoot = (withSound = false) => {
      if (dismissed) return;
      dismissed = true;
      clearInterval(timer);
      if (withSound) RetroAudio.powerup();
      bootEl.classList.add('hidden');
    };

    const runBoot = () => {
      dismissed = false;
      bootEl.classList.remove('hidden');
      let pct = 0;
      if (fill) fill.style.width = '0%';
      if (statusText) statusText.textContent = 'INITIALIZING ENCRYPTED NODE...';

      clearInterval(timer);
      timer = setInterval(() => {
        pct += 8;
        if (fill) fill.style.width = `${Math.min(pct, 100)}%`;
        if (pct >= 40 && pct < 75 && statusText) {
          statusText.textContent = 'LOADING ZERO-LOG MODULES...';
        } else if (pct >= 75 && pct < 100 && statusText) {
          statusText.textContent = 'CONNECTING ANON FREQUENCY...';
        }
        if (pct >= 100) {
          if (statusText) statusText.textContent = 'NODE ONLINE // PRESS START';
          clearInterval(timer);
          setTimeout(() => closeBoot(false), 550);
        }
      }, 95);
    };

    document.getElementById('btn-skip-intro')?.addEventListener('click', () => closeBoot(true));
    document.getElementById('btn-enter-site')?.addEventListener('click', () => closeBoot(true));
    document.getElementById('btn-replay-intro')?.addEventListener('click', () => {
      RetroAudio.coin();
      runBoot();
    });
    window.addEventListener('keydown', (e) => {
      if (e.key === 'Escape' && !dismissed) closeBoot(false);
    });

    runBoot();
  }

  // ── Fullscreen Interactive Retro Pixel Starfield & Sparks ──
  function initRetroCanvas() {
    const canvas = document.getElementById('retro-canvas');
    if (!canvas) return;
    const ctx = canvas.getContext('2d');
    if (!ctx) return;

    const palette = ['#7C3AED', '#D3F000', '#FF2E93', '#10B981', '#D2BBFF'];
    let w = (canvas.width = window.innerWidth);
    let h = (canvas.height = window.innerHeight);
    let pointer = { x: w / 2, y: h / 2 };

    const particles = Array.from({ length: 48 }, () => ({
      x: Math.random() * w,
      y: Math.random() * h,
      size: Math.random() < 0.65 ? 4 : 6,
      speedY: 0.25 + Math.random() * 0.55,
      color: palette[Math.floor(Math.random() * palette.length)],
      alpha: 0.22 + Math.random() * 0.45,
    }));

    const resizeCanvas = () => {
      w = canvas.width = window.innerWidth;
      h = canvas.height = window.innerHeight;
    };
    window.addEventListener('resize', resizeCanvas);
    window.addEventListener('orientationchange', () => setTimeout(resizeCanvas, 120));

    window.addEventListener('mousemove', (e) => {
      pointer.x = e.clientX;
      pointer.y = e.clientY;
    });

    window.addEventListener('touchmove', (e) => {
      if (e.touches && e.touches[0]) {
        pointer.x = e.touches[0].clientX;
        pointer.y = e.touches[0].clientY;
      }
    }, { passive: true });

    function frame() {
      ctx.clearRect(0, 0, w, h);

      // Subtle retro wireframe perspective horizon at the bottom
      ctx.save();
      ctx.strokeStyle = 'rgba(124, 58, 237, 0.16)';
      ctx.lineWidth = 1;
      const horizonY = h * 0.72;
      for (let i = -8; i <= 8; i++) {
        ctx.beginPath();
        ctx.moveTo(w / 2 + i * 32, horizonY);
        ctx.lineTo(w / 2 + i * 210 + (pointer.x - w / 2) * 0.05, h);
        ctx.stroke();
      }
      ctx.restore();

      for (const p of particles) {
        p.y -= p.speedY;
        if (p.y < -10) {
          p.y = h + 10;
          p.x = Math.random() * w;
        }
        const dx = p.x - pointer.x;
        const dy = p.y - pointer.y;
        const dist = Math.hypot(dx, dy);
        const boost = dist < 140 ? (140 - dist) / 140 : 0;

        ctx.globalAlpha = Math.min(1, p.alpha + boost * 0.45);
        ctx.fillStyle = p.color;
        ctx.fillRect(Math.round(p.x), Math.round(p.y), p.size + boost * 2, p.size + boost * 2);
      }
      ctx.globalAlpha = 1;
      requestAnimationFrame(frame);
    }

    requestAnimationFrame(frame);
  }

  // ── Console Cartridge Mockup Simulator ──
  function initConsoleSimulator() {
    const tabs = document.querySelectorAll('.sim-tab');
    const panels = document.querySelectorAll('.sim-panel');

    tabs.forEach((tab) => {
      tab.addEventListener('click', () => {
        const key = tab.dataset.sim;
        tabs.forEach((t) => {
          t.classList.toggle('active', t === tab);
          t.setAttribute('aria-selected', t === tab ? 'true' : 'false');
        });
        panels.forEach((p) => p.classList.toggle('active', p.id === `sim-${key}`));
        RetroAudio.step();
      });
    });

    const likeBtn = document.getElementById('btn-sim-like');
    const likeCount = document.getElementById('sim-like-count');
    let liked = false;
    likeBtn?.addEventListener('click', () => {
      if (!likeCount) return;
      const cur = parseInt(likeCount.textContent || '42', 10);
      liked = !liked;
      likeCount.textContent = String(liked ? cur + 1 : cur - 1);
      RetroAudio.coin();
    });

    const postInput = document.getElementById('sim-confession-input');
    const feedText = document.getElementById('sim-feed-text');
    document.getElementById('btn-sim-post')?.addEventListener('click', () => {
      const val = postInput?.value.trim();
      if (!val) {
        showToast('TYPE SOMETHING TO DROP AN ANON VIBE');
        return;
      }
      if (feedText) feedText.textContent = val;
      if (postInput) postInput.value = '';
      RetroAudio.powerup();
      showToast('POSTED AS @NEON_GHOST (+10 XP)');
    });

    const compatPct = document.getElementById('sim-compat-pct');
    document.getElementById('btn-reroll-match')?.addEventListener('click', () => {
      if (compatPct) {
        compatPct.textContent = String(84 + Math.floor(Math.random() * 16));
      }
      RetroAudio.coin();
    });
  }

  // ── Playable Mini Retro Game: ZERO-LOG DEFENDER ──
  function initArcadeGame() {
    const canvas = document.getElementById('vibe-game-canvas');
    const overlay = document.getElementById('game-overlay');
    const startBtn = document.getElementById('btn-game-start');
    const scoreEl = document.getElementById('game-score');
    const bestEl = document.getElementById('game-best');
    const rankEl = document.getElementById('game-rank');
    const livesEl = document.getElementById('game-lives');
    const overlayTitle = document.getElementById('game-overlay-title');
    const overlaySub = document.getElementById('game-overlay-sub');
    if (!canvas || !overlay) return;

    const ctx = canvas.getContext('2d');
    if (!ctx) return;

    let bestScore = parseInt(localStorage.getItem('greyout_arcade_best') || '0', 10);
    if (bestEl) bestEl.textContent = String(bestScore).padStart(4, '0');

    const keys = { left: false, right: false };
    let running = false;
    let score = 0;
    let lives = 3;
    let items = [];
    let particles = [];
    let spawnCooldown = 0;
    const player = { x: 350, y: 294, w: 72, h: 24, speed: 6.4 };

    function vibeLevelForScore(s) {
      for (let i = VIBE_LEVELS.length - 1; i >= 0; i--) {
        if (s >= VIBE_LEVELS[i].minScore) return VIBE_LEVELS[i].name;
      }
      return 'INIT';
    }

    function updateHud() {
      if (scoreEl) scoreEl.textContent = String(score).padStart(4, '0');
      if (bestEl) bestEl.textContent = String(bestScore).padStart(4, '0');
      if (rankEl) rankEl.textContent = vibeLevelForScore(score);
      if (livesEl) livesEl.textContent = '❤️'.repeat(Math.max(0, lives)) || '💀';
    }

    function spawnBurst(x, y, color) {
      for (let i = 0; i < 10; i++) {
        particles.push({
          x,
          y,
          vx: (Math.random() - 0.5) * 5,
          vy: (Math.random() - 0.5) * 5,
          size: 4,
          life: 24,
          color,
        });
      }
    }

    function spawnDrop() {
      const r = Math.random();
      let type = 'heart';
      if (r < 0.28) type = 'leak';
      else if (r < 0.54) type = 'leaf';
      else if (r < 0.72) type = 'coin';

      const styles = {
        heart: { label: '💖', pts: 15, color: '#FF2E93' },
        leaf: { label: '🌿', pts: 20, color: '#10B981' },
        coin: { label: '⚡', pts: 30, color: '#D3F000' },
        leak: { label: '🚫', pts: -1, color: '#FF453A' },
      };

      const cfg = styles[type];
      items.push({
        x: 24 + Math.random() * (canvas.width - 48),
        y: -20,
        vy: 2.3 + Math.min(3.5, score / 140) + Math.random() * 1.4,
        type,
        label: cfg.label,
        pts: cfg.pts,
        color: cfg.color,
      });
    }

    function gameOver() {
      running = false;
      RetroAudio.hit();
      if (score > bestScore) {
        bestScore = score;
        localStorage.setItem('greyout_arcade_best', String(bestScore));
      }
      updateHud();
      if (overlayTitle) overlayTitle.textContent = `GAME OVER // ${vibeLevelForScore(score)}`;
      if (overlaySub) overlaySub.textContent = `FINAL SCORE: ${score} · HIGH SCORE: ${bestScore}`;
      if (startBtn) startBtn.textContent = 'PLAY AGAIN ▶';
      overlay.classList.remove('hidden');
    }

    function loop() {
      if (!running) return;

      if (keys.left) player.x -= player.speed;
      if (keys.right) player.x += player.speed;
      player.x = Math.max(10, Math.min(canvas.width - player.w - 10, player.x));

      spawnCooldown--;
      if (spawnCooldown <= 0) {
        spawnDrop();
        spawnCooldown = Math.max(20, 46 - Math.floor(score / 40));
      }

      // Draw retro playfield
      ctx.fillStyle = '#09090E';
      ctx.fillRect(0, 0, canvas.width, canvas.height);

      ctx.strokeStyle = 'rgba(124, 58, 237, 0.22)';
      ctx.lineWidth = 1;
      for (let gx = 0; gx < canvas.width; gx += 38) {
        ctx.beginPath();
        ctx.moveTo(gx, 0);
        ctx.lineTo(gx, canvas.height);
        ctx.stroke();
      }
      for (let gy = 0; gy < canvas.height; gy += 38) {
        ctx.beginPath();
        ctx.moveTo(0, gy);
        ctx.lineTo(canvas.width, gy);
        ctx.stroke();
      }

      // Update & draw drops
      for (let i = items.length - 1; i >= 0; i--) {
        const it = items[i];
        it.y += it.vy;

        ctx.fillStyle = it.color;
        ctx.fillRect(it.x - 14, it.y - 14, 28, 28);
        ctx.strokeStyle = '#000';
        ctx.lineWidth = 2;
        ctx.strokeRect(it.x - 14, it.y - 14, 28, 28);
        ctx.font = '16px sans-serif';
        ctx.textAlign = 'center';
        ctx.textBaseline = 'middle';
        ctx.fillText(it.label, it.x, it.y + 1);

        const hitPlayer =
          it.x + 14 > player.x &&
          it.x - 14 < player.x + player.w &&
          it.y + 14 > player.y &&
          it.y - 14 < player.y + player.h;

        if (hitPlayer) {
          spawnBurst(it.x, it.y, it.color);
          items.splice(i, 1);
          if (it.type === 'leak') {
            lives -= 1;
            RetroAudio.hit();
            updateHud();
            if (lives <= 0) {
              gameOver();
              return;
            }
          } else {
            score += it.pts;
            if (score > bestScore) {
              bestScore = score;
              localStorage.setItem('greyout_arcade_best', String(bestScore));
            }
            RetroAudio.coin();
            updateHud();
          }
          continue;
        }

        if (it.y > canvas.height + 24) {
          items.splice(i, 1);
        }
      }

      // Draw pixel particles
      for (let i = particles.length - 1; i >= 0; i--) {
        const p = particles[i];
        p.x += p.vx;
        p.y += p.vy;
        p.life--;
        ctx.fillStyle = p.color;
        ctx.fillRect(p.x, p.y, p.size, p.size);
        if (p.life <= 0) particles.splice(i, 1);
      }

      // Draw player shield (@ANON craft)
      ctx.fillStyle = '#000';
      ctx.fillRect(player.x + 3, player.y + 3, player.w, player.h);
      ctx.fillStyle = '#D3F000';
      ctx.fillRect(player.x, player.y, player.w, player.h);
      ctx.strokeStyle = '#000';
      ctx.lineWidth = 2.5;
      ctx.strokeRect(player.x, player.y, player.w, player.h);
      ctx.fillStyle = '#000';
      ctx.font = 'bold 11px "Space Mono", monospace';
      ctx.textAlign = 'center';
      ctx.textBaseline = 'middle';
      ctx.fillText('@ANON', player.x + player.w / 2, player.y + player.h / 2 + 1);

      requestAnimationFrame(loop);
    }

    function startGame() {
      score = 0;
      lives = 3;
      items = [];
      particles = [];
      player.x = (canvas.width - player.w) / 2;
      running = true;
      overlay.classList.add('hidden');
      updateHud();
      RetroAudio.powerup();
      requestAnimationFrame(loop);
    }

    startBtn?.addEventListener('click', startGame);

    window.addEventListener('keydown', (e) => {
      if (e.key === 'ArrowLeft' || e.key === 'a' || e.key === 'A') keys.left = true;
      if (e.key === 'ArrowRight' || e.key === 'd' || e.key === 'D') keys.right = true;
    });
    window.addEventListener('keyup', (e) => {
      if (e.key === 'ArrowLeft' || e.key === 'a' || e.key === 'A') keys.left = false;
      if (e.key === 'ArrowRight' || e.key === 'd' || e.key === 'D') keys.right = false;
    });

    const leftBtn = document.getElementById('btn-move-left');
    const rightBtn = document.getElementById('btn-move-right');
    const bindHold = (btn, dir) => {
      if (!btn) return;
      const on = () => (keys[dir] = true);
      const off = () => (keys[dir] = false);
      btn.addEventListener('mousedown', on);
      btn.addEventListener('touchstart', (e) => { e.preventDefault(); on(); }, { passive: false });
      window.addEventListener('mouseup', off);
      window.addEventListener('touchend', off);
      window.addEventListener('touchcancel', off);
    };
    bindHold(leftBtn, 'left');
    bindHold(rightBtn, 'right');

    const movePlayerToClientX = (clientX) => {
      if (!running) return;
      const rect = canvas.getBoundingClientRect();
      if (!rect.width) return;
      const relX = ((clientX - rect.left) / rect.width) * canvas.width;
      player.x = Math.max(10, Math.min(canvas.width - player.w - 10, relX - player.w / 2));
    };

    canvas.addEventListener('pointerdown', (e) => movePlayerToClientX(e.clientX));
    canvas.addEventListener('pointermove', (e) => movePlayerToClientX(e.clientX));
    canvas.addEventListener('touchstart', (e) => {
      if (e.touches && e.touches[0]) movePlayerToClientX(e.touches[0].clientX);
    }, { passive: true });
    canvas.addEventListener('touchmove', (e) => {
      if (e.touches && e.touches[0]) {
        if (running) e.preventDefault();
        movePlayerToClientX(e.touches[0].clientX);
      }
    }, { passive: false });
  }

  // ── Mobile Drawer + Scroll Reveal + Live Node Counter + Copy Support ──
  function initMisc() {
    const menuBtn = document.getElementById('btn-mobile-menu');
    const drawer = document.getElementById('mobile-drawer');
    if (menuBtn && drawer) {
      menuBtn.addEventListener('click', () => {
        const isOpen = drawer.classList.toggle('open');
        menuBtn.setAttribute('aria-expanded', isOpen ? 'true' : 'false');
        menuBtn.textContent = isOpen ? '✕' : '☰';
        RetroAudio.step();
      });
      drawer.querySelectorAll('a').forEach((link) => {
        link.addEventListener('click', () => {
          drawer.classList.remove('open');
          menuBtn.setAttribute('aria-expanded', 'false');
          menuBtn.textContent = '☰';
        });
      });
    }

    const reveals = document.querySelectorAll('.reveal');
    if ('IntersectionObserver' in window) {
      const obs = new IntersectionObserver(
        (entries) => {
          entries.forEach((entry) => {
            if (entry.isIntersecting) {
              entry.target.classList.add('visible');
              obs.unobserve(entry.target);
            }
          });
        },
        { threshold: 0.05, rootMargin: '0px 0px -20px 0px' }
      );
      reveals.forEach((el) => obs.observe(el));
    } else {
      reveals.forEach((el) => el.classList.add('visible'));
    }

    const nodeCount = document.getElementById('live-nodes-count');
    if (nodeCount) {
      setInterval(() => {
        const base = 412;
        nodeCount.textContent = String(base + Math.floor(Math.random() * 19));
      }, 3600);
    }

    document.querySelectorAll('[data-sfx]').forEach((el) => {
      el.addEventListener('click', () => {
        if (el.dataset.sfx === 'coin') RetroAudio.coin();
        else RetroAudio.powerup();
      });
    });

    const downloadBtn = document.getElementById('btn-download-app');
    if (downloadBtn) {
      const ua = navigator.userAgent || '';
      const isIos = /iPad|iPhone|iPod/.test(ua) || (navigator.platform === 'MacIntel' && navigator.maxTouchPoints > 1);
      const storeUrl = isIos
        ? 'https://apps.apple.com/search?term=GreyOut'
        : 'https://play.google.com/store/apps/details?id=com.greyout.app';
      downloadBtn.setAttribute('href', storeUrl);
    }

    document.getElementById('btn-contact-support')?.addEventListener('click', () => {
      RetroAudio.coin();
    });
  }

  document.addEventListener('DOMContentLoaded', () => {
    initThemeAndControls();
    initBootSequence();
    initRetroCanvas();
    initConsoleSimulator();
    initArcadeGame();
    initMisc();
  });
})();
