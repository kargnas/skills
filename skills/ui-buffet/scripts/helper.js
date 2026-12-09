(function() {
  const MIN_RECONNECT_MS = 500;
  const MAX_RECONNECT_MS = 30000;
  const TOMBSTONE_AFTER_MS = 15000; // show the "paused" overlay after this long disconnected
  // server.cjs puts the id of the screen it served (file name and content hash) on this script tag.
  // Every event carries it, so wait-answers.mjs can ignore answers that another screen sent. The
  // waiting page has an empty id. Read it now: currentScript is null later.
  const screen = (document.currentScript && document.currentScript.dataset.screen) || '';

  // Next backoff delay (doubles, capped).
  function nextReconnectDelay(current, max) {
    return Math.min(current * 2, max);
  }

  let ws = null;
  let eventQueue = [];
  let reconnectDelay = MIN_RECONNECT_MS;
  let reconnectTimer = null;
  let disconnectedSince = null;
  let everConnected = false;
  let tombstoneShown = false;

  function sessionKey() {
    try {
      return window.sessionStorage && window.sessionStorage.getItem('brainstorm-session-key');
    } catch (e) {}
    return null;
  }

  function websocketUrl() {
    const key = sessionKey();
    // Behind an HTTPS proxy (Tailscale Serve, ngrok) the proxy only speaks TLS, and
    // browsers block ws:// from an https page, so the socket must follow the page's scheme.
    const scheme = window.location.protocol === 'https:' ? 'wss://' : 'ws://';
    return scheme + window.location.host + (key ? '/?key=' + encodeURIComponent(key) : '');
  }

  // Reload through the keyed bootstrap when possible, so the cookie is refreshed before the
  // visible URL returns to bare /.
  function reloadWithKey() {
    const key = sessionKey();
    if (key) {
      window.location.replace('/?key=' + encodeURIComponent(key));
    } else {
      window.location.reload();
    }
  }

  // Reflect connection state in the frame's status pill (absent on full-doc screens).
  function setStatus(state) {
    const el = document.querySelector('.status');
    if (!el) return;
    const map = {
      connecting:   ['Connecting…',   'var(--text-tertiary)'],
      connected:    ['Connected',     'var(--success)'],
      reconnecting: ['Reconnecting…', 'var(--warning)'],
      disconnected: ['Disconnected',  'var(--error)']
    };
    const [text, color] = map[state] || map.disconnected;
    el.textContent = text;
    el.style.setProperty('--status-color', color);
  }

  // Self-styled so it works on framed and full-document screens alike.
  function showTombstone() {
    if (tombstoneShown) return;
    tombstoneShown = true;
    const el = document.createElement('div');
    el.id = 'bs-tombstone';
    el.style.cssText = 'position:fixed;inset:0;z-index:99999;display:flex;' +
      'align-items:center;justify-content:center;padding:2rem;text-align:center;' +
      'background:rgba(20,20,22,0.92);color:#f5f5f7;font-family:system-ui,sans-serif';
    el.innerHTML = '<div style="max-width:480px">' +
      '<h2 style="margin:0 0 .5rem;font-weight:600">Preview disconnected</h2>' +
      '<p style="margin:0;opacity:.85">The live connection to this preview was lost. ' +
      'Reconnecting automatically. If this continues, ask your coding agent to check the connection.</p></div>';
    if (document.body) document.body.appendChild(el);
  }

  function connect() {
    if (reconnectTimer) { clearTimeout(reconnectTimer); reconnectTimer = null; }
    setStatus(everConnected ? 'reconnecting' : 'connecting');
    ws = new WebSocket(websocketUrl());

    ws.onopen = () => {
      everConnected = true;
      disconnectedSince = null;
      reconnectDelay = MIN_RECONNECT_MS;
      tombstoneShown = false;
      const tombstone = document.getElementById('bs-tombstone');
      if (tombstone) tombstone.remove();
      setStatus('connected');
      eventQueue.forEach(e => ws.send(JSON.stringify(e)));
      eventQueue = [];
      sendAnswers();
    };

    ws.onmessage = (msg) => {
      let data;
      try { data = JSON.parse(msg.data); } catch (e) { return; }
      // The server names the screen it shows on every connect and after every screen change, and
      // the page reloads only to show a different screen. An empty id means a restarted server has
      // no screen yet, and the same id means an unchanged screen or one copied back after a restart,
      // so in both cases the picks and a pending submission stay.
      if (data.type === 'screen' && data.screen && data.screen !== screen) reloadWithKey();
      if (data.type === 'answers-received' && pendingAnswers && data.id === pendingAnswers.id) {
        pendingAnswers = null;
        markSent();
      }
    };

    ws.onclose = () => {
      ws = null;
      if (disconnectedSince === null) disconnectedSince = Date.now();
      if (Date.now() - disconnectedSince >= TOMBSTONE_AFTER_MS) {
        setStatus('disconnected');
        showTombstone();
      } else {
        setStatus('reconnecting');
      }
      reconnectTimer = setTimeout(connect, reconnectDelay);
      reconnectDelay = nextReconnectDelay(reconnectDelay, MAX_RECONNECT_MS);
    };

    // Let onclose own reconnection so we don't schedule it twice.
    ws.onerror = () => { try { ws.close(); } catch (e) {} };
  }

  function sendEvent(event) {
    event.screen = screen;
    event.timestamp = Date.now();
    if (ws && ws.readyState === WebSocket.OPEN) {
      ws.send(JSON.stringify(event));
    } else {
      eventQueue.push(event);
    }
  }

  // Capture clicks on choice elements
  document.addEventListener('click', (e) => {
    const target = e.target.closest('[data-choice]');
    if (!target) return;

    sendEvent({
      type: 'click',
      text: target.textContent.trim(),
      choice: target.dataset.choice,
      id: target.id || null
    });

  });

  window.toggleSelect = function(el, event) {
    if (event && event.target.closest('.card-image')) return;
    const container = el.closest('.options') || el.closest('.cards');
    const multi = container && container.dataset.multiselect !== undefined;
    // A click on a picked choice unpicks it, in single choice too, so a question can be left blank.
    const picked = !el.classList.contains('selected');
    if (container && !multi) {
      container.querySelectorAll('.option, .card').forEach(o => o.classList.remove('selected'));
    }
    el.classList.toggle('selected', picked);
  };

  // Every [data-question] block is one question. A screen with any of them gets a send
  // button at the end, which sends all picks and free text as one 'submit' event; the
  // server stores it, and the agent waiting in wait-answers.mjs continues with it.
  const ko = navigator.language.startsWith('ko');
  let sendButton = null;
  // The submission stays pending until the server acknowledges its id. The socket can close after
  // ws.send() returns, so onopen sends it again; until then the button keeps saying it is sending.
  let pendingAnswers = null;

  function sendAnswers() {
    if (pendingAnswers && ws && ws.readyState === WebSocket.OPEN) ws.send(JSON.stringify(pendingAnswers));
  }

  function collectAnswers() {
    return Array.from(document.querySelectorAll('[data-question]'), (block) => ({
      question: block.dataset.question,
      choices: Array.from(block.querySelectorAll('[data-choice].selected'), (el) => el.dataset.choice),
      note: Array.from(block.querySelectorAll('.write-in.selected input, textarea'),(el) => el.value.trim()).filter(Boolean).join('\n')
    }));
  }

  function markSent() {
    if (!sendButton) return;
    sendButton.textContent = ko ? '보냈습니다 ✓' : 'Sent ✓';
    sendButton.style.background = 'var(--success, #34c759)';
  }

  // Ends a text choice list with the user's own answer. Typing picks it, so in single choice it
  // replaces the listed answers, and its text goes out as the block's note.
  function addWriteIn(container, placeholder) {
    const option = document.createElement('div');
    option.className = 'option write-in';
    if (container.querySelector('.letter')) {
      const letter = document.createElement('div');
      letter.className = 'letter';
      letter.textContent = String.fromCharCode(65 + container.querySelectorAll('.option').length);
      option.appendChild(letter);
    }
    const content = document.createElement('div');
    content.className = 'content';
    const input = document.createElement('input');
    input.type = 'text';
    input.placeholder = placeholder;
    // 1rem text keeps phone browsers from zooming in when it gets focus.
    input.style.cssText = 'width:100%;border:0;padding:0;background:transparent;color:inherit;font:inherit;font-size:1rem;outline:none';
    content.appendChild(input);
    option.appendChild(content);
    option.onclick = (event) => {
      if (event.target === input && option.classList.contains('selected')) return;
      window.toggleSelect(option, event);
      if (option.classList.contains('selected')) input.focus();
    };
    input.oninput = () => {
      if (option.classList.contains('selected') !== Boolean(input.value.trim())) window.toggleSelect(option);
    };
    container.appendChild(option);
  }

  // Says above each choice list whether it takes one pick or several, before the user clicks, and
  // whether the block's text box can answer on its own. Each text choice list also ends with a
  // write-in answer, and each card block gets a comment box when it has none.
  function prepareChoiceLists() {
    document.querySelectorAll('[data-question] .options, [data-question] .cards').forEach((container) => {
      const multi = container.dataset.multiselect !== undefined;
      const cards = container.classList.contains('cards');
      const block = container.closest('[data-question]');
      const t = ko
        ? { one: '◯ 하나만 선택', any: '☐ 여러 개 선택 가능', clear: '다시 누르면 해제', clearCard: '카드 설명을 다시 누르면 해제', write: '고르지 않고 아래에 적기만 해도 됨', own: '직접 입력', comment: '의견이나 덧붙일 말' }
        : { one: '◯ Pick one', any: '☐ Pick any', clear: 'click again to clear', clearCard: 'click a card description again to clear', write: 'or just write below', own: 'Write your own', comment: 'Comments or anything to add' };
      if (cards && !block.querySelector('textarea')) {
        const comment = document.createElement('textarea');
        comment.placeholder = t.comment;
        block.appendChild(comment);
      }
      const writable = Boolean(block.querySelector('textarea'));
      const hint = document.createElement('p');
      hint.textContent = [multi ? t.any : t.one, cards ? t.clearCard : t.clear].concat(writable ? t.write : []).join(' · ');
      hint.style.cssText = 'margin:0 0 0.5rem;font-size:0.85rem;color:var(--text-secondary, #6e6e73)';
      container.parentNode.insertBefore(hint, container);
      if (!cards) addWriteIn(container, t.own);
    });
  }

  function addSendButton() {
    if (!document.querySelector('[data-question]')) return;
    prepareChoiceLists();
    sendButton = document.createElement('button');
    sendButton.type = 'button';
    sendButton.textContent = ko ? '답변 보내기' : 'Send answers';
    // Self-styled like the tombstone, so it looks the same on framed and full-document screens.
    sendButton.style.cssText = 'display:block;width:100%;min-height:48px;margin-top:2rem;padding:0.75rem 1rem;' +
      'border:0;border-radius:12px;background:var(--accent, #0071e3);color:#fff;font:inherit;font-weight:600;cursor:pointer';
    sendButton.onclick = () => {
      // One send per screen: the agent continues with the first answers it receives.
      sendButton.disabled = true;
      sendButton.style.cursor = 'default';
      sendButton.textContent = ko ? '보내는 중…' : 'Sending…';
      pendingAnswers = {
        type: 'submit',
        id: Date.now().toString(36) + Math.random().toString(36).slice(2),
        screen,
        answers: collectAnswers(),
        timestamp: Date.now()
      };
      sendAnswers();
    };
    (document.getElementById('frame-content') || document.body).appendChild(sendButton);
  }

  // Add the button once the document is parsed, so that blocks which the screen's own scripts add
  // while it loads get it too.
  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', addSendButton);
  else addSendButton();
  connect();
})();
