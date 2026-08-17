/* ═══════════════════════════════════════════════════════════════════
   VALORIC LANDING — INTERACTIVITY
   ═══════════════════════════════════════════════════════════════════ */
(function () {
  'use strict';

  /* ── TERMINAL TYPEWRITER ───────────────────────────────────────── */
  const terminalCmd = document.getElementById('terminal-cmd');
  const terminalInput = document.getElementById('terminal-input');
  const quickPrompts = document.querySelectorAll('.quick-prompt');

  const prompts = [
    'generate --target=micro-app "track daily team bandwidth"',
    'generate --target=micro-app "client portal with auth flow"',
    'generate --target=micro-app "recipe finder with filters"',
    'generate --target=micro-app "team chat with channels"',
  ];

  let typeIndex = 0;
  let charIndex = 0;
  let isDeleting = false;
  let typeTimer = null;

  function typeCommand() {
    if (!terminalCmd) return;
    const current = prompts[typeIndex];

    if (!isDeleting) {
      terminalCmd.textContent = current.slice(0, charIndex + 1);
      charIndex++;
      if (charIndex === current.length) {
        isDeleting = true;
        typeTimer = setTimeout(typeCommand, 2000);
        return;
      }
      typeTimer = setTimeout(typeCommand, 45 + Math.random() * 30);
    } else {
      terminalCmd.textContent = current.slice(0, charIndex - 1);
      charIndex--;
      if (charIndex === 0) {
        isDeleting = false;
        typeIndex = (typeIndex + 1) % prompts.length;
        typeTimer = setTimeout(typeCommand, 600);
        return;
      }
      typeTimer = setTimeout(typeCommand, 25);
    }
  }

  // Start typewriter after a short delay
  setTimeout(typeCommand, 1200);

  // Quick-prompt click → fill input + animate terminal
  quickPrompts.forEach(function (btn) {
    btn.addEventListener('click', function () {
      const prompt = btn.getAttribute('data-prompt');
      if (terminalInput) {
        terminalInput.value = prompt;
        terminalInput.focus();
      }
      if (terminalCmd) {
        // Clear existing typewriter
        clearTimeout(typeTimer);
        terminalCmd.textContent = 'generate --target=micro-app "' + prompt + '"';
      }
    });
  });

  // Terminal input — Enter key submits
  if (terminalInput) {
    terminalInput.addEventListener('keydown', function (e) {
      if (e.key === 'Enter' && terminalInput.value.trim()) {
        const val = terminalInput.value.trim();
        if (terminalCmd) {
          clearTimeout(typeTimer);
          terminalCmd.textContent = 'generate --target=micro-app "' + val + '"';
        }
        terminalInput.value = '';
      }
    });
  }

  /* ── PRICING TOGGLE ────────────────────────────────────────────── */
  const toggleBtns = document.querySelectorAll('.pricing__toggle-btn');
  const priceAmounts = document.querySelectorAll('.price-card__amount');

  toggleBtns.forEach(function (btn) {
    btn.addEventListener('click', function () {
      const period = btn.getAttribute('data-period');

      // Update active state
      toggleBtns.forEach(function (b) {
        b.classList.toggle('pricing__toggle-btn--active', b === btn);
      });

      // Update prices with a brief "recalculating" flicker
      priceAmounts.forEach(function (el) {
        const newPrice = el.getAttribute('data-' + period);
        if (newPrice) {
          el.style.opacity = '0.3';
          setTimeout(function () {
            el.textContent = '$' + newPrice;
            el.style.opacity = '1';
          }, 150);
        }
      });
    });
  });

  /* ── EXPORT CODE TABS ──────────────────────────────────────────── */
  const tabBtns = document.querySelectorAll('.export__tab');
  const tabPanels = document.querySelectorAll('.export__panel');

  tabBtns.forEach(function (btn) {
    btn.addEventListener('click', function () {
      const tab = btn.getAttribute('data-tab');

      tabBtns.forEach(function (b) {
        b.classList.toggle('export__tab--active', b === btn);
      });

      tabPanels.forEach(function (panel) {
        panel.classList.toggle('export__panel--active', panel.getAttribute('data-panel') === tab);
      });
    });
  });

  /* ── FAQ ACCORDION ─────────────────────────────────────────────── */
  const faqItems = document.querySelectorAll('.faq__item');

  faqItems.forEach(function (item) {
    const question = item.querySelector('.faq__question');
    const icon = item.querySelector('.faq__q-icon');

    question.addEventListener('click', function () {
      const isOpen = item.classList.contains('faq__item--open');

      // Close all others
      faqItems.forEach(function (other) {
        other.classList.remove('faq__item--open');
        other.querySelector('.faq__q-icon').textContent = '[+]';
      });

      // Toggle current
      if (!isOpen) {
        item.classList.add('faq__item--open');
        icon.textContent = '[−]';
      }
    });
  });

  /* ── SCROLL REVEAL ─────────────────────────────────────────────── */
  const revealElements = document.querySelectorAll(
    '.card, .price-card, .testimonial-card, .log-entry, .faq__item, .section-header'
  );

  // Add reveal class
  revealElements.forEach(function (el) {
    el.classList.add('reveal');
  });

  // Intersection Observer for reveal
  if ('IntersectionObserver' in window) {
    const revealObserver = new IntersectionObserver(
      function (entries) {
        entries.forEach(function (entry) {
          if (entry.isIntersecting) {
            entry.target.classList.add('reveal--visible');
            revealObserver.unobserve(entry.target);
          }
        });
      },
      { threshold: 0.1, rootMargin: '0px 0px -40px 0px' }
    );

    revealElements.forEach(function (el) {
      revealObserver.observe(el);
    });
  } else {
    // Fallback: just show everything
    revealElements.forEach(function (el) {
      el.classList.add('reveal--visible');
    });
  }

  /* ── TELEMETRY SIMULATION ──────────────────────────────────────── */
  // Subtle random fluctuation on telemetry values
  const telemetryValues = document.querySelectorAll('.telemetry__value');

  function jitterTelemetry() {
    const bootEl = document.querySelectorAll('.telemetry__item')[1]; // BOOT
    const memEl = document.querySelectorAll('.telemetry__item')[2]; // MEM

    if (bootEl) {
      const bootVal = bootEl.querySelector('.telemetry__value');
      if (bootVal) {
        const base = 38 + Math.floor(Math.random() * 12);
        bootVal.textContent = base + 'ms';
      }
    }

    if (memEl) {
      const memVal = memEl.querySelector('.telemetry__value');
      if (memVal) {
        const base = 10 + Math.floor(Math.random() * 6);
        memVal.textContent = base + 'MB';
      }
    }
  }

  setInterval(jitterTelemetry, 3000);

  /* ── LOG FEED AUTO-SCROLL ──────────────────────────────────────── */
  // Simulate new log entries appearing
  const logFeed = document.querySelector('.log-feed');
  const extraLogs = [
    { status: '[200 OK]', time: '14:14:33', msg: 'Bootcamp cohort shipped 12 apps in one week', dim: '(all from mobile)' },
    { status: '[200 OK]', time: '14:16:07', msg: 'Design agency migrated 200 components to IR', dim: '(full audit trail)' },
    { status: '[200 OK]', time: '14:18:42', msg: 'Solo founder validated MVP in 3 days', dim: '(zero infra cost)' },
  ];

  let logIndex = 0;

  function addLogEntry() {
    if (!logFeed || logIndex >= extraLogs.length) return;

    const log = extraLogs[logIndex];
    const entry = document.createElement('div');
    entry.className = 'log-entry reveal';
    entry.style.opacity = '0';
    entry.style.transform = 'translateY(-8px)';
    entry.style.transition = 'opacity 0.4s ease, transform 0.4s ease';
    entry.innerHTML =
      '<span class="log-entry__status log-entry__status--ok">' + log.status + '</span>' +
      '<span class="log-entry__time">' + log.time + '</span>' +
      '<span class="log-entry__sep">--</span>' +
      '<span class="log-entry__msg">' + log.msg + ' <span class="log-entry__dim">(' + log.dim + ')</span></span>';

    logFeed.appendChild(entry);

    // Trigger animation
    requestAnimationFrame(function () {
      entry.style.opacity = '1';
      entry.style.transform = 'translateY(0)';
    });

    logIndex++;
  }

  // Add a new log entry every 8 seconds
  setInterval(addLogEntry, 8000);

  /* ── NAVIGATION SCROLL EFFECT ──────────────────────────────────── */
  const nav = document.getElementById('nav');
  let lastScroll = 0;

  window.addEventListener('scroll', function () {
    const currentScroll = window.pageYOffset;

    if (currentScroll > 80) {
      nav.style.borderBottomColor = 'rgba(255,255,255,0.1)';
      nav.style.boxShadow = '0 1px 20px rgba(0,0,0,0.4)';
    } else {
      nav.style.borderBottomColor = 'var(--border)';
      nav.style.boxShadow = 'none';
    }

    lastScroll = currentScroll;
  }, { passive: true });

  /* ── PHONE SCREEN ANIMATION ─────────────────────────────────────── */
  // Animate the chart bars on the phone mockup
  const chartBars = document.querySelectorAll('.phone-screen__bar');

  function animateChart() {
    chartBars.forEach(function (bar, i) {
      const h = 20 + Math.floor(Math.random() * 60);
      bar.style.transition = 'height 0.6s ease ' + (i * 0.08) + 's';
      bar.style.height = h + '%';
    });
  }

  // Initial animation after load
  setTimeout(animateChart, 1500);
  // Re-animate periodically
  setInterval(animateChart, 5000);

})();
