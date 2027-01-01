// Quarto runs this after every build. It copies each page's search description into the
// text shown when the page is shared, for example on LinkedIn, so the two always match.
const files = (Deno.env.get("QUARTO_PROJECT_OUTPUT_FILES") ?? "").split("\n").filter((f) => f.endsWith(".html"));
for (const file of files) {
  const html = await Deno.readTextFile(file);
  const text = html.match(/<meta name="description" content="([^"]*)"/)?.[1];
  if (!text) continue;
  const out = html.replace(/(<meta (?:property|name)="(?:og|twitter):description" content=")[^"]*"/g, (_, start) => `${start}${text}"`);
  if (out !== html) await Deno.writeTextFile(file, out);
}
