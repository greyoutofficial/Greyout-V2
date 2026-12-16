/* ═══════════════════════════════════════════════════════════════════════════
   GREYOUT WEBSITE AUTH PORTAL -> REDIRECTS TO REAL FLUTTER WEB APP (/webapp/)
   ═══════════════════════════════════════════════════════════════════════════ */

(() => {
  'use strict';

  const FIREBASE_CONFIG = {
    apiKey: 'AIzaSyAIQgBS3Li92p6JijGSefLmun5cGBoEQlg',
    authDomain: 'database3-363d2.firebaseapp.com',
    databaseURL: 'https://database3-363d2-default-rtdb.asia-southeast1.firebasedatabase.app',
    projectId: 'database3-363d2',
    storageBucket: 'database3-363d2.firebasestorage.app',
    messagingSenderId: '79917627013',
    appId: '1:79917627013:android:adb83615a742d59b77dbec',
  };

  if (window.location.protocol === 'file:') {
    document.getElementById('protocol-warning')?.classList.add('show');
  }

  // Subtle retro particle background
  (() => {
    const canvas = document.getElementById('retro-canvas');
    if (!canvas) return;
    const ctx = canvas.getContext('2d');
    if (!ctx) return;
    const palette = ['#7C3AED', '#D3F000', '#FF2E93', '#10B981'];
    let w = (canvas.width = window.innerWidth);
    let h = (canvas.height = window.innerHeight);
    const pts = Array.from({ length: 32 }, () => ({
      x: Math.random() * w,
      y: Math.random() * h,
      s: 4,
      vy: 0.3 + Math.random() * 0.5,
      c: palette[Math.floor(Math.random() * palette.length)],
    }));
    window.addEventListener('resize', () => {
      w = canvas.width = window.innerWidth;
      h = canvas.height = window.innerHeight;
    });
    const tick = () => {
      ctx.clearRect(0, 0, w, h);
      for (const p of pts) {
        p.y -= p.vy;
        if (p.y < -10) { p.y = h + 10; p.x = Math.random() * w; }
        ctx.globalAlpha = 0.45;
        ctx.fillStyle = p.c;
        ctx.fillRect(Math.round(p.x), Math.round(p.y), p.s, p.s);
      }
      ctx.globalAlpha = 1;
      requestAnimationFrame(tick);
    };
    requestAnimationFrame(tick);
  })();

  let auth = null;
  let db = null;
  if (typeof firebase !== 'undefined') {
    if (!firebase.apps.length) {
      firebase.initializeApp(FIREBASE_CONFIG);
    }
    auth = firebase.auth();
    db = firebase.database();
  }

  // Theme sync with main website
  const root = document.documentElement;
  const savedTheme = localStorage.getItem('greyout_web_theme');
  const prefersDark = window.matchMedia && window.matchMedia('(prefers-color-scheme: dark)').matches;
  root.setAttribute('data-theme', savedTheme || (prefersDark ? 'dark' : 'light'));

  document.getElementById('btn-theme-toggle')?.addEventListener('click', () => {
    const next = root.getAttribute('data-theme') === 'dark' ? 'light' : 'dark';
    root.setAttribute('data-theme', next);
    localStorage.setItem('greyout_web_theme', next);
  });

  const errorEl = document.getElementById('auth-error');
  const form = document.getElementById('auth-form');
  const tabLogin = document.getElementById('tab-login');
  const tabSignup = document.getElementById('tab-signup');
  const nameWrap = document.getElementById('field-name-wrap');
  const confirmWrap = document.getElementById('field-confirm-wrap');
  const forgotRow = document.getElementById('forgot-row');
  const submitBtn = document.getElementById('btn-submit-auth');
  const googleBtn = document.getElementById('btn-google-auth');
  const passwordInput = document.getElementById('auth-password');

  let mode = 'login';

  function showError(msg) {
    if (!errorEl) return;
    errorEl.textContent = msg;
    errorEl.classList.add('show');
  }

  function clearError() {
    errorEl?.classList.remove('show');
  }

  function showToast(msg) {
    const el = document.getElementById('pixel-toast');
    if (!el) return;
    el.textContent = msg;
    el.classList.add('show');
    setTimeout(() => el.classList.remove('show'), 2600);
  }

  // Client-side brute-force & spam cooldown
  let failedAttempts = 0;
  let lockoutUntil = 0;
  let lastResetSentAt = 0;

  function sanitizeName(raw) {
    return String(raw || '').replace(/[\u0000-\u001F\u007F<>]/g, '').trim().slice(0, 50);
  }

  function mapAuthError(err, fallbackMsg) {
    const code = err?.code || '';
    switch (code) {
      case 'auth/user-not-found':
      case 'auth/wrong-password':
      case 'auth/invalid-credential':
      case 'auth/invalid-login-credentials':
        return 'Invalid email or password.';
      case 'auth/too-many-requests':
        return 'Too many attempts. Please wait a few minutes and try again.';
      case 'auth/network-request-failed':
        return 'Network error. Please check your connection.';
      case 'auth/email-already-in-use':
        return 'An account with this email already exists.';
      case 'auth/weak-password':
        return 'Password is too weak. Use at least 8 characters.';
      case 'auth/unauthorized-domain':
        return 'This domain is not authorized for Google OAuth. Use HTTPS, localhost, or Email/Password sign-in.';
      default:
        return fallbackMsg;
    }
  }

  async function markPreviousUserOfflineIfSwitching(nextUid) {
    try {
      const prev = auth?.currentUser;
      if (prev && prev.uid && prev.uid !== nextUid && db) {
        await db.ref(`Users/${prev.uid}`).update({
          isActive: false,
          lastSeen: firebase.database.ServerValue.TIMESTAMP,
        });
      }
    } catch (_) {}
  }

  function setMode(nextMode) {
    mode = nextMode;
    clearError();
    const isSignup = mode === 'signup';
    tabLogin?.classList.toggle('active', !isSignup);
    tabSignup?.classList.toggle('active', isSignup);
    tabLogin?.setAttribute('aria-selected', !isSignup ? 'true' : 'false');
    tabSignup?.setAttribute('aria-selected', isSignup ? 'true' : 'false');
    if (nameWrap) nameWrap.style.display = isSignup ? 'block' : 'none';
    if (confirmWrap) confirmWrap.style.display = isSignup ? 'block' : 'none';
    if (forgotRow) forgotRow.style.display = isSignup ? 'none' : 'flex';
    if (passwordInput) {
      passwordInput.setAttribute('autocomplete', isSignup ? 'new-password' : 'current-password');
    }
    if (submitBtn) {
      submitBtn.textContent = isSignup
        ? 'CREATE ACCOUNT & ENTER WEBAPP →'
        : 'SIGN IN & ENTER WEBAPP →';
    }
  }

  // Respect URL query ?mode=signup
  const params = new URLSearchParams(window.location.search);
  if (params.get('mode') === 'signup') {
    setMode('signup');
  }

  tabLogin?.addEventListener('click', () => setMode('login'));
  tabSignup?.addEventListener('click', () => setMode('signup'));

  function redirectToWebApp() {
    window.location.href = window.location.protocol === 'file:' ? './webapp/index.html' : './webapp/';
  }

  function isUserCurrentlyBanned(data) {
    if (!data || !data.isBanned) return false;
    const until = data.bannedUntil;
    if (until == null || until <= 0) return true;
    return Date.now() < until;
  }

  async function ensureUserProfileOnLogin(user) {
    if (!db) return true;
    const snap = await db.ref(`Users/${user.uid}`).once('value');
    if (!snap.exists() || snap.val() === null) {
      try { await user.delete(); } catch (_) {}
      await auth.signOut();
      showError('This account was deleted by an administrator.');
      return false;
    }
    const userData = snap.val();
    if (isUserCurrentlyBanned(userData)) {
      await auth.signOut();
      showError('Your account is currently suspended.');
      return false;
    }
    await db.ref(`Users/${user.uid}`).update({
      isEmailVerified: !!user.emailVerified,
      updatedAt: firebase.database.ServerValue.TIMESTAMP,
    });
    return true;
  }

  async function ensureUserProfileOnGoogle(user) {
    if (!db) return true;
    const ref = db.ref(`Users/${user.uid}`);
    const snap = await ref.once('value');
    if (!snap.exists()) {
      await ref.set({
        userId: user.uid,
        email: user.email || '',
        displayName: user.displayName || 'GreyOut User',
        isEmailVerified: true,
        collegeName: null,
        collegeId: null,
        verificationStatus: 'unverified',
        isBanned: false,
        posts: [],
        profileImage: user.photoURL || null,
        anonymousName: null,
        bio: '',
        interests: [],
        tags: [],
        gender: null,
        batchYear: null,
        currentYear: null,
        isActive: false,
        earnedRewards: [],
        xp: 0,
        fcmToken: null,
        atriumStatus: 'none',
        createdAt: firebase.database.ServerValue.TIMESTAMP,
        updatedAt: firebase.database.ServerValue.TIMESTAMP,
      });
      return true;
    } else {
      if (isUserCurrentlyBanned(snap.val())) {
        await auth.signOut();
        showError('Your account is currently suspended.');
        return false;
      }
      await ref.update({
        isEmailVerified: true,
        updatedAt: firebase.database.ServerValue.TIMESTAMP,
      });
      return true;
    }
  }

  form?.addEventListener('submit', async (e) => {
    e.preventDefault();
    clearError();
    if (!auth) {
      showError('Firebase SDK unavailable. Check internet connection.');
      return;
    }

    if (Date.now() < lockoutUntil) {
      const secs = Math.ceil((lockoutUntil - Date.now()) / 1000);
      showError(`Too many failed attempts. Try again in ${secs}s.`);
      return;
    }

    const email = (document.getElementById('auth-email')?.value || '').trim().slice(0, 120);
    const password = (document.getElementById('auth-password')?.value || '').trim().slice(0, 128);
    const name = sanitizeName(document.getElementById('auth-name')?.value);
    const confirm = (document.getElementById('auth-confirm')?.value || '').trim().slice(0, 128);

    if (!email || !password) {
      showError('Email and password are required.');
      return;
    }
    if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
      showError('Please enter a valid email address.');
      return;
    }

    if (mode === 'signup') {
      if (!name) {
        showError('Full name is required.');
        return;
      }
      if (password.length < 8) {
        showError('Password must be at least 8 characters long.');
        return;
      }
      if (password !== confirm) {
        showError('Passwords do not match.');
        return;
      }
    }

    if (submitBtn) submitBtn.disabled = true;
    try {
      await markPreviousUserOfflineIfSwitching(null);
      await auth.setPersistence(firebase.auth.Auth.Persistence.LOCAL);

      if (mode === 'login') {
        const cred = await auth.signInWithEmailAndPassword(email, password);
        failedAttempts = 0;
        const ok = await ensureUserProfileOnLogin(cred.user);
        if (ok) {
          showToast('SIGNED IN! LAUNCHING WEBAPP...');
          setTimeout(redirectToWebApp, 350);
        }
      } else {
        const cred = await auth.createUserWithEmailAndPassword(email, password);
        failedAttempts = 0;
        const user = cred.user;
        if (user) {
          await user.updateProfile({ displayName: name });
          await user.sendEmailVerification().catch(() => {});
          if (db) {
            await db.ref(`Users/${user.uid}`).set({
              userId: user.uid,
              email,
              displayName: name,
              isEmailVerified: false,
              collegeName: null,
              collegeId: null,
              verificationStatus: 'pending',
              isBanned: false,
              posts: [],
              profileImage: null,
              anonymousName: null,
              bio: '',
              interests: [],
              tags: [],
              gender: null,
              batchYear: null,
              currentYear: null,
              isActive: false,
              earnedRewards: [],
              xp: 0,
              fcmToken: null,
              atriumStatus: 'none',
              createdAt: firebase.database.ServerValue.TIMESTAMP,
              updatedAt: firebase.database.ServerValue.TIMESTAMP,
            });
          }
        }
        showToast('ACCOUNT CREATED! LAUNCHING WEBAPP...');
        setTimeout(redirectToWebApp, 350);
      }
    } catch (err) {
      failedAttempts += 1;
      if (failedAttempts >= 5) {
        lockoutUntil = Date.now() + 30000;
        failedAttempts = 0;
      }
      showError(mapAuthError(err, 'Authentication failed. Please check your details.'));
    } finally {
      if (submitBtn) submitBtn.disabled = false;
    }
  });

  googleBtn?.addEventListener('click', async () => {
    clearError();
    if (!auth) {
      showError('Firebase SDK unavailable.');
      return;
    }
    googleBtn.disabled = true;
    try {
      await auth.setPersistence(firebase.auth.Auth.Persistence.LOCAL);
      const provider = new firebase.auth.GoogleAuthProvider();
      provider.addScope('email');
      provider.addScope('profile');
      const cred = await auth.signInWithPopup(provider);
      if (cred.user) {
        const ok = await ensureUserProfileOnGoogle(cred.user);
        if (ok) {
          showToast('GOOGLE SIGN-IN OK! LAUNCHING WEBAPP...');
          setTimeout(redirectToWebApp, 350);
        }
      }
    } catch (err) {
      if (err?.code !== 'auth/popup-closed-by-user') {
        showError(mapAuthError(err, 'Google Sign-In failed.'));
      }
    } finally {
      googleBtn.disabled = false;
    }
  });

  document.getElementById('btn-forgot')?.addEventListener('click', async () => {
    clearError();
    if (Date.now() - lastResetSentAt < 30000) {
      showError('Please wait 30 seconds before requesting another reset email.');
      return;
    }
    const email = (document.getElementById('auth-email')?.value || '').trim().slice(0, 120);
    if (!email || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
      showError('Enter a valid email address first to receive a reset link.');
      return;
    }
    try {
      lastResetSentAt = Date.now();
      await auth.sendPasswordResetEmail(email);
      showToast('IF REGISTERED, A RESET LINK WAS SENT!');
    } catch (err) {
      if (err?.code === 'auth/user-not-found') {
        // Prevent email enumeration on password reset
        showToast('IF REGISTERED, A RESET LINK WAS SENT!');
      } else {
        showError(mapAuthError(err, 'Could not send reset email.'));
      }
    }
  });
})();
