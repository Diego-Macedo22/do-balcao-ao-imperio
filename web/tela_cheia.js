(function () {
  var standalone = window.navigator.standalone === true || window.matchMedia("(display-mode: standalone)").matches || window.matchMedia("(display-mode: fullscreen)").matches;
  if (standalone) return;
  var raiz = document.documentElement;
  var pedir = raiz.requestFullscreen || raiz.webkitRequestFullscreen;
  var dentro = function () { return !!(document.fullscreenElement || document.webkitFullscreenElement); };
  var guardado = function () { try { return localStorage.getItem("dbai_tela_cheia_ok") === "1"; } catch (e) { return false; } };

  var estilo = document.createElement("style");
  estilo.textContent =
    "#tc-botao{position:fixed;left:50%;bottom:calc(env(safe-area-inset-bottom) + 10px);transform:translateX(-50%);z-index:10;" +
    "font:600 15px/1 system-ui,-apple-system,sans-serif;color:#fff;background:rgba(0,0,0,.45);border:1px solid rgba(255,255,255,.5);" +
    "border-radius:22px;padding:12px 18px;min-height:44px;-webkit-user-select:none;user-select:none;touch-action:manipulation}" +
    "#tc-aviso{position:fixed;inset:0;z-index:11;display:none;align-items:center;justify-content:center;background:rgba(0,0,0,.6);padding:20px}" +
    "#tc-caixa{max-width:420px;background:#fff;color:#222;border-radius:16px;padding:20px;font:16px/1.45 system-ui,-apple-system,sans-serif}" +
    "#tc-caixa b{display:block;font-size:18px;margin-bottom:8px}#tc-caixa ol{margin:8px 0 14px;padding-left:20px}" +
    "#tc-caixa button{width:100%;min-height:44px;font:600 16px system-ui,-apple-system,sans-serif;border:0;border-radius:12px;background:#2BA6A0;color:#fff}";
  document.head.appendChild(estilo);

  var iniciar = function () {
    var botao = document.createElement("button");
    botao.id = "tc-botao";
    botao.textContent = "Tela cheia";
    var aviso = document.createElement("div");
    aviso.id = "tc-aviso";
    aviso.innerHTML = '<div id="tc-caixa"><b>Tela cheia no iPhone</b>O Safari do iPhone não deixa um site ocupar a tela inteira por um botão. Para jogar sem as barras:' +
      '<ol><li>Toque em Compartilhar no Safari.</li><li>Escolha Adicionar à Tela de Início.</li><li>Abra o jogo pelo ícone novo.</li></ol>' +
      '<button id="tc-ok">Entendi</button></div>';
    document.body.appendChild(botao);
    document.body.appendChild(aviso);

    var atualizar = function () { botao.style.display = dentro() || (!pedir && guardado()) ? "none" : "block"; };
    botao.addEventListener("click", function () {
      if (pedir) {
        var r = pedir.call(raiz);
        if (r && r.catch) r.catch(function () { aviso.style.display = "flex"; });
      } else {
        aviso.style.display = "flex";
      }
    });
    document.getElementById("tc-ok").addEventListener("click", function () {
      aviso.style.display = "none";
      try { localStorage.setItem("dbai_tela_cheia_ok", "1"); } catch (e) {}
      atualizar();
      var c = document.getElementById("canvas");
      if (c) c.focus();
    });
    document.addEventListener("fullscreenchange", atualizar);
    document.addEventListener("webkitfullscreenchange", atualizar);
    atualizar();
  };
  if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", iniciar);
  else iniciar();
})();
