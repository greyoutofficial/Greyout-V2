import test from 'node:test';
import assert from 'node:assert/strict';

const DB_URL = 'http://127.0.0.1:9000';
const NS = 'database3-363d2-default-rtdb';

// Firebase RTDB Emulator accepts unsigned JWTs (alg: none) for testing security rules
function makeEmulatorToken(uid, claims = {}) {
  const header = Buffer.from(JSON.stringify({ alg: 'none', typ: 'JWT' })).toString('base64url');
  const now = Math.floor(Date.now() / 1000);
  const payload = Buffer.from(
    JSON.stringify({
      iss: 'https://securetoken.google.com/database3-363d2',
      aud: 'database3-363d2',
      auth_time: now,
      user_id: uid,
      sub: uid,
      iat: now,
      exp: now + 3600,
      firebase: { sign_in_provider: 'password' },
      ...claims,
    })
  ).toString('base64url');
  return `${header}.${payload}.`;
}

const TOKEN_A = makeEmulatorToken('userA');
const TOKEN_B = makeEmulatorToken('userB');
const TOKEN_C = makeEmulatorToken('userC');
const TOKEN_ADMIN = makeEmulatorToken('admin1', { admin: true, superAdmin: true });

async function rtdbReq(method, path, { token = null, body = undefined, query = '' } = {}) {
  const sep = query ? `&${query}` : '';
  const authParam = token ? `&auth=${token}` : '';
  const url = `${DB_URL}/${path}.json?ns=${NS}${authParam}${sep}`;
  const res = await fetch(url, {
    method,
    headers: body !== undefined ? { 'Content-Type': 'application/json' } : undefined,
    body: body !== undefined ? JSON.stringify(body) : undefined,
  });
  let data = null;
  try {
    data = await res.json();
  } catch {}
  return { status: res.status, data };
}

// Seed initial fixtures as admin before tests
test('Setup fixtures as admin', async () => {
  const seed = {
    Users: {
      userA: {
        userId: 'userA',
        email: 'a@college.edu',
        anonymousName: 'AnonA',
        verificationStatus: 'pending',
        authenticationDocuments: 'https://private.example/id_a.jpg',
        isBanned: false,
      },
      userB: {
        userId: 'userB',
        email: 'b@college.edu',
        anonymousName: 'AnonB',
        verificationStatus: 'verified',
        authenticationDocuments: 'https://private.example/id_b.jpg',
        isBanned: false,
      },
    },
    Sessions: {
      sess_bc: {
        sessionId: 'sess_bc',
        sessionInitiatorId: 'userB',
        receiverId: 'userC',
        members: ['userB', 'userC'],
        isActive: true,
        messages: {
          m1: { messageId: 'm1', senderId: 'AnonB', messageString: 'hello', time: 1000 },
        },
      },
    },
    Notifications: {
      userB: {
        n1: { notificationId: 'n1', intendedFor: 'userB', title: 'Private', isRead: false },
      },
    },
    ConnectionRequests: {
      req_bc: {
        requestId: 'req_bc',
        senderId: 'userB',
        receiverId: 'userC',
        requestStatus: 'pending',
      },
    },
    Reports: {
      rep1: { reportId: 'rep1', reportedBy: 'userB', reportedUserId: 'userC', reason: 'spam' },
    },
    Groups: {
      grp1: { groupName: 'grp1', createdBy: 'userB', collegeName: 'TestCollege' },
    },
  };
  const r = await rtdbReq('PUT', '', { token: TOKEN_ADMIN, body: seed });
  assert.equal(r.status, 200);
});

test('1. Unauthenticated user denied on private nodes', async () => {
  for (const p of ['Users', 'Users/userA', 'Sessions/sess_bc', 'Notifications/userB', 'ConnectionRequests', 'Reports', 'AdminPanel']) {
    const r = await rtdbReq('GET', p);
    assert.equal(r.status, 401, `Expected 401 for unauthenticated GET /${p}`);
  }
});

test('2. User A cannot read User B private data or ID document', async () => {
  const r1 = await rtdbReq('GET', 'Users', { token: TOKEN_A });
  assert.equal(r1.status, 401);
  const r2 = await rtdbReq('GET', 'Users/userB', { token: TOKEN_A });
  assert.equal(r2.status, 401);
  const r3 = await rtdbReq('GET', 'Users/userB/authenticationDocuments', { token: TOKEN_A });
  assert.equal(r3.status, 401);
  // Legitimate: User A can read own profile
  const rOwn = await rtdbReq('GET', 'Users/userA', { token: TOKEN_A });
  assert.equal(rOwn.status, 200);
});

test('3. Non-member User A cannot access User B/C chat session or messages', async () => {
  const r1 = await rtdbReq('GET', 'Sessions/sess_bc', { token: TOKEN_A });
  assert.equal(r1.status, 401);
  const r2 = await rtdbReq('GET', 'Sessions/sess_bc/messages', { token: TOKEN_A });
  assert.equal(r2.status, 401);
  // Legitimate: User B can read sess_bc
  const rOk = await rtdbReq('GET', 'Sessions/sess_bc', { token: TOKEN_B });
  assert.equal(rOk.status, 200);
});

test('4. User cannot escalate their own admin role', async () => {
  const r = await rtdbReq('PUT', 'Users/userA/isAdmin', { token: TOKEN_A, body: true });
  assert.equal(r.status, 401);
});

test('5. User cannot self-verify verificationStatus', async () => {
  const r = await rtdbReq('PUT', 'Users/userA/verificationStatus', { token: TOKEN_A, body: 'verified' });
  assert.equal(r.status, 401);
});

test('6. User cannot forge UID on Posts, Sessions, Reports, or BehaviourRatings', async () => {
  const rPost = await rtdbReq('PUT', 'Posts/p_forged', {
    token: TOKEN_A,
    body: { postId: 'p_forged', senderId: 'userB', content: 'forged' },
  });
  assert.equal(rPost.status, 401);

  const rSess = await rtdbReq('PUT', 'Sessions/sess_forged', {
    token: TOKEN_A,
    body: { sessionId: 'sess_forged', sessionInitiatorId: 'userB', receiverId: 'userC' },
  });
  assert.equal(rSess.status, 401);

  const rRep = await rtdbReq('PUT', 'Reports/rep_forged', {
    token: TOKEN_A,
    body: { reportId: 'rep_forged', reportedBy: 'userB', reportedUserId: 'userC' },
  });
  assert.equal(rRep.status, 401);

  const rSelfRate = await rtdbReq('PUT', 'BehaviourRatings/userA/r_self', {
    token: TOKEN_A,
    body: { raterUserId: 'userA', targetUserId: 'userA', score: 5 },
  });
  assert.equal(rSelfRate.status, 401);
});

test('7. Chat participant cannot edit/delete existing messages or add unauthorized participants', async () => {
  const rEdit = await rtdbReq('PUT', 'Sessions/sess_bc/messages/m1/messageString', {
    token: TOKEN_B,
    body: 'tampered',
  });
  assert.equal(rEdit.status, 401);

  const rDel = await rtdbReq('DELETE', 'Sessions/sess_bc/messages/m1', {
    token: TOKEN_B,
  });
  assert.equal(rDel.status, 401);

  const rAddMember = await rtdbReq('PUT', 'Sessions/sess_bc/members/2', {
    token: TOKEN_B,
    body: 'userA',
  });
  assert.equal(rAddMember.status, 401);

  // Legitimate: participant can append a new message
  const rNewMsg = await rtdbReq('PUT', 'Sessions/sess_bc/messages/m2', {
    token: TOKEN_B,
    body: { messageId: 'm2', senderId: 'AnonB', messageString: 'hi', time: 2000 },
  });
  assert.equal(rNewMsg.status, 200);
});

test('8. Cross-user access denied on Notifications, ConnectionRequests, Reports, Groups', async () => {
  const rNotif = await rtdbReq('GET', 'Notifications/userB', { token: TOKEN_A });
  assert.equal(rNotif.status, 401);

  const rReq = await rtdbReq('GET', 'ConnectionRequests/req_bc', { token: TOKEN_A });
  assert.equal(rReq.status, 401);

  const rRep = await rtdbReq('GET', 'Reports/rep1', { token: TOKEN_A });
  assert.equal(rRep.status, 401);

  const rGrp = await rtdbReq('DELETE', 'Groups/grp1', { token: TOKEN_A });
  assert.equal(rGrp.status, 401);
});

test('9. PublicProfiles blocks PII fields (email, authenticationDocuments, isAdmin)', async () => {
  const rPii = await rtdbReq('PUT', 'PublicProfiles/userA', {
    token: TOKEN_A,
    body: { anonymousName: 'AnonA', email: 'leak@college.edu' },
  });
  assert.equal(rPii.status, 401);

  const rOk = await rtdbReq('PUT', 'PublicProfiles/userA', {
    token: TOKEN_A,
    body: { anonymousName: 'AnonA', gender: 'Female' },
  });
  assert.equal(rOk.status, 200);
});

test('10. Legitimate participant & admin operations succeed', async () => {
  const rConn = await rtdbReq('GET', 'ConnectionRequests/req_bc', { token: TOKEN_B });
  assert.equal(rConn.status, 200);

  const rRate = await rtdbReq('PUT', 'BehaviourRatings/userB/userA_sess_ab', {
    token: TOKEN_A,
    body: { raterUserId: 'userA', targetUserId: 'userB', score: 5 },
  });
  assert.equal(rRate.status, 200);

  const rAdm = await rtdbReq('GET', 'Reports/rep1', { token: TOKEN_ADMIN });
  assert.equal(rAdm.status, 200);
});

test('11. User cannot forge XP or self-inflate behaviourRating', async () => {
  const rXp = await rtdbReq('PUT', 'Users/userA/xp', { token: TOKEN_A, body: 9999999 });
  assert.equal(rXp.status, 401);

  const rSelfRate = await rtdbReq('PUT', 'Users/userA/behaviourRating', {
    token: TOKEN_A,
    body: { averageScore: 5.0, totalRatings: 100 },
  });
  assert.equal(rSelfRate.status, 401);
});

test('12. Blocks like-count bombing and oversized (>2KB chat / >5KB post) payloads', async () => {
  const rPostLikes = await rtdbReq('PUT', 'Posts/p_like_test', {
    token: TOKEN_A,
    body: { postId: 'p_like_test', senderId: 'userA', textContent: 'hi', no_of_likes: 999999 },
  });
  assert.equal(rPostLikes.status, 401);

  const rBigPost = await rtdbReq('PUT', 'Posts/p_big', {
    token: TOKEN_A,
    body: { postId: 'p_big', senderId: 'userA', textContent: 'x'.repeat(5001) },
  });
  assert.equal(rBigPost.status, 401);

  const rBigMsg = await rtdbReq('PUT', 'Sessions/sess_bc/messages/m_big', {
    token: TOKEN_B,
    body: { messageId: 'm_big', senderId: 'AnonB', messageString: 'y'.repeat(2001), time: 3000 },
  });
  assert.equal(rBigMsg.status, 401);
});

test('13. Banned user cannot self-unban via bannedUntil or post content', async () => {
  const rBan = await rtdbReq('PATCH', 'Users/userC', {
    token: TOKEN_ADMIN,
    body: { isBanned: true, bannedUntil: Date.now() + 99999999 },
  });
  assert.equal(rBan.status, 200);

  const TOKEN_C = makeEmulatorToken('userC');
  const rSetUntil = await rtdbReq('PUT', 'Users/userC/bannedUntil', { token: TOKEN_C, body: 1 });
  assert.equal(rSetUntil.status, 401);

  const rUnban = await rtdbReq('PUT', 'Users/userC/isBanned', { token: TOKEN_C, body: false });
  assert.equal(rUnban.status, 401);

  const rBannedPost = await rtdbReq('PUT', 'Posts/p_banned', {
    token: TOKEN_C,
    body: { postId: 'p_banned', senderId: 'userC', textContent: 'bypass' },
  });
  assert.equal(rBannedPost.status, 401);
});

test('14. Blocks 3rd-party member injection on new Session & Notification folder hijacking', async () => {
  const rSess3 = await rtdbReq('PUT', 'Sessions/sess_3way', {
    token: TOKEN_A,
    body: {
      sessionId: 'sess_3way',
      sessionInitiatorId: 'userA',
      receiverId: 'userB',
      members: ['userA', 'userB', 'userC'],
    },
  });
  assert.equal(rSess3.status, 401);

  const rHijack = await rtdbReq('PUT', 'Notifications/userA_hijack', {
    token: TOKEN_A,
    body: { senderId: 'userA', title: 'hijack' },
  });
  assert.equal(rHijack.status, 401);

  const rLegitNotif = await rtdbReq('PUT', 'Notifications/userB/n_from_a', {
    token: TOKEN_A,
    body: { notificationId: 'n_from_a', senderId: 'userA', intendedFor: 'userB', title: 'Hi' },
  });
  assert.equal(rLegitNotif.status, 200);
});
