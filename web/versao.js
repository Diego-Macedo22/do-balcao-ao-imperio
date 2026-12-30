(function () {
  var atual = "__VERSAO__";
  var ler = function () {
    return fetch("versao.txt?" + Date.now(), { cache: "no-store" }).then(function (r) { return r.ok ? r.text() : atual; }).then(function (t) { return t.trim() || atual; });
  };
  var ir = function (v) { location.replace(location.pathname + "?v=" + v); };
  ler().then(function (v) { if (v !== atual && location.search !== "?v=" + v) ir(v); }).catch(function () {});
  document.addEventListener("visibilitychange", function () {
    if (document.visibilityState !== "visible" || document.getElementById("nova-versao")) return;
    ler().then(function (v) {
      if (v === atual) return;
      var b = document.createElement("button");
      b.id = "nova-versao";
      b.textContent = "Versão nova: toque pra atualizar";
      b.style.cssText = "position:fixed;left:50%;top:calc(env(safe-area-inset-top) + 10px);transform:translateX(-50%);z-index:12;font:600 15px/1 system-ui,-apple-system,sans-serif;color:#fff;background:#2ba6a0;border:0;border-radius:22px;padding:14px 20px;min-height:44px";
      b.addEventListener("click", function () { ir(v); });
      document.body.appendChild(b);
    }).catch(function () {});
  });
})();
