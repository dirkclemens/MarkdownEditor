// Ersetzt ```mermaid-Blöcke der Vorschau durch Diagramme. Läuft nach mermaid.min.js in der
// JavaScript-Umgebung der App, nicht in der des Dokuments.
(() => {
  // Fertige Diagramme und Fehler je Quelltext und Farben: Beim Tippen ersetzt die Vorschau
  // den ganzen Inhalt, unveränderte Diagramme erscheinen so ohne Flackern sofort wieder.
  const cache = new Map();
  let appliedStyle;
  let counter = 0;
  let generation = 0;

  function style() {
    const css = getComputedStyle(document.documentElement);
    const value = name => css.getPropertyValue('--' + name).trim();
    return {
      darkMode: css.colorScheme === 'dark',
      fontSize: value('font-size'),
      fontFamily: '-apple-system, BlinkMacSystemFont, "Helvetica Neue", sans-serif',
      background: value('bg'),
      primaryColor: value('code-bg'),
      primaryTextColor: value('text'),
      primaryBorderColor: value('muted'),
      lineColor: value('muted'),
      edgeLabelBackground: value('bg'),
      textColor: value('text'),
    };
  }

  function element(tag, className, text) {
    const result = document.createElement(tag);
    if (className) result.className = className;
    if (text !== undefined) result.textContent = text;
    return result;
  }

  function show(figure, entry) {
    if (entry.svg) {
      figure.innerHTML = entry.svg;
      figure.drawn = { svg: entry.svg, source: figure.dataset.source };
      return;
    }
    // Fehler: die letzte gültige Fassung abgeblendet stehen lassen, sonst den Quelltext zeigen.
    if (figure.drawn) {
      figure.innerHTML = figure.drawn.svg;
      figure.firstElementChild?.classList.add('stale');
    } else {
      const pre = element('pre');
      pre.append(element('code', '', figure.dataset.source));
      figure.replaceChildren(pre);
    }
    figure.append(element('div', 'mermaid-error', entry.error));
  }

  // Codeblöcke in Platzhalter verwandeln. `previous` sind die Diagramme vor der Änderung.
  function convert(previous = []) {
    const blocks = [...document.querySelectorAll('#content pre > code.language-mermaid')];
    const sources = new Set(blocks.map(code => code.textContent));
    const key = JSON.stringify(style());
    blocks.forEach((code, index) => {
      const figure = element('div', 'mermaid-diagram');
      figure.dataset.source = code.textContent;
      // Beim Bearbeiten eines Diagramms bleibt bis zum neuen die alte Fassung stehen.
      const old = previous[index];
      if (old && (old.source === code.textContent || !sources.has(old.source))) figure.drawn = old;
      const entry = cache.get(key + code.textContent);
      // Quellzeile für das gemeinsame Scrollen mit dem Editor behalten.
      const line = code.parentElement.dataset.line;
      if (line !== undefined) figure.dataset.line = line;
      code.parentElement.replaceWith(figure);
      if (entry) show(figure, entry);
      else if (figure.drawn) figure.innerHTML = figure.drawn.svg;
      else {
        const pre = element('pre');
        pre.append(code);
        figure.append(pre);
      }
    });
  }

  async function render() {
    const current = ++generation;
    convert();
    const variables = style();
    const key = JSON.stringify(variables);
    if (key !== appliedStyle) {
      appliedStyle = key;
      mermaid.initialize({
        startOnLoad: false,
        securityLevel: 'strict',
        suppressErrorRendering: true,
        theme: 'base',
        themeVariables: variables,
        fontFamily: variables.fontFamily,
      });
    }
    for (const figure of document.querySelectorAll('#content .mermaid-diagram')) {
      const source = figure.dataset.source;
      let entry = cache.get(key + source);
      if (!entry) {
        try {
          entry = { svg: (await mermaid.render('md-mermaid-' + ++counter, source)).svg };
        } catch (error) {
          entry = { error: String(error?.message ?? error) };
        }
        if (cache.size > 200) cache.clear();
        cache.set(key + source, entry);
      }
      // Inzwischen neuer Inhalt oder neue Farben: Der spätere Durchlauf übernimmt.
      if (current !== generation) return;
      show(figure, entry);
    }
  }

  function setContent(html) {
    const previous = [...document.querySelectorAll('#content .mermaid-diagram')].map(figure => figure.drawn);
    document.getElementById('content').innerHTML = html;
    convert(previous);
  }

  window.__mdDiagrams = { render, setContent };
})();
