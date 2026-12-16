// Termo de Ciência e Responsabilidade pelo Uso de IA: formatação do texto, comprovante em PDF e verificação de integridade.
(function () {
  const TZ = "America/Sao_Paulo";
  const EMPRESA = "GRUPO ZERBINI";
  const TITULO = "Termo de Ciência e Responsabilidade pelo Uso de Inteligência Artificial";
  const DECLARACAO = "Li e compreendi integralmente este termo e a política a ele vinculada, e me comprometo a cumprir suas disposições.";
  const esc = s => String(s ?? "").replace(/[&<>"']/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));
  const fmtData = iso => iso ? new Date(iso).toLocaleDateString("pt-BR", { timeZone: TZ }) : "";
  const fmtDataHora = iso => iso ? new Date(iso).toLocaleString("pt-BR", { timeZone: TZ, day: "2-digit", month: "2-digit", year: "numeric", hour: "2-digit", minute: "2-digit", second: "2-digit" }) : "";
  const codigo = h => h ? h.slice(0, 16).toUpperCase().replace(/(.{4})(?=.)/g, "$1-") : "";

  // Texto do termo em blocos: "### Título", "1. item" (lista numerada) e parágrafos
  function blocos(texto) {
    const out = [];
    String(texto || "").replace(/\r/g, "").split(/\n{2,}|\n(?=### |\d+\.\s)/).map(s => s.trim()).filter(Boolean).forEach(p => {
      let m;
      if ((m = p.match(/^#{2,4}\s+(.+)$/s))) out.push({ t: "h", s: m[1].trim() });
      else if ((m = p.match(/^(\d+)\.\s+(.+)$/s))) {
        const last = out[out.length - 1];
        if (last && last.t === "ol") last.itens.push(m[2].replace(/\s*\n\s*/g, " ")); else out.push({ t: "ol", ini: +m[1], itens: [m[2].replace(/\s*\n\s*/g, " ")] });
      } else out.push({ t: "p", s: p.replace(/\s*\n\s*/g, " ") });
    });
    return out;
  }
  function html(texto) {
    return blocos(texto).map(b => b.t === "h" ? `<h3>${esc(b.s)}</h3>` : b.t === "ol" ? `<ol start="${b.ini}">${b.itens.map(i => `<li>${esc(i)}</li>`).join("")}</ol>` : `<p>${esc(b.s)}</p>`).join("");
  }

  // Recalcula o código do banco para conferir que nada foi alterado
  async function verificar(a, v) {
    try {
      if (!a || !v || !a.hash || !a.aceito_em || !window.crypto || !crypto.subtle) return null;
      const hex = async s => [...new Uint8Array(await crypto.subtle.digest("SHA-256", new TextEncoder().encode(s)))].map(b => b.toString(16).padStart(2, "0")).join("");
      if ((await hex(v.texto)) !== v.texto_hash) return false;
      const m = String(a.aceito_em).match(/\.(\d+)/), frac = ((m ? m[1] : "") + "000000").slice(0, 6);
      const iso = new Date(a.aceito_em).toISOString().replace(/\.\d{3}Z$/, "." + frac + "Z");
      const partes = [a.id, a.usuario_login, a.colaborador_nome, a.setor, a.nome_aceite, v.codigo, v.versao, v.texto_hash, v.politica_codigo, v.politica_versao, iso];
      return (await hex(partes.join("|"))) === a.hash;
    } catch (e) { return null; }
  }

  // Comprovante: termo completo + registro do aceite eletrônico
  function pdf(a, v, logo, opts = {}) {
    const { jsPDF } = window.jspdf;
    const d = new jsPDF({ unit: "mm", format: "a4", compress: true });
    const NAVY = [15, 27, 51], BLUE = [29, 78, 216], INK = [30, 41, 59], MUTED = [100, 116, 139], LINE = [203, 213, 225], SOFT = [238, 244, 255];
    const X = 14, W = 182, R = X + W, BOTTOM = 278;
    const aceito = a.status === "aceito";
    d.setLineHeightFactor(1.32);
    const font = (size, bold, color) => { d.setFont("helvetica", bold ? "bold" : "normal"); d.setFontSize(size); d.setTextColor(...(color || INK)); };
    const lh = size => size * 0.3528 * 1.32;
    let pag = 1, y = 0;
    const topo = primeira => {
      if (primeira) {
        d.setFillColor(...NAVY); d.rect(0, 0, 92, 30, "F"); d.triangle(92, 0, 106, 0, 92, 30, "F");
        d.setFillColor(...BLUE); d.triangle(170, 0, 210, 0, 210, 6, "F");
        d.setFillColor(255, 255, 255); d.roundedRect(10, 6, 18, 18, 3, 3, "F");
        if (logo) { try { d.addImage(logo, "PNG", 11.3, 7.3, 15.4, 15.4); } catch (e) { } }
        font(19, true, [255, 255, 255]); d.text("Zerbini", 32, 17);
        font(6.5, true, [255, 255, 255]); d.text("DO BRASIL", 32.3, 22.5, { charSpace: 1.6 });
        font(12.5, true, NAVY); d.text("TERMO DE CIÊNCIA E RESPONSABILIDADE", R, 13.5, { align: "right" });
        font(10, true, BLUE); d.text("USO DE INTELIGÊNCIA ARTIFICIAL", R, 19.5, { align: "right" });
        d.setDrawColor(...BLUE); d.setLineWidth(0.5); d.line(118, 23.5, R, 23.5);
        font(7.6, false, MUTED); d.text(`Código ${v.codigo}  ·  Versão ${v.versao}  ·  Política vinculada ${v.politica_codigo} (versão ${v.politica_versao})`, R, 28, { align: "right" });
        y = 38;
      } else {
        d.setFillColor(...NAVY); d.rect(0, 0, 210, 12, "F");
        font(8, true, [255, 255, 255]); d.text(`${EMPRESA} · ${TITULO}`, X, 7.8);
        font(7.5, false, [200, 214, 240]); d.text(`${v.codigo} · v${v.versao}`, R, 7.8, { align: "right" });
        y = 20;
      }
    };
    const rodape = () => {
      font(6.6, false, MUTED);
      const rod = aceito ? `Aceite eletrônico de ${a.nome_aceite} em ${fmtDataHora(a.aceito_em)} (horário de Brasília). Código de verificação: ${codigo(a.hash)}.`
        : `Documento gerado em ${fmtDataHora(new Date().toISOString())}. Aguardando aceite eletrônico do colaborador.`;
      d.text(d.splitTextToSize(rod, W - 18), X, 289); d.text(`${pag}`, R, 289, { align: "right" });
    };
    const need = h => { if (y + h > BOTTOM) { rodape(); d.addPage(); pag++; topo(false); } };
    topo(true);

    blocos(v.texto).forEach(b => {
      if (b.t === "h") { need(26); y += 2.5; d.setFillColor(...BLUE); d.rect(X, y - 3.6, 1.3, 4.6, "F"); font(10.5, true, NAVY); d.text(b.s, X + 4, y); y += lh(10.5) + 1.5; }
      else if (b.t === "p") { font(9.3, false); const ls = d.splitTextToSize(b.s, W); need(ls.length * lh(9.3)); font(9.3, false); d.text(ls, X, y); y += ls.length * lh(9.3) + 2.2; }
      else b.itens.forEach((it, i) => {
        font(9.1, false); const ls = d.splitTextToSize(it, W - 10); need(ls.length * lh(9.1) + 1.4);
        font(9.1, true, BLUE); d.text(`${b.ini + i}.`, X + 6.5, y, { align: "right" }); font(9.1, false); d.text(ls, X + 9, y); y += ls.length * lh(9.1) + 1.4;
      });
    });

    // Identificação e registro
    need(70); y += 4;
    d.setFillColor(...BLUE); d.rect(X, y - 3.6, 1.3, 4.6, "F"); font(10.5, true, NAVY); d.text("Registro do aceite", X + 4, y); y += 4;
    const kv = (k, val, mono) => {
      font(7.2, true, MUTED); const kl = d.splitTextToSize(k.toUpperCase(), 44);
      if (mono) d.setFont("courier", "normal"); else font(9, false);
      d.setFontSize(mono ? 8 : 9);
      const ls = String(val || "—").split("\n").flatMap(p => d.splitTextToSize(p, W - 50));
      const h = Math.max(kl.length * lh(7.2), ls.length * lh(mono ? 8 : 9)) + 3;
      need(h + 1);
      d.setDrawColor(...LINE); d.setLineWidth(0.2); d.line(X, y + 0.8, R, y + 0.8);
      font(7.2, true, MUTED); d.text(kl, X, y + 4.6);
      if (mono) { d.setFont("courier", "normal"); d.setFontSize(8); d.setTextColor(...INK); } else font(9, false);
      d.text(ls, X + 50, y + 4.6); y += h + 1;
    };
    kv("Colaborador", a.colaborador_nome || a.usuario_login);
    kv("Login · setor", [a.usuario_login, a.setor].filter(Boolean).join(" · "));
    if (aceito) {
      kv("Nome informado no aceite", a.nome_aceite);
      kv("Data e hora", `${fmtDataHora(a.aceito_em)} (horário de Brasília) · ${new Date(a.aceito_em).toISOString()} (UTC)`);
      kv("Versão do termo", `${v.codigo} · versão ${v.versao}`);
      kv("Versão da política", `${v.politica_codigo} · versão ${v.politica_versao}`);
      kv("Endereço IP", a.ip);
      kv("Navegador / aparelho", a.user_agent);
      kv("Link gerado", `${fmtDataHora(a.criado_em)} por ${a.criado_por || "TI"}`);
      kv("Código de verificação", a.hash, true);
      if (opts.integridade === true) kv("Integridade", "Verificada: o código confere com o texto do termo e os dados do aceite registrados.");
      need(24); y += 3;
      d.setFillColor(...SOFT); d.roundedRect(X, y, W, 20, 2, 2, "F");
      font(7.8, false, INK);
      d.text(d.splitTextToSize(`O colaborador acessou o termo por link individual enviado pela área de TI, leu o conteúdo, declarou: "${DECLARACAO}" e confirmou o aceite informando o nome completo. O código de verificação (SHA-256) é calculado a partir do texto exato do termo, da versão da política, da identificação do colaborador e do momento do aceite; qualquer alteração nesses dados produziria um código diferente. Aceite eletrônico admitido entre as partes nos termos do art. 10, § 2º, da MP nº 2.200-2/2001.`, W - 8), X + 4, y + 4.6);
      y += 22;
    } else {
      kv("Situação", a.status === "cancelado" ? "Cancelado" : "Aguardando aceite eletrônico");
      kv("Link gerado", `${fmtDataHora(a.criado_em)} por ${a.criado_por || "TI"}`);
    }
    rodape();
    return d;
  }

  window.TERMO_IA = { TITULO, EMPRESA, DECLARACAO, blocos, html, verificar, pdf, fmtData, fmtDataHora, codigo, esc };
})();
