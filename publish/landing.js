/* ═══════════════════════════════════════════════════════════════════
   VALORIC LANDING — INTERACTIVITY
   One job: carry a visitor's intent into the builder (/app/?prompt=...).
   ═══════════════════════════════════════════════════════════════════ */
(function () {
  'use strict';

  var BUILDER_URL = '/app/';

  /* ── TERMINAL TYPEWRITER ───────────────────────────────────────── */
  const terminalCmd = document.getElementById('terminal-cmd');
  const terminalInput = document.getElementById('terminal-input');
  const quickPrompts = document.querySelectorAll('.quick-prompt');

  const prompts = [
    'generate "expense tracker with categories"',
    'generate "recipe finder with filters"',
    'generate "habit tracker with streaks"',
    'generate "team standup board"',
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

  // Start typewriter after a short delay — but stop it forever once the
  // visitor types their own prompt; their words take over the rail.
  setTimeout(typeCommand, 1200);

  function stopTypewriter(text) {
    clearTimeout(typeTimer);
    if (terminalCmd) {
      terminalCmd.textContent = 'generate "' + text + '"';
    }
  }

  function launchWithPrompt(text) {
    window.location.href =
      BUILDER_URL + '?prompt=' + encodeURIComponent(text);
  }

  /* ── THE HANDOFF: input / quick-prompts → builder ─────────────── */
  quickPrompts.forEach(function (btn) {
    btn.addEventListener('click', function () {
      launchWithPrompt(btn.getAttribute('data-prompt'));
    });
  });

  if (terminalInput) {
    terminalInput.addEventListener('keydown', function (e) {
      if (e.key === 'Enter' && terminalInput.value.trim()) {
        launchWithPrompt(terminalInput.value.trim());
      }
    });
    // Any typing pauses the demo loop so both lines never disagree.
    terminalInput.addEventListener('input', function () {
      clearTimeout(typeTimer);
      if (!terminalInput.value.trim() && terminalCmd) {
        typeCommand(); // resume demo when emptied
      }
    });
  }

  /* ── FAQ ACCORDION ─────────────────────────────────────────────── */
  const faqItems = document.querySelectorAll('.faq__item');

  faqItems.forEach(function (item) {
    const question = item.querySelector('.faq__question');
    const icon = item.querySelector('.faq__q-icon');

    question.addEventListener('click', function () {
      const isOpen = item.classList.contains('faq__item--open');

      faqItems.forEach(function (other) {
        other.classList.remove('faq__item--open');
        other.querySelector('.faq__q-icon').textContent = '[+]';
      });

      if (!isOpen) {
        item.classList.add('faq__item--open');
        icon.textContent = '[−]';
      }
    });
  });

  /* ── SCROLL REVEAL ─────────────────────────────────────────────── */
  const revealElements = document.querySelectorAll(
    '.section-header, .pipe__stage, .spec__row, .tpl-row, .price-table, .faq__item'
  );

  revealElements.forEach(function (el) {
    el.classList.add('reveal');
  });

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
    revealElements.forEach(function (el) {
      el.classList.add('reveal--visible');
    });
  }

  /* ── NAVIGATION SCROLL EFFECT ──────────────────────────────────── */
  const nav = document.getElementById('nav');

  window.addEventListener('scroll', function () {
    const currentScroll = window.pageYOffset;

    if (currentScroll > 80) {
      nav.style.borderBottomColor = 'rgba(255,255,255,0.1)';
      nav.style.boxShadow = '0 1px 20px rgba(0,0,0,0.4)';
    } else {
      nav.style.borderBottomColor = 'var(--border)';
      nav.style.boxShadow = 'none';
    }
  }, { passive: true });

})();
