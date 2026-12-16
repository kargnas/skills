(function() {
  const MIN_RECONNECT_MS = 500;
  const MAX_RECONNECT_MS = 30000;
  const TOMBSTONE_AFTER_MS = 15000; // show the "paused" overlay after this long disconnected
  const ACK_TIMEOUT_MS = 3000; // ask the user to paste the answers when the server has not acknowledged them by then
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
        // The overlay would cover the choices and the paste notice, so the user could neither send nor copy.
        if (!answersOpen) showTombstone();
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
  const t = ko
    ? { one: '◯ 하나만 선택', any: '☐ 여러 개 선택 가능', clear: '다시 누르면 해제', clearCard: '설명 상자를 누르면 선택, 다시 누르면 해제', tryNote: '※ 목업 영역은 체험용이며 눌러도 선택되지 않습니다', tryTag: '체험 전용', pick: '이 시안 선택', picked: '✓ 선택됨 · 다시 누르면 해제', write: '고르지 않고 아래에 적기만 해도 됨', own: '직접 입력', comment: '의견이나 덧붙일 말', send: '답변 보내기', sending: '보내는 중…', sent: '보냈습니다 ✓', lost: '서버 연결이 끊긴 것 같습니다. 아래 답변을 복사해 에이전트와 나누는 대화에 직접 붙여넣어 주세요.', paste: '붙여넣을 답변', copy: '답변 복사', copied: '복사했습니다 ✓', copyByHand: '선택된 글을 ⌘C 또는 Ctrl+C로 복사해 주세요' }
    : { one: '◯ Pick one', any: '☐ Pick any', clear: 'click again to clear', clearCard: 'click a description box to pick, again to clear', tryNote: '※ The mockup area is for trying only; clicking it never picks', tryTag: 'Try only', pick: 'Pick this concept', picked: '✓ Picked · click again to clear', write: 'or just write below', own: 'Write your own', comment: 'Comments or anything to add', send: 'Send answers', sending: 'Sending…', sent: 'Sent ✓', lost: 'The connection to the server seems lost. Copy the answers below and paste them into your conversation with the agent.', paste: 'Answers to paste', copy: 'Copy answers', copied: 'Copied ✓', copyByHand: 'Press ⌘C or Ctrl+C to copy the selected text' };
  // Self-styled like the tombstone, so buttons look the same on framed and full-document screens.
  const accentButtonStyle = 'border:0;border-radius:12px;background:var(--accent, #0071e3);color:#fff;font:inherit;font-weight:600;cursor:pointer';
  let sendButton = null;
  // The submission stays pending until the server acknowledges its id. The socket can close after
  // ws.send() returns, so onopen sends it again; until then the button keeps saying it is sending.
  let pendingAnswers = null;
  let pasteNotice = null;
  // True from the send button's arrival until the server acknowledges the answers.
  let answersOpen = false;

  function sendAnswers() {
    if (pendingAnswers && ws && ws.readyState === WebSocket.OPEN) ws.send(JSON.stringify(pendingAnswers));
  }

  function collectAnswers() {
    return Array.from(document.querySelectorAll('[data-question]'), (block) => ({
      question: block.dataset.question,
      choices: Array.from(block.querySelectorAll('[data-choice].selected'), (el) => el.dataset.choice),
      note: Array.from(block.querySelectorAll('.write-in.selected input, textarea.comment'), (el) => el.value.trim()).filter(Boolean).join('\n')
    }));
  }

  function markSent() {
    answersOpen = false;
    if (pasteNotice) pasteNotice.remove();
    sendButton.textContent = t.sent;
    sendButton.style.background = 'var(--success, #34c759)';
  }

  // The page still sends the answers again on every reconnect, so a late acknowledgement reaches
  // markSent, which removes this notice. The pasted line holds the same JSON that wait-answers.mjs prints.
  function showPasteNotice() {
    pasteNotice = document.createElement('div');
    pasteNotice.style.cssText = 'margin-top:1rem;padding:1rem 1.25rem;border:2px solid var(--warning, #ff9f0a);border-radius:12px';
    const message = document.createElement('p');
    message.textContent = t.lost;
    // Screen readers read an alert when it appears, and a live button's new label after a copy.
    message.setAttribute('role', 'alert');
    message.style.cssText = 'margin:0 0 0.75rem;font-weight:600';
    const text = document.createElement('textarea');
    text.readOnly = true;
    text.value = 'UI Buffet answers: ' + JSON.stringify(pendingAnswers);
    text.setAttribute('aria-label', t.paste);
    text.style.cssText = 'display:block;box-sizing:border-box;width:100%;min-height:6rem;padding:0.75rem;' +
      'border:1px solid var(--border, #d1d1d6);border-radius:8px;background:var(--bg-secondary, #fff);color:inherit;' +
      'font:1rem ui-monospace,monospace;resize:vertical';
    const copy = document.createElement('button');
    copy.type = 'button';
    copy.textContent = t.copy;
    copy.setAttribute('aria-live', 'polite');
    copy.style.cssText = 'margin-top:0.75rem;min-height:44px;padding:0.5rem 1rem;' + accentButtonStyle;
    // The clipboard API exists only on https and localhost pages; elsewhere the selected text is copied
    // the old way, or by hand.
    copy.onclick = () => {
      text.select();
      const written = navigator.clipboard ? navigator.clipboard.writeText(text.value) : Promise.reject();
      written.then(() => true, () => document.execCommand('copy'))
        .then((copied) => { copy.textContent = copied ? t.copied : t.copyByHand; });
    };
    pasteNotice.appendChild(message);
    pasteNotice.appendChild(text);
    pasteNotice.appendChild(copy);
    sendButton.parentNode.appendChild(pasteNotice);
  }

  // Ends a text choice list with the user's own answer. Only its text picks it, so in single choice
  // typing replaces the listed answers, and its text goes out as the block's note.
  function addWriteIn(container) {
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
    input.placeholder = t.own;
    input.setAttribute('aria-label', t.own);
    // 1rem text keeps phone browsers from zooming in when it gets focus.
    input.style.cssText = 'width:100%;border:0;padding:0;background:transparent;color:inherit;font:inherit;font-size:1rem;outline:none';
    content.appendChild(input);
    option.appendChild(content);
    option.onclick = (event) => {
      if (event.target !== input && input.value.trim()) window.toggleSelect(option, event);
      else input.focus();
    };
    input.oninput = () => {
      if (option.classList.contains('selected') !== Boolean(input.value.trim())) window.toggleSelect(option);
    };
    container.appendChild(option);
  }

  function labelled(tag, className, text) {
    const el = document.createElement(tag);
    el.className = className;
    el.textContent = text;
    return el;
  }

  // A full-document screen gets this script but not the frame's CSS, so the pick row brings its own
  // look. Colors use the frame's variables with fallbacks, and never --accent: many design systems
  // use that name for a background.
  const PICK_ROW_CSS = `
    [data-question] .card { display: flex; flex-direction: column; }
    [data-question] .card-image { position: relative; }
    [data-question] .card-body { flex: 1; position: relative; padding: 1rem 1rem 3.25rem 2.6rem; cursor: pointer; transition: background 0.15s ease; }
    [data-question] .card-body::before { content: ''; position: absolute; left: 1rem; top: 1.4rem; box-sizing: border-box; width: 14px; height: 14px; border: 1px solid var(--text-secondary, #86868b); border-radius: 50%; }
    [data-question] .cards[data-multiselect] .card-body::before { border-radius: 4px; }
    [data-question] .card-body:hover, [data-question] .card.selected .card-body { background: var(--selected-bg, rgba(0, 113, 227, 0.1)); }
    [data-question] .card-body:hover::before { border-color: var(--selected-border, #0071e3); }
    [data-question] .card.selected .card-body::before { border: 4px solid var(--selected-border, #0071e3); }
    [data-question] .card-body > .pick-bar { grid-area: auto; position: absolute; left: 0; right: 0; bottom: 0; padding: 0.4rem 1rem; border-top: 1px solid var(--border, rgba(128, 128, 128, 0.35)); text-align: center; font-size: 0.8rem; color: var(--text-secondary, #86868b); }
    .pick-bar .on { display: none; }
    .card-body:hover .pick-bar { color: var(--selected-border, #0071e3); }
    .card.selected .pick-bar { background: var(--selected-border, #0071e3); color: #fff; }
    .card.selected .pick-bar .off { display: none; }
    .card.selected .pick-bar .on { display: inline; }
    .try-tag { position: absolute; top: 0.5rem; left: 0.5rem; z-index: 1; pointer-events: none; padding: 0 0.4rem; border: 1px dashed var(--text-secondary, #86868b); border-radius: 6px; background: var(--bg-secondary, Canvas); color: var(--text-secondary, #86868b); font-size: 0.7rem; line-height: 1.5; }
  `;

  // A card's mockup only tries, and its description box picks it. Each mockup gets a try-only tag,
  // and each description box ends with a bar that says whether the card is picked.
  function markCard(card) {
    const image = card.querySelector('.card-image');
    if (image) image.appendChild(labelled('span', 'try-tag', t.tryTag));
    const bar = labelled('div', 'pick-bar', '');
    bar.appendChild(labelled('span', 'off', t.pick));
    bar.appendChild(labelled('span', 'on', t.picked));
    card.querySelector('.card-body')?.appendChild(bar);
  }

  // Says above each choice list whether it takes one pick or several, before the user clicks. Each
  // text choice list ends with a write-in answer, and each card block gets a comment box. Only these
  // two text fields carry a note: a mockup in a card can hold its own text boxes.
  function prepareChoiceLists() {
    if (document.querySelector('[data-question] .cards')) {
      const style = document.createElement('style');
      style.textContent = PICK_ROW_CSS;
      document.head.appendChild(style);
    }
    document.querySelectorAll('[data-question] .options, [data-question] .cards').forEach((container) => {
      const multi = container.dataset.multiselect !== undefined;
      const cards = container.classList.contains('cards');
      const hint = document.createElement('p');
      hint.textContent = [multi ? t.any : t.one].concat(cards ? [t.clearCard, t.write] : t.clear).join(' · ') + (cards ? '\n' + t.tryNote : '');
      hint.style.cssText = 'margin:0 0 0.5rem;font-size:0.85rem;color:var(--text-secondary, #6e6e73);white-space:pre-line';
      container.parentNode.insertBefore(hint, container);
      if (!cards) {
        addWriteIn(container);
        return;
      }
      container.querySelectorAll('.card').forEach(markCard);
      const comment = document.createElement('textarea');
      comment.className = 'comment';
      comment.placeholder = t.comment;
      comment.setAttribute('aria-label', t.comment);
      container.closest('[data-question]').appendChild(comment);
    });
  }

  function addSendButton() {
    if (!document.querySelector('[data-question]')) return;
    prepareChoiceLists();
    answersOpen = true;
    sendButton = document.createElement('button');
    sendButton.type = 'button';
    sendButton.textContent = t.send;
    sendButton.style.cssText = 'display:block;width:100%;min-height:48px;margin-top:2rem;padding:0.75rem 1rem;' + accentButtonStyle;
    sendButton.onclick = () => {
      // One send per screen: the agent continues with the first answers it receives.
      sendButton.disabled = true;
      sendButton.style.cursor = 'default';
      sendButton.textContent = t.sending;
      pendingAnswers = {
        type: 'submit',
        id: Date.now().toString(36) + Math.random().toString(36).slice(2),
        screen,
        answers: collectAnswers(),
        timestamp: Date.now()
      };
      setTimeout(() => { if (pendingAnswers) showPasteNotice(); }, ACK_TIMEOUT_MS);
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
